// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {ModuleRegistry} from "../src/ModuleRegistry.sol";
import {GovernanceModule} from "../src/GovernanceModule.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

/// @title UpgradeModule - Upgrade a single module to a new implementation
/// @notice Usage: REGISTRY=0x... MODULE_NAME=gas_config NEW_IMPL=0x... forge script UpgradeModule
contract UpgradeModule is Script {
    function run() external {
        address registryAddr = vm.envAddress("REGISTRY");
        string memory moduleName = vm.envString("MODULE_NAME");
        address newImpl = vm.envAddress("NEW_IMPL");
        string memory newVersion = vm.envOr("NEW_VERSION", string("2.0.0"));

        ModuleRegistry registry = ModuleRegistry(registryAddr);
        address govAddr = registry.governance();

        vm.startBroadcast();

        if (govAddr != address(0)) {
            // Use governance to upgrade
            GovernanceModule gov = GovernanceModule(govAddr);
            ModuleRegistry.Module memory mod = registry.getModule(moduleName);

            // Step 1: Upgrade the proxy implementation via UUPS
            gov.execute(
                mod.proxy,
                abi.encodeCall(UUPSUpgradeable.upgradeToAndCall, (newImpl, ""))
            );

            // Step 2: Update the registry record
            gov.execute(
                registryAddr,
                abi.encodeCall(ModuleRegistry.upgradeModule, (moduleName, newImpl, newVersion))
            );
        } else {
            // Direct admin upgrade (no governance module)
            ModuleRegistry.Module memory mod = registry.getModule(moduleName);
            UUPSUpgradeable(mod.proxy).upgradeToAndCall(newImpl, "");
            registry.upgradeModule(moduleName, newImpl, newVersion);
        }

        vm.stopBroadcast();

        console.log("Upgraded module:", moduleName);
        console.log("New implementation:", newImpl);
        console.log("New version:", newVersion);
    }
}
