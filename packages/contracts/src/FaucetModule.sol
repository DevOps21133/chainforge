// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ModuleBase} from "./proxy/UUPSUpgradeable.sol";

/// @title FaucetModule - Testnet faucet with rate limiting
/// @notice Dispenses native tokens to addresses with configurable cooldown and amount
contract FaucetModule is ModuleBase {
    /// @notice Amount to dispense per request
    uint256 public dripAmount;

    /// @notice Cooldown period between requests (per address)
    uint256 public cooldown;

    /// @notice Last request timestamp per address
    mapping(address => uint256) public lastRequest;

    /// @notice Total dispensed amount
    uint256 public totalDispensed;

    /// @notice Whether the faucet is active
    bool public active;

    event Dripped(address indexed recipient, uint256 amount);
    event DripAmountChanged(uint256 oldAmount, uint256 newAmount);
    event CooldownChanged(uint256 oldCooldown, uint256 newCooldown);
    event FaucetToggled(bool active);
    event FaucetFunded(address indexed funder, uint256 amount);

    function initialize(
        address _registry,
        uint256 _dripAmount,
        uint256 _cooldown
    ) external initializer {
        __ModuleBase_init(_registry);
        dripAmount = _dripAmount > 0 ? _dripAmount : 0.1 ether;
        cooldown = _cooldown > 0 ? _cooldown : 1 hours;
        active = true;
    }

    // ─── Faucet Operations ───────────────────────────────────────────

    /// @notice Request tokens from the faucet
    function drip(address recipient) external {
        require(active, "Faucet: not active");
        require(recipient != address(0), "Faucet: zero address");
        require(
            block.timestamp >= lastRequest[recipient] + cooldown,
            "Faucet: cooldown not expired"
        );
        require(address(this).balance >= dripAmount, "Faucet: insufficient balance");

        lastRequest[recipient] = block.timestamp;
        totalDispensed += dripAmount;

        (bool success,) = recipient.call{value: dripAmount}("");
        require(success, "Faucet: transfer failed");

        emit Dripped(recipient, dripAmount);
    }

    /// @notice Check if an address can request tokens
    function canDrip(address recipient) external view returns (bool) {
        if (!active) return false;
        if (address(this).balance < dripAmount) return false;
        return block.timestamp >= lastRequest[recipient] + cooldown;
    }

    /// @notice Time until an address can request again
    function timeUntilDrip(address recipient) external view returns (uint256) {
        uint256 nextTime = lastRequest[recipient] + cooldown;
        if (block.timestamp >= nextTime) return 0;
        return nextTime - block.timestamp;
    }

    // ─── Admin Functions ─────────────────────────────────────────────

    function setDripAmount(uint256 _amount) external onlyGovernance {
        uint256 old = dripAmount;
        dripAmount = _amount;
        emit DripAmountChanged(old, _amount);
    }

    function setCooldown(uint256 _cooldown) external onlyGovernance {
        uint256 old = cooldown;
        cooldown = _cooldown;
        emit CooldownChanged(old, _cooldown);
    }

    function setActive(bool _active) external onlyGovernance {
        active = _active;
        emit FaucetToggled(_active);
    }

    // ─── View Functions ──────────────────────────────────────────────

    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }

    /// @notice Fund the faucet
    receive() external payable {
        emit FaucetFunded(msg.sender, msg.value);
    }
}
