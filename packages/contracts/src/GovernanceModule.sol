// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ModuleBase} from "./proxy/UUPSUpgradeable.sol";
import {ModuleRegistry} from "./ModuleRegistry.sol";

/// @title GovernanceModule - Controls who can install/upgrade/remove modules
/// @notice Supports three governance modes: single admin, multisig, token vote
contract GovernanceModule is ModuleBase {
    enum GovernanceMode {
        SingleAdmin,  // One address controls everything
        Multisig,     // M-of-N approval required
        TokenVote     // Token-weighted voting (future)
    }

    GovernanceMode public mode;
    address public admin;

    // Multisig state
    address[] public signers;
    mapping(address => bool) public isSigner;
    uint256 public threshold;

    // Proposal system for multisig/token vote
    struct Proposal {
        bytes32 id;
        address proposer;
        bytes callData;      // Encoded call to registry
        address target;      // Target contract (usually registry)
        uint256 approvals;
        uint256 createdAt;
        uint256 expiresAt;
        bool executed;
        mapping(address => bool) hasApproved;
    }

    uint256 public proposalCount;
    mapping(uint256 => Proposal) public proposals;
    uint256 public constant PROPOSAL_DURATION = 7 days;

    event ProposalCreated(uint256 indexed proposalId, address proposer, address target);
    event ProposalApproved(uint256 indexed proposalId, address signer);
    event ProposalExecuted(uint256 indexed proposalId);
    event GovernanceModeChanged(GovernanceMode oldMode, GovernanceMode newMode);
    event SignerAdded(address signer);
    event SignerRemoved(address signer);
    event ThresholdChanged(uint256 oldThreshold, uint256 newThreshold);

    modifier onlyAdmin() {
        require(msg.sender == admin, "Governance: not admin");
        _;
    }

    modifier onlySigner() {
        require(isSigner[msg.sender] || msg.sender == admin, "Governance: not signer");
        _;
    }

    function initialize(
        address _registry,
        address _admin,
        uint8 _mode
    ) external initializer {
        __ModuleBase_init(_registry);
        admin = _admin;
        mode = GovernanceMode(_mode);

        if (_mode == uint8(GovernanceMode.Multisig)) {
            signers.push(_admin);
            isSigner[_admin] = true;
            threshold = 1;
        }
    }

    // ─── Single Admin Mode ───────────────────────────────────────────

    /// @notice Direct execution - only in SingleAdmin mode
    function execute(address target, bytes calldata data) external onlyAdmin {
        require(mode == GovernanceMode.SingleAdmin, "Governance: not single admin mode");
        (bool success, bytes memory result) = target.call(data);
        require(success, string(result));
    }

    // ─── Multisig Mode ───────────────────────────────────────────────

    function propose(address target, bytes calldata data) external onlySigner returns (uint256) {
        require(
            mode == GovernanceMode.Multisig || mode == GovernanceMode.TokenVote,
            "Governance: proposals not enabled"
        );

        uint256 proposalId = proposalCount++;
        Proposal storage p = proposals[proposalId];
        p.id = keccak256(abi.encodePacked(proposalId, target, data));
        p.proposer = msg.sender;
        p.callData = data;
        p.target = target;
        p.createdAt = block.timestamp;
        p.expiresAt = block.timestamp + PROPOSAL_DURATION;

        // Auto-approve by proposer
        p.hasApproved[msg.sender] = true;
        p.approvals = 1;

        emit ProposalCreated(proposalId, msg.sender, target);
        emit ProposalApproved(proposalId, msg.sender);

        // Auto-execute if threshold is 1
        if (p.approvals >= threshold) {
            _executeProposal(proposalId);
        }

        return proposalId;
    }

    function approve(uint256 proposalId) external onlySigner {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Governance: already executed");
        require(block.timestamp < p.expiresAt, "Governance: expired");
        require(!p.hasApproved[msg.sender], "Governance: already approved");

        p.hasApproved[msg.sender] = true;
        p.approvals++;

        emit ProposalApproved(proposalId, msg.sender);

        if (p.approvals >= threshold) {
            _executeProposal(proposalId);
        }
    }

    function _executeProposal(uint256 proposalId) internal {
        Proposal storage p = proposals[proposalId];
        require(!p.executed, "Governance: already executed");
        p.executed = true;

        (bool success, bytes memory result) = p.target.call(p.callData);
        require(success, string(result));

        emit ProposalExecuted(proposalId);
    }

    // ─── Admin Functions ─────────────────────────────────────────────

    function addSigner(address signer) external onlyAdmin {
        require(!isSigner[signer], "Governance: already signer");
        signers.push(signer);
        isSigner[signer] = true;
        emit SignerAdded(signer);
    }

    function removeSigner(address signer) external onlyAdmin {
        require(isSigner[signer], "Governance: not signer");
        require(signers.length > threshold, "Governance: would break threshold");
        isSigner[signer] = false;

        // Remove from array
        for (uint256 i = 0; i < signers.length; i++) {
            if (signers[i] == signer) {
                signers[i] = signers[signers.length - 1];
                signers.pop();
                break;
            }
        }
        emit SignerRemoved(signer);
    }

    function setThreshold(uint256 _threshold) external onlyAdmin {
        require(_threshold > 0 && _threshold <= signers.length, "Governance: invalid threshold");
        uint256 old = threshold;
        threshold = _threshold;
        emit ThresholdChanged(old, _threshold);
    }

    function changeMode(GovernanceMode _mode) external onlyAdmin {
        GovernanceMode old = mode;
        mode = _mode;
        emit GovernanceModeChanged(old, _mode);
    }

    function transferAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "Governance: zero address");
        admin = newAdmin;
    }

    // ─── View Functions ──────────────────────────────────────────────

    function getSigners() external view returns (address[] memory) {
        return signers;
    }

    function getSignerCount() external view returns (uint256) {
        return signers.length;
    }
}
