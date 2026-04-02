// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {ModuleProxy} from "../src/proxy/ModuleProxy.sol";
import {ModuleRegistry} from "../src/ModuleRegistry.sol";
import {GovernanceModule} from "../src/GovernanceModule.sol";
import {GasConfigModule} from "../src/GasConfigModule.sol";
import {PermissionsModule} from "../src/PermissionsModule.sol";
import {ValidatorManager} from "../src/ValidatorManager.sol";
import {FaucetModule} from "../src/FaucetModule.sol";
import {BridgeModule} from "../src/BridgeModule.sol";

contract ModuleRegistryTest is Test {
    ModuleRegistry registry;
    GovernanceModule governance;
    address admin = address(0xAD);
    address user = address(0xBEEF);

    function setUp() public {
        // Deploy registry
        ModuleRegistry registryImpl = new ModuleRegistry();
        ModuleProxy registryProxy = new ModuleProxy(
            address(registryImpl),
            abi.encodeCall(ModuleRegistry.initialize, (admin))
        );
        registry = ModuleRegistry(address(registryProxy));

        // Deploy governance
        GovernanceModule govImpl = new GovernanceModule();
        ModuleProxy govProxy = new ModuleProxy(
            address(govImpl),
            abi.encodeCall(GovernanceModule.initialize, (address(registry), admin, 0))
        );
        governance = GovernanceModule(address(govProxy));

        // Register governance and set it as the authority
        vm.startPrank(admin);
        registry.installModule("governance", address(govProxy), address(govImpl), "1.0.0");
        registry.setGovernance(address(govProxy));
        vm.stopPrank();
    }

    // ─── Registry Tests ──────────────────────────────────────────────

    function test_Initialize() public view {
        assertEq(registry.admin(), admin);
        assertEq(registry.governance(), address(governance));
    }

    function test_InstallModule() public {
        GasConfigModule impl = new GasConfigModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(GasConfigModule.initialize, (address(registry), "MYC", "MYC", 18))
        );

        vm.prank(admin);
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("gas_config", address(proxy), address(impl), "1.0.0"))
        );

        ModuleRegistry.Module memory mod = registry.getModule("gas_config");
        assertEq(mod.proxy, address(proxy));
        assertEq(mod.implementation, address(impl));
        assertTrue(mod.active);
        assertEq(mod.version, "1.0.0");
        assertEq(registry.getModuleCount(), 2); // governance + gas_config
    }

    function test_DisableModule() public {
        // Install a module first
        GasConfigModule impl = new GasConfigModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(GasConfigModule.initialize, (address(registry), "MYC", "MYC", 18))
        );

        vm.prank(admin);
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("gas_config", address(proxy), address(impl), "1.0.0"))
        );

        // Disable it
        vm.prank(admin);
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.disableModule, ("gas_config"))
        );

        assertFalse(registry.isModuleActive("gas_config"));
    }

    function test_RevertInstallDuplicate() public {
        GasConfigModule impl = new GasConfigModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(GasConfigModule.initialize, (address(registry), "MYC", "MYC", 18))
        );

        vm.startPrank(admin);
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("gas_config", address(proxy), address(impl), "1.0.0"))
        );

        // Try to install again — should revert
        vm.expectRevert();
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("gas_config", address(proxy), address(impl), "1.0.0"))
        );
        vm.stopPrank();
    }

    function test_OnlyGovernanceCanInstall() public {
        GasConfigModule impl = new GasConfigModule();

        vm.prank(user);
        vm.expectRevert("Registry: only governance");
        registry.installModule("test", address(impl), address(impl), "1.0.0");
    }

    // ─── Governance Tests ────────────────────────────────────────────

    function test_GovernanceSingleAdminExecute() public {
        GasConfigModule impl = new GasConfigModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(GasConfigModule.initialize, (address(registry), "MYC", "MYC", 18))
        );

        vm.prank(admin);
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("gas_config", address(proxy), address(impl), "1.0.0"))
        );

        assertTrue(registry.isModuleActive("gas_config"));
    }

    function test_GovernanceRevertNonAdmin() public {
        vm.prank(user);
        vm.expectRevert("Governance: not admin");
        governance.execute(address(registry), abi.encodeCall(ModuleRegistry.disableModule, ("governance")));
    }

    // ─── GasConfig Tests ─────────────────────────────────────────────

    function test_GasConfigModule() public {
        GasConfigModule impl = new GasConfigModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(GasConfigModule.initialize, (address(registry), "MyToken", "MYT", 18))
        );
        GasConfigModule gasConfig = GasConfigModule(address(proxy));

        (string memory name, string memory symbol, uint8 decimals) = gasConfig.getTokenInfo();
        assertEq(name, "MyToken");
        assertEq(symbol, "MYT");
        assertEq(decimals, 18);
    }

    // ─── Permissions Tests ───────────────────────────────────────────

    function test_PermissionsOpen() public {
        PermissionsModule impl = new PermissionsModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(PermissionsModule.initialize, (address(registry), 0))
        );
        PermissionsModule perms = PermissionsModule(address(proxy));

        assertTrue(perms.isPermitted(user));
        assertTrue(perms.isPermitted(admin));
    }

    function test_PermissionsAllowlist() public {
        PermissionsModule impl = new PermissionsModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(PermissionsModule.initialize, (address(registry), 1)) // Allowlist mode
        );
        PermissionsModule perms = PermissionsModule(address(proxy));

        // User not allowed by default
        assertFalse(perms.isPermitted(user));

        // Add to allowlist via registry (simulating governance call)
        vm.prank(address(registry));
        perms.addToAllowlist(user);

        assertTrue(perms.isPermitted(user));
    }

    // ─── Validator Tests ─────────────────────────────────────────────

    function test_ValidatorManager() public {
        address[] memory validators = new address[](2);
        validators[0] = address(0x1);
        validators[1] = address(0x2);

        ValidatorManager impl = new ValidatorManager();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(ValidatorManager.initialize, (address(registry), validators, 1))
        );
        ValidatorManager valMgr = ValidatorManager(address(proxy));

        assertEq(valMgr.getValidatorCount(), 2);
        assertTrue(valMgr.isValidator(address(0x1)));
        assertTrue(valMgr.isValidator(address(0x2)));
        assertFalse(valMgr.isValidator(address(0x3)));
    }

    // ─── Faucet Tests ────────────────────────────────────────────────

    function test_FaucetDrip() public {
        FaucetModule impl = new FaucetModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(FaucetModule.initialize, (address(registry), 0.1 ether, 1 hours))
        );
        FaucetModule faucet = FaucetModule(payable(address(proxy)));

        // Fund the faucet
        vm.deal(address(proxy), 10 ether);

        // Drip to user
        faucet.drip(user);
        assertEq(user.balance, 0.1 ether);

        // Can't drip again immediately
        vm.expectRevert("Faucet: cooldown not expired");
        faucet.drip(user);

        // Advance time past cooldown
        vm.warp(block.timestamp + 1 hours + 1);
        faucet.drip(user);
        assertEq(user.balance, 0.2 ether);
    }

    // ─── Bridge Tests ────────────────────────────────────────────────

    function test_BridgeDeposit() public {
        BridgeModule impl = new BridgeModule();
        ModuleProxy proxy = new ModuleProxy(
            address(impl),
            abi.encodeCall(BridgeModule.initialize, (address(registry), admin, 10, 100 ether))
        );
        BridgeModule bridge = BridgeModule(payable(address(proxy)));

        vm.deal(user, 10 ether);
        vm.prank(user);
        bridge.deposit{value: 1 ether}(user, 1);

        // Fee = 0.1% of 1 ether = 0.001 ether
        BridgeModule.BridgeRequest memory req = bridge.getDeposit(0);
        assertEq(req.sender, user);
        assertEq(req.amount, 0.999 ether);
        assertEq(bridge.accumulatedFees(), 0.001 ether);
    }

    // ─── Full Genesis Deployment Test ────────────────────────────────

    function test_FullGenesisDeployment() public {
        // This simulates the complete genesis deployment flow
        // Registry is already deployed in setUp()

        // Install all modules via governance
        vm.startPrank(admin);

        // GasConfig
        GasConfigModule gasImpl = new GasConfigModule();
        ModuleProxy gasProxy = new ModuleProxy(
            address(gasImpl),
            abi.encodeCall(GasConfigModule.initialize, (address(registry), "MYC", "MYC", 18))
        );
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("gas_config", address(gasProxy), address(gasImpl), "1.0.0"))
        );

        // Permissions
        PermissionsModule permImpl = new PermissionsModule();
        ModuleProxy permProxy = new ModuleProxy(
            address(permImpl),
            abi.encodeCall(PermissionsModule.initialize, (address(registry), 0))
        );
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("permissions", address(permProxy), address(permImpl), "1.0.0"))
        );

        // ValidatorManager
        address[] memory validators = new address[](1);
        validators[0] = admin;
        ValidatorManager valImpl = new ValidatorManager();
        ModuleProxy valProxy = new ModuleProxy(
            address(valImpl),
            abi.encodeCall(ValidatorManager.initialize, (address(registry), validators, 1))
        );
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("validator_manager", address(valProxy), address(valImpl), "1.0.0"))
        );

        // Faucet
        FaucetModule faucetImpl = new FaucetModule();
        ModuleProxy faucetProxy = new ModuleProxy(
            address(faucetImpl),
            abi.encodeCall(FaucetModule.initialize, (address(registry), 0.1 ether, 1 hours))
        );
        governance.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("faucet", address(faucetProxy), address(faucetImpl), "1.0.0"))
        );

        vm.stopPrank();

        // Verify all modules
        assertEq(registry.getModuleCount(), 5); // gov + gas + perm + val + faucet
        assertTrue(registry.isModuleActive("governance"));
        assertTrue(registry.isModuleActive("gas_config"));
        assertTrue(registry.isModuleActive("permissions"));
        assertTrue(registry.isModuleActive("validator_manager"));
        assertTrue(registry.isModuleActive("faucet"));

        ModuleRegistry.Module[] memory allMods = registry.getAllModules();
        assertEq(allMods.length, 5);
    }
}
