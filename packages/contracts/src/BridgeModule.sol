// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ModuleBase} from "./proxy/UUPSUpgradeable.sol";

/// @title BridgeModule - Lock-and-mint bridge between ETH mainnet and custom chain
/// @notice Phase 1: simple lock/unlock with trusted relayer. Phase 2: light client verification.
contract BridgeModule is ModuleBase {
    struct BridgeRequest {
        address sender;
        address recipient;
        uint256 amount;
        uint256 sourceChainId;
        uint256 destChainId;
        uint256 nonce;
        uint256 timestamp;
        bool processed;
    }

    /// @notice Trusted relayer that processes bridge requests
    address public relayer;

    /// @notice Bridge nonce for replay protection
    uint256 public nonce;

    /// @notice Processed bridge requests (indexed by hash)
    mapping(bytes32 => bool) public processedRequests;

    /// @notice Deposit records
    mapping(uint256 => BridgeRequest) public deposits;
    uint256 public depositCount;

    /// @notice Bridge fee (in basis points, e.g., 10 = 0.1%)
    uint256 public feeBps;

    /// @notice Accumulated fees
    uint256 public accumulatedFees;

    /// @notice Bridge is paused
    bool public paused;

    /// @notice Daily bridge limit per address
    uint256 public dailyLimit;
    mapping(address => mapping(uint256 => uint256)) public dailyUsage; // address => day => amount

    event Deposited(
        uint256 indexed depositId,
        address indexed sender,
        address indexed recipient,
        uint256 amount,
        uint256 destChainId,
        uint256 nonce
    );
    event Withdrawn(bytes32 indexed requestHash, address indexed recipient, uint256 amount);
    event RelayerChanged(address oldRelayer, address newRelayer);
    event FeeChanged(uint256 oldFee, uint256 newFee);
    event BridgePaused(bool paused);
    event FeesCollected(address to, uint256 amount);
    event DailyLimitChanged(uint256 oldLimit, uint256 newLimit);

    modifier whenNotPaused() {
        require(!paused, "Bridge: paused");
        _;
    }

    modifier onlyRelayer() {
        require(msg.sender == relayer, "Bridge: not relayer");
        _;
    }

    function initialize(
        address _registry,
        address _relayer,
        uint256 _feeBps,
        uint256 _dailyLimit
    ) external initializer {
        __ModuleBase_init(_registry);
        relayer = _relayer;
        feeBps = _feeBps;
        dailyLimit = _dailyLimit > 0 ? _dailyLimit : 100 ether;
    }

    // ─── Bridge Operations ───────────────────────────────────────────

    /// @notice Deposit native tokens to bridge to another chain
    function deposit(address recipient, uint256 destChainId) external payable whenNotPaused {
        require(msg.value > 0, "Bridge: zero amount");
        require(recipient != address(0), "Bridge: zero recipient");

        // Check daily limit
        uint256 today = block.timestamp / 1 days;
        dailyUsage[msg.sender][today] += msg.value;
        require(dailyUsage[msg.sender][today] <= dailyLimit, "Bridge: daily limit exceeded");

        // Calculate fee
        uint256 fee = (msg.value * feeBps) / 10000;
        uint256 netAmount = msg.value - fee;
        accumulatedFees += fee;

        uint256 currentNonce = nonce++;
        uint256 depositId = depositCount++;

        deposits[depositId] = BridgeRequest({
            sender: msg.sender,
            recipient: recipient,
            amount: netAmount,
            sourceChainId: block.chainid,
            destChainId: destChainId,
            nonce: currentNonce,
            timestamp: block.timestamp,
            processed: false
        });

        emit Deposited(depositId, msg.sender, recipient, netAmount, destChainId, currentNonce);
    }

    /// @notice Relayer processes a bridge request from the source chain (mints/unlocks on this side)
    function withdraw(
        address recipient,
        uint256 amount,
        uint256 sourceChainId,
        uint256 sourceNonce,
        bytes calldata /* signature - for future light client verification */
    ) external onlyRelayer whenNotPaused {
        bytes32 requestHash = keccak256(
            abi.encodePacked(recipient, amount, sourceChainId, block.chainid, sourceNonce)
        );
        require(!processedRequests[requestHash], "Bridge: already processed");

        processedRequests[requestHash] = true;

        (bool success,) = recipient.call{value: amount}("");
        require(success, "Bridge: transfer failed");

        emit Withdrawn(requestHash, recipient, amount);
    }

    // ─── Admin Functions ─────────────────────────────────────────────

    function setRelayer(address _relayer) external onlyGovernance {
        address old = relayer;
        relayer = _relayer;
        emit RelayerChanged(old, _relayer);
    }

    function setFee(uint256 _feeBps) external onlyGovernance {
        require(_feeBps <= 1000, "Bridge: fee too high"); // Max 10%
        uint256 old = feeBps;
        feeBps = _feeBps;
        emit FeeChanged(old, _feeBps);
    }

    function setPaused(bool _paused) external onlyGovernance {
        paused = _paused;
        emit BridgePaused(_paused);
    }

    function setDailyLimit(uint256 _limit) external onlyGovernance {
        uint256 old = dailyLimit;
        dailyLimit = _limit;
        emit DailyLimitChanged(old, _limit);
    }

    function collectFees(address to) external onlyGovernance {
        uint256 amount = accumulatedFees;
        accumulatedFees = 0;
        (bool success,) = to.call{value: amount}("");
        require(success, "Bridge: fee transfer failed");
        emit FeesCollected(to, amount);
    }

    // ─── View Functions ──────────────────────────────────────────────

    function getDeposit(uint256 depositId) external view returns (BridgeRequest memory) {
        return deposits[depositId];
    }

    function getDailyUsage(address account) external view returns (uint256) {
        uint256 today = block.timestamp / 1 days;
        return dailyUsage[account][today];
    }

    function getRemainingDailyLimit(address account) external view returns (uint256) {
        uint256 today = block.timestamp / 1 days;
        uint256 used = dailyUsage[account][today];
        return used >= dailyLimit ? 0 : dailyLimit - used;
    }

    /// @notice Allow the bridge to receive native tokens (for funding withdrawals)
    receive() external payable {}
}
