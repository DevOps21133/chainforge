// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ModuleBase} from "./proxy/UUPSUpgradeable.sol";

/// @title ValidatorManager - Add/remove validators without chain restart
/// @notice For PoA chains, manages the active validator set.
///         Validators must be proposed and confirmed (2-step for safety).
contract ValidatorManager is ModuleBase {
    struct Validator {
        address addr;
        bool active;
        uint256 addedAt;
        string name; // Optional display name
    }

    /// @notice Active validator set
    mapping(address => Validator) public validators;
    address[] public validatorList;
    uint256 public activeCount;

    /// @notice Pending validator additions (require confirmation)
    mapping(address => bool) public pendingAdditions;
    mapping(address => bool) public pendingRemovals;

    /// @notice Minimum validators required
    uint256 public minValidators;

    event ValidatorProposed(address indexed validator, string name);
    event ValidatorConfirmed(address indexed validator);
    event ValidatorRemovalProposed(address indexed validator);
    event ValidatorRemoved(address indexed validator);
    event MinValidatorsChanged(uint256 oldMin, uint256 newMin);

    function initialize(
        address _registry,
        address[] calldata _initialValidators,
        uint256 _minValidators
    ) external initializer {
        __ModuleBase_init(_registry);
        minValidators = _minValidators > 0 ? _minValidators : 1;

        for (uint256 i = 0; i < _initialValidators.length; i++) {
            address v = _initialValidators[i];
            validators[v] = Validator({
                addr: v,
                active: true,
                addedAt: block.timestamp,
                name: ""
            });
            validatorList.push(v);
            activeCount++;
        }
    }

    // ─── Validator Management ────────────────────────────────────────

    function proposeValidator(address _validator, string calldata _name) external onlyGovernance {
        require(validators[_validator].addr == address(0), "Validator: already exists");
        require(!pendingAdditions[_validator], "Validator: already pending");
        pendingAdditions[_validator] = true;

        // Pre-create the validator record (inactive until confirmed)
        validators[_validator] = Validator({
            addr: _validator,
            active: false,
            addedAt: 0,
            name: _name
        });

        emit ValidatorProposed(_validator, _name);
    }

    function confirmValidator(address _validator) external onlyGovernance {
        require(pendingAdditions[_validator], "Validator: not pending");
        pendingAdditions[_validator] = false;

        validators[_validator].active = true;
        validators[_validator].addedAt = block.timestamp;
        validatorList.push(_validator);
        activeCount++;

        emit ValidatorConfirmed(_validator);
    }

    function proposeRemoval(address _validator) external onlyGovernance {
        require(validators[_validator].active, "Validator: not active");
        require(activeCount > minValidators, "Validator: would go below minimum");
        pendingRemovals[_validator] = true;
        emit ValidatorRemovalProposed(_validator);
    }

    function confirmRemoval(address _validator) external onlyGovernance {
        require(pendingRemovals[_validator], "Validator: removal not pending");
        require(activeCount > minValidators, "Validator: would go below minimum");

        pendingRemovals[_validator] = false;
        validators[_validator].active = false;
        activeCount--;

        // Remove from list
        for (uint256 i = 0; i < validatorList.length; i++) {
            if (validatorList[i] == _validator) {
                validatorList[i] = validatorList[validatorList.length - 1];
                validatorList.pop();
                break;
            }
        }

        emit ValidatorRemoved(_validator);
    }

    function setMinValidators(uint256 _min) external onlyGovernance {
        require(_min > 0, "Validator: min must be > 0");
        require(_min <= activeCount, "Validator: min exceeds active count");
        uint256 old = minValidators;
        minValidators = _min;
        emit MinValidatorsChanged(old, _min);
    }

    // ─── View Functions ──────────────────────────────────────────────

    function getValidators() external view returns (address[] memory) {
        return validatorList;
    }

    function getActiveValidators() external view returns (address[] memory) {
        address[] memory active = new address[](activeCount);
        uint256 idx = 0;
        for (uint256 i = 0; i < validatorList.length; i++) {
            if (validators[validatorList[i]].active) {
                active[idx++] = validatorList[i];
            }
        }
        return active;
    }

    function isValidator(address _addr) external view returns (bool) {
        return validators[_addr].active;
    }

    function getValidatorCount() external view returns (uint256) {
        return activeCount;
    }
}
