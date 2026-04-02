// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

/// @title ModuleRegistry - Central registry for all ChainForge modules
/// @notice Deployed at genesis at a deterministic address (0x00...F001).
///         The governance module controls install/upgrade/disable operations.
/// @dev This is the brain of the modular chain. Every module registers here.
///      The UI reads this contract to display module status on the dashboard.
contract ModuleRegistry is Initializable, UUPSUpgradeable {
    struct Module {
        address proxy;
        address implementation;
        string name;
        string version;
        bool active;
        uint256 installedAt;
        uint256 updatedAt;
    }

    /// @notice Admin address - controls the registry until governance module is installed
    address public admin;

    /// @notice Governance module address - once set, only governance can modify modules
    address public governance;

    /// @notice Module ID => Module data
    mapping(bytes32 => Module) public modules;

    /// @notice Ordered list of module IDs for enumeration
    bytes32[] public moduleIds;

    /// @notice Module name => module ID for reverse lookup
    mapping(string => bytes32) public moduleByName;

    event ModuleInstalled(bytes32 indexed moduleId, string name, address proxy, address implementation);
    event ModuleUpgraded(bytes32 indexed moduleId, address oldImpl, address newImpl, string newVersion);
    event ModuleDisabled(bytes32 indexed moduleId);
    event ModuleEnabled(bytes32 indexed moduleId);
    event GovernanceSet(address indexed governance);
    event AdminTransferred(address indexed oldAdmin, address indexed newAdmin);

    modifier onlyAuthorized() {
        if (governance != address(0)) {
            require(msg.sender == governance, "Registry: only governance");
        } else {
            require(msg.sender == admin, "Registry: only admin");
        }
        _;
    }

    modifier onlyAdmin() {
        require(msg.sender == admin, "Registry: only admin");
        _;
    }

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(address _admin) external initializer {
        __UUPSUpgradeable_init();
        require(_admin != address(0), "Registry: zero admin");
        admin = _admin;
    }

    // ─── Module Management ───────────────────────────────────────────

    function installModule(
        string calldata name,
        address proxy,
        address implementation,
        string calldata version
    ) external onlyAuthorized {
        bytes32 moduleId = keccak256(abi.encodePacked(name));
        require(modules[moduleId].proxy == address(0), "Registry: module exists");
        require(proxy != address(0) && implementation != address(0), "Registry: zero address");

        modules[moduleId] = Module({
            proxy: proxy,
            implementation: implementation,
            name: name,
            version: version,
            active: true,
            installedAt: block.timestamp,
            updatedAt: block.timestamp
        });

        moduleIds.push(moduleId);
        moduleByName[name] = moduleId;

        emit ModuleInstalled(moduleId, name, proxy, implementation);
    }

    function upgradeModule(
        string calldata name,
        address newImplementation,
        string calldata newVersion
    ) external onlyAuthorized {
        bytes32 moduleId = keccak256(abi.encodePacked(name));
        Module storage mod = modules[moduleId];
        require(mod.proxy != address(0), "Registry: module not found");
        require(mod.active, "Registry: module disabled");

        address oldImpl = mod.implementation;
        mod.implementation = newImplementation;
        mod.version = newVersion;
        mod.updatedAt = block.timestamp;

        emit ModuleUpgraded(moduleId, oldImpl, newImplementation, newVersion);
    }

    function disableModule(string calldata name) external onlyAuthorized {
        bytes32 moduleId = keccak256(abi.encodePacked(name));
        Module storage mod = modules[moduleId];
        require(mod.proxy != address(0), "Registry: module not found");
        require(mod.active, "Registry: already disabled");

        mod.active = false;
        emit ModuleDisabled(moduleId);
    }

    function enableModule(string calldata name) external onlyAuthorized {
        bytes32 moduleId = keccak256(abi.encodePacked(name));
        Module storage mod = modules[moduleId];
        require(mod.proxy != address(0), "Registry: module not found");
        require(!mod.active, "Registry: already enabled");

        mod.active = true;
        emit ModuleEnabled(moduleId);
    }

    // ─── Governance ──────────────────────────────────────────────────

    function setGovernance(address _governance) external onlyAdmin {
        require(_governance != address(0), "Registry: zero governance");
        governance = _governance;
        emit GovernanceSet(_governance);
    }

    function transferAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "Registry: zero admin");
        emit AdminTransferred(admin, newAdmin);
        admin = newAdmin;
    }

    // ─── View Functions ──────────────────────────────────────────────

    function getModule(string calldata name) external view returns (Module memory) {
        bytes32 moduleId = keccak256(abi.encodePacked(name));
        require(modules[moduleId].proxy != address(0), "Registry: module not found");
        return modules[moduleId];
    }

    function getModuleById(bytes32 moduleId) external view returns (Module memory) {
        require(modules[moduleId].proxy != address(0), "Registry: module not found");
        return modules[moduleId];
    }

    function getModuleCount() external view returns (uint256) {
        return moduleIds.length;
    }

    function getAllModules() external view returns (Module[] memory) {
        Module[] memory result = new Module[](moduleIds.length);
        for (uint256 i = 0; i < moduleIds.length; i++) {
            result[i] = modules[moduleIds[i]];
        }
        return result;
    }

    function isModuleActive(string calldata name) external view returns (bool) {
        bytes32 moduleId = keccak256(abi.encodePacked(name));
        return modules[moduleId].active;
    }

    // ─── UUPS ────────────────────────────────────────────────────────

    function _authorizeUpgrade(address) internal override onlyAdmin {}
}
