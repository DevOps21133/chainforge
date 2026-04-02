// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UUPSUpgradeable as OZUUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";

/// @title Base for all ChainForge upgradeable modules
abstract contract ModuleBase is Initializable, OZUUPSUpgradeable {
    /// @notice The ModuleRegistry address - set once during initialization
    address public registry;

    modifier onlyRegistry() {
        require(msg.sender == registry, "ModuleBase: caller is not registry");
        _;
    }

    modifier onlyGovernance() {
        // Governance calls come through the registry
        require(msg.sender == registry, "ModuleBase: caller is not governance");
        _;
    }

    function __ModuleBase_init(address _registry) internal onlyInitializing {
        __UUPSUpgradeable_init();
        registry = _registry;
    }

    function _authorizeUpgrade(address) internal override onlyRegistry {}
}
