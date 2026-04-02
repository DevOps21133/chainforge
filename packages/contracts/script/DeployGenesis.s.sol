// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {ModuleProxy} from "../src/proxy/ModuleProxy.sol";
import {ModuleRegistry} from "../src/ModuleRegistry.sol";
import {GovernanceModule} from "../src/GovernanceModule.sol";
import {GasConfigModule} from "../src/GasConfigModule.sol";
import {PermissionsModule} from "../src/PermissionsModule.sol";
import {ValidatorManager} from "../src/ValidatorManager.sol";
import {BridgeModule} from "../src/BridgeModule.sol";
import {FaucetModule} from "../src/FaucetModule.sol";

/// @title DeployGenesis - Deploys all system modules for genesis allocation
/// @notice Run this to generate the bytecode/state for genesis block pre-allocation.
///         Output addresses are deterministic based on deployer nonce.
contract DeployGenesis is Script {
    // Deterministic system addresses (pre-allocated in genesis)
    address constant REGISTRY_ADDR = address(0xCF00000000000000000000000000000000000001);

    function run() external {
        address admin = vm.envAddress("ADMIN_ADDRESS");
        uint8 governanceMode = uint8(vm.envOr("GOVERNANCE_MODE", uint256(0))); // 0 = SingleAdmin
        uint8 permissionMode = uint8(vm.envOr("PERMISSION_MODE", uint256(0))); // 0 = Open
        string memory tokenName = vm.envOr("GAS_TOKEN_NAME", string("ETH"));
        string memory tokenSymbol = vm.envOr("GAS_TOKEN_SYMBOL", string("ETH"));

        vm.startBroadcast();

        // 1. Deploy ModuleRegistry
        ModuleRegistry registryImpl = new ModuleRegistry();
        ModuleProxy registryProxy = new ModuleProxy(
            address(registryImpl),
            abi.encodeCall(ModuleRegistry.initialize, (admin))
        );
        ModuleRegistry registry = ModuleRegistry(address(registryProxy));
        console.log("Registry:", address(registry));

        // 2. Deploy GovernanceModule
        GovernanceModule govImpl = new GovernanceModule();
        ModuleProxy govProxy = new ModuleProxy(
            address(govImpl),
            abi.encodeCall(GovernanceModule.initialize, (address(registry), admin, governanceMode))
        );
        console.log("Governance:", address(govProxy));

        // Register governance in registry
        registry.installModule("governance", address(govProxy), address(govImpl), "1.0.0");
        registry.setGovernance(address(govProxy));

        // 3. Deploy GasConfigModule
        GasConfigModule gasImpl = new GasConfigModule();
        ModuleProxy gasProxy = new ModuleProxy(
            address(gasImpl),
            abi.encodeCall(GasConfigModule.initialize, (address(registry), tokenName, tokenSymbol, 18))
        );
        console.log("GasConfig:", address(gasProxy));

        // Register via governance (SingleAdmin mode = direct execute)
        GovernanceModule gov = GovernanceModule(address(govProxy));
        gov.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("gas_config", address(gasProxy), address(gasImpl), "1.0.0"))
        );

        // 4. Deploy PermissionsModule
        PermissionsModule permImpl = new PermissionsModule();
        ModuleProxy permProxy = new ModuleProxy(
            address(permImpl),
            abi.encodeCall(PermissionsModule.initialize, (address(registry), permissionMode))
        );
        console.log("Permissions:", address(permProxy));

        gov.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("permissions", address(permProxy), address(permImpl), "1.0.0"))
        );

        // 5. Deploy ValidatorManager
        address[] memory validators = new address[](1);
        validators[0] = admin;
        ValidatorManager valImpl = new ValidatorManager();
        ModuleProxy valProxy = new ModuleProxy(
            address(valImpl),
            abi.encodeCall(ValidatorManager.initialize, (address(registry), validators, 1))
        );
        console.log("ValidatorManager:", address(valProxy));

        gov.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("validator_manager", address(valProxy), address(valImpl), "1.0.0"))
        );

        // 6. Deploy FaucetModule
        FaucetModule faucetImpl = new FaucetModule();
        ModuleProxy faucetProxy = new ModuleProxy(
            address(faucetImpl),
            abi.encodeCall(FaucetModule.initialize, (address(registry), 0.1 ether, 1 hours))
        );
        console.log("Faucet:", address(faucetProxy));

        gov.execute(
            address(registry),
            abi.encodeCall(ModuleRegistry.installModule, ("faucet", address(faucetProxy), address(faucetImpl), "1.0.0"))
        );

        // 7. Optionally deploy BridgeModule
        bool enableBridge = vm.envOr("ENABLE_BRIDGE", false);
        if (enableBridge) {
            BridgeModule bridgeImpl = new BridgeModule();
            ModuleProxy bridgeProxy = new ModuleProxy(
                address(bridgeImpl),
                abi.encodeCall(BridgeModule.initialize, (address(registry), admin, 10, 100 ether))
            );
            console.log("Bridge:", address(bridgeProxy));

            gov.execute(
                address(registry),
                abi.encodeCall(ModuleRegistry.installModule, ("bridge", address(bridgeProxy), address(bridgeImpl), "1.0.0"))
            );
        }

        vm.stopBroadcast();

        // Print summary
        console.log("\n=== ChainForge Genesis Deployment ===");
        console.log("Admin:", admin);
        console.log("Modules deployed:", registry.getModuleCount());
    }
}
