// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ModuleBase} from "./proxy/UUPSUpgradeable.sol";

/// @title GasConfigModule - Custom gas pricing and gasless transaction support
/// @notice Controls gas token configuration, base fee, and gasless relay whitelist
contract GasConfigModule is ModuleBase {
    /// @notice Gas token metadata (display only - native token is always used for gas)
    string public tokenName;
    string public tokenSymbol;
    uint8 public tokenDecimals;

    /// @notice Custom base fee (0 = use default EIP-1559)
    uint256 public customBaseFee;

    /// @notice Whether gasless relay is enabled
    bool public gaslessEnabled;

    /// @notice Trusted relayer addresses that can submit gasless transactions
    mapping(address => bool) public trustedRelayers;
    address[] public relayerList;

    /// @notice Addresses exempt from gas fees (subsidized by chain operator)
    mapping(address => bool) public gasExempt;

    /// @notice Maximum gas subsidy per block
    uint256 public maxSubsidyPerBlock;
    uint256 public currentBlockSubsidy;
    uint256 public lastSubsidyBlock;

    event GasTokenConfigured(string name, string symbol, uint8 decimals);
    event BaseFeeUpdated(uint256 oldFee, uint256 newFee);
    event GaslessToggled(bool enabled);
    event RelayerAdded(address relayer);
    event RelayerRemoved(address relayer);
    event GasExemptionSet(address account, bool exempt);
    event MaxSubsidyUpdated(uint256 oldMax, uint256 newMax);

    function initialize(
        address _registry,
        string calldata _tokenName,
        string calldata _tokenSymbol,
        uint8 _tokenDecimals
    ) external initializer {
        __ModuleBase_init(_registry);
        tokenName = _tokenName;
        tokenSymbol = _tokenSymbol;
        tokenDecimals = _tokenDecimals;
        maxSubsidyPerBlock = 1 ether; // Default 1 token max subsidy per block
    }

    // ─── Configuration ───────────────────────────────────────────────

    function setTokenMetadata(
        string calldata _name,
        string calldata _symbol,
        uint8 _decimals
    ) external onlyGovernance {
        tokenName = _name;
        tokenSymbol = _symbol;
        tokenDecimals = _decimals;
        emit GasTokenConfigured(_name, _symbol, _decimals);
    }

    function setBaseFee(uint256 _baseFee) external onlyGovernance {
        uint256 old = customBaseFee;
        customBaseFee = _baseFee;
        emit BaseFeeUpdated(old, _baseFee);
    }

    function setGasless(bool _enabled) external onlyGovernance {
        gaslessEnabled = _enabled;
        emit GaslessToggled(_enabled);
    }

    function addRelayer(address _relayer) external onlyGovernance {
        require(!trustedRelayers[_relayer], "GasConfig: already relayer");
        trustedRelayers[_relayer] = true;
        relayerList.push(_relayer);
        emit RelayerAdded(_relayer);
    }

    function removeRelayer(address _relayer) external onlyGovernance {
        require(trustedRelayers[_relayer], "GasConfig: not relayer");
        trustedRelayers[_relayer] = false;
        for (uint256 i = 0; i < relayerList.length; i++) {
            if (relayerList[i] == _relayer) {
                relayerList[i] = relayerList[relayerList.length - 1];
                relayerList.pop();
                break;
            }
        }
        emit RelayerRemoved(_relayer);
    }

    function setGasExemption(address _account, bool _exempt) external onlyGovernance {
        gasExempt[_account] = _exempt;
        emit GasExemptionSet(_account, _exempt);
    }

    function setMaxSubsidyPerBlock(uint256 _max) external onlyGovernance {
        uint256 old = maxSubsidyPerBlock;
        maxSubsidyPerBlock = _max;
        emit MaxSubsidyUpdated(old, _max);
    }

    // ─── View Functions ──────────────────────────────────────────────

    function getRelayers() external view returns (address[] memory) {
        return relayerList;
    }

    function isGasExempt(address _account) external view returns (bool) {
        return gasExempt[_account];
    }

    function getTokenInfo() external view returns (string memory, string memory, uint8) {
        return (tokenName, tokenSymbol, tokenDecimals);
    }
}
