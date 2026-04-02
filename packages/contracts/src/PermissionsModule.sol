// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ModuleBase} from "./proxy/UUPSUpgradeable.sol";

/// @title PermissionsModule - Access control for chain transactions
/// @notice Supports open (anyone), allowlist, and KYC-gated modes
contract PermissionsModule is ModuleBase {
    enum PermissionMode {
        Open,       // Anyone can transact
        Allowlist,  // Only whitelisted addresses
        KYCGated    // Requires KYC attestation from approved provider
    }

    PermissionMode public mode;

    /// @notice Allowlisted addresses (for Allowlist mode)
    mapping(address => bool) public allowed;
    uint256 public allowedCount;

    /// @notice KYC providers that can attest addresses (for KYCGated mode)
    mapping(address => bool) public kycProviders;

    /// @notice KYC-attested addresses
    mapping(address => bool) public kycVerified;
    mapping(address => uint256) public kycExpiry;

    /// @notice Blocked addresses (works in all modes)
    mapping(address => bool) public blocked;

    /// @notice Contract deployment permission
    bool public openContractDeploy;

    event ModeChanged(PermissionMode oldMode, PermissionMode newMode);
    event AddressAllowed(address indexed account);
    event AddressRemoved(address indexed account);
    event AddressBlocked(address indexed account);
    event AddressUnblocked(address indexed account);
    event KYCProviderAdded(address indexed provider);
    event KYCProviderRemoved(address indexed provider);
    event KYCAttested(address indexed account, address indexed provider, uint256 expiry);
    event KYCRevoked(address indexed account);
    event ContractDeployPermissionChanged(bool open);

    function initialize(address _registry, uint8 _mode) external initializer {
        __ModuleBase_init(_registry);
        mode = PermissionMode(_mode);
        openContractDeploy = true; // Default: anyone can deploy contracts
    }

    // ─── Permission Checks ───────────────────────────────────────────

    /// @notice Check if an address is permitted to transact
    function isPermitted(address account) external view returns (bool) {
        if (blocked[account]) return false;

        if (mode == PermissionMode.Open) return true;
        if (mode == PermissionMode.Allowlist) return allowed[account];
        if (mode == PermissionMode.KYCGated) {
            return kycVerified[account] && (kycExpiry[account] == 0 || kycExpiry[account] > block.timestamp);
        }

        return false;
    }

    function canDeployContract(address account) external view returns (bool) {
        if (blocked[account]) return false;
        if (openContractDeploy) return true;
        return allowed[account];
    }

    // ─── Allowlist Management ────────────────────────────────────────

    function addToAllowlist(address account) external onlyGovernance {
        require(!allowed[account], "Permissions: already allowed");
        allowed[account] = true;
        allowedCount++;
        emit AddressAllowed(account);
    }

    function addBatchToAllowlist(address[] calldata accounts) external onlyGovernance {
        for (uint256 i = 0; i < accounts.length; i++) {
            if (!allowed[accounts[i]]) {
                allowed[accounts[i]] = true;
                allowedCount++;
                emit AddressAllowed(accounts[i]);
            }
        }
    }

    function removeFromAllowlist(address account) external onlyGovernance {
        require(allowed[account], "Permissions: not allowed");
        allowed[account] = false;
        allowedCount--;
        emit AddressRemoved(account);
    }

    // ─── Blocklist ───────────────────────────────────────────────────

    function blockAddress(address account) external onlyGovernance {
        blocked[account] = true;
        emit AddressBlocked(account);
    }

    function unblockAddress(address account) external onlyGovernance {
        blocked[account] = false;
        emit AddressUnblocked(account);
    }

    // ─── KYC Management ──────────────────────────────────────────────

    function addKYCProvider(address provider) external onlyGovernance {
        kycProviders[provider] = true;
        emit KYCProviderAdded(provider);
    }

    function removeKYCProvider(address provider) external onlyGovernance {
        kycProviders[provider] = false;
        emit KYCProviderRemoved(provider);
    }

    /// @notice KYC provider attests an address
    function attestKYC(address account, uint256 expiry) external {
        require(kycProviders[msg.sender], "Permissions: not KYC provider");
        kycVerified[account] = true;
        kycExpiry[account] = expiry;
        emit KYCAttested(account, msg.sender, expiry);
    }

    function revokeKYC(address account) external onlyGovernance {
        kycVerified[account] = false;
        kycExpiry[account] = 0;
        emit KYCRevoked(account);
    }

    // ─── Mode Management ─────────────────────────────────────────────

    function setMode(PermissionMode _mode) external onlyGovernance {
        PermissionMode old = mode;
        mode = _mode;
        emit ModeChanged(old, _mode);
    }

    function setContractDeployPermission(bool _open) external onlyGovernance {
        openContractDeploy = _open;
        emit ContractDeployPermissionChanged(_open);
    }
}
