// Package core provides the genesis generation and chain initialization logic.
package core

import (
	"encoding/json"
	"fmt"
	"math/big"

	"github.com/chainforge/chain-engine/core/config"
	"github.com/ethereum/go-ethereum/common"
	"github.com/ethereum/go-ethereum/common/hexutil"
	"github.com/ethereum/go-ethereum/core"
	"github.com/ethereum/go-ethereum/params"
)

// System contract addresses — deterministic, pre-deployed in genesis
var (
	RegistryAddress         = common.HexToAddress("0xCF00000000000000000000000000000000000001")
	GovernanceAddress       = common.HexToAddress("0xCF00000000000000000000000000000000000002")
	GasConfigAddress        = common.HexToAddress("0xCF00000000000000000000000000000000000003")
	PermissionsAddress      = common.HexToAddress("0xCF00000000000000000000000000000000000004")
	ValidatorManagerAddress = common.HexToAddress("0xCF00000000000000000000000000000000000005")
	FaucetAddress           = common.HexToAddress("0xCF00000000000000000000000000000000000006")
	BridgeAddress           = common.HexToAddress("0xCF00000000000000000000000000000000000007")
)

// GenesisResult contains the generated genesis and metadata
type GenesisResult struct {
	Genesis     *core.Genesis          `json:"genesis"`
	Addresses   map[string]string      `json:"addresses"`
	ChainConfig *config.ChainConfig    `json:"chain_config"`
}

// GenerateGenesis creates a geth-compatible genesis.json from user config
func GenerateGenesis(cfg *config.ChainConfig) (*GenesisResult, error) {
	if err := cfg.Validate(); err != nil {
		return nil, fmt.Errorf("invalid config: %w", err)
	}

	genesis := &core.Genesis{
		Config:     buildChainConfig(cfg),
		Nonce:      0,
		Timestamp:  0,
		GasLimit:   cfg.GasLimit,
		Difficulty: big.NewInt(1),
		Alloc:      make(core.GenesisAlloc),
	}

	// Configure consensus-specific fields
	switch cfg.Consensus {
	case "poa":
		genesis.ExtraData = buildCliqueExtraData(cfg.Validators)
	case "pos":
		// Beacon chain config — no extra data needed for genesis
	}

	// Allocate initial supply to admin
	adminAddr := common.HexToAddress(cfg.AdminAddress)
	genesis.Alloc[adminAddr] = core.GenesisAccount{
		Balance: cfg.InitialSupplyBig(),
	}

	// Extra allocations (from config)
	for addr, balance := range cfg.ExtraAlloc {
		bal, ok := new(big.Int).SetString(balance, 10)
		if !ok {
			return nil, fmt.Errorf("invalid balance for %s: %s", addr, balance)
		}
		genesis.Alloc[common.HexToAddress(addr)] = core.GenesisAccount{
			Balance: bal,
		}
	}

	// Fund faucet if enabled
	if cfg.Modules.Faucet {
		faucetFunding := new(big.Int).Mul(big.NewInt(10000), new(big.Int).Exp(big.NewInt(10), big.NewInt(18), nil))
		genesis.Alloc[FaucetAddress] = core.GenesisAccount{
			Balance: faucetFunding,
		}
	}

	// Fund bridge if enabled
	if cfg.Modules.Bridge {
		genesis.Alloc[BridgeAddress] = core.GenesisAccount{
			Balance: big.NewInt(0),
		}
	}

	// Fund validator accounts with some initial balance
	validatorBalance := new(big.Int).Mul(big.NewInt(100), new(big.Int).Exp(big.NewInt(10), big.NewInt(18), nil))
	for _, v := range cfg.Validators {
		addr := common.HexToAddress(v)
		if existing, ok := genesis.Alloc[addr]; ok {
			existing.Balance = new(big.Int).Add(existing.Balance, validatorBalance)
			genesis.Alloc[addr] = existing
		} else {
			genesis.Alloc[addr] = core.GenesisAccount{
				Balance: validatorBalance,
			}
		}
	}

	addresses := map[string]string{
		"registry":          RegistryAddress.Hex(),
		"governance":        GovernanceAddress.Hex(),
		"gas_config":        GasConfigAddress.Hex(),
		"permissions":       PermissionsAddress.Hex(),
		"validator_manager": ValidatorManagerAddress.Hex(),
		"faucet":            FaucetAddress.Hex(),
		"bridge":            BridgeAddress.Hex(),
	}

	return &GenesisResult{
		Genesis:     genesis,
		Addresses:   addresses,
		ChainConfig: cfg,
	}, nil
}

// buildChainConfig creates the geth chain config params
func buildChainConfig(cfg *config.ChainConfig) *params.ChainConfig {
	chainCfg := &params.ChainConfig{
		ChainID:             big.NewInt(int64(cfg.ChainID)),
		HomesteadBlock:      big.NewInt(0),
		EIP150Block:         big.NewInt(0),
		EIP155Block:         big.NewInt(0),
		EIP158Block:         big.NewInt(0),
		ByzantiumBlock:      big.NewInt(0),
		ConstantinopleBlock: big.NewInt(0),
		PetersburgBlock:     big.NewInt(0),
		IstanbulBlock:       big.NewInt(0),
		MuirGlacierBlock:    big.NewInt(0),
		BerlinBlock:         big.NewInt(0),
		LondonBlock:         big.NewInt(0),
		ShanghaiTime:        newUint64(0),
	}

	if cfg.Consensus == "poa" {
		chainCfg.Clique = &params.CliqueConfig{
			Period: cfg.BlockTime,
			Epoch:  30000,
		}
	}

	return chainCfg
}

// buildCliqueExtraData creates the extra data field for Clique PoA genesis
// Format: 32 bytes vanity + N*20 bytes signer addresses + 65 bytes signature
func buildCliqueExtraData(validators []string) []byte {
	extra := make([]byte, 32) // 32 bytes vanity
	copy(extra, []byte("ChainForge"))

	// Append signer addresses
	for _, v := range validators {
		addr := common.HexToAddress(v)
		extra = append(extra, addr.Bytes()...)
	}

	// Append 65 zero bytes for the seal
	extra = append(extra, make([]byte, 65)...)
	return extra
}

// GenesisToJSON serializes genesis to JSON for use with geth init
func GenesisToJSON(genesis *core.Genesis) ([]byte, error) {
	return json.MarshalIndent(genesis, "", "  ")
}

// Helper to create *uint64
func newUint64(v uint64) *uint64 {
	return &v
}

// ExportableGenesis is a simplified genesis format for external tooling
type ExportableGenesis struct {
	Config     interface{}                   `json:"config"`
	Nonce      string                        `json:"nonce"`
	Timestamp  string                        `json:"timestamp"`
	ExtraData  string                        `json:"extraData"`
	GasLimit   string                        `json:"gasLimit"`
	Difficulty string                        `json:"difficulty"`
	Alloc      map[string]ExportableAccount  `json:"alloc"`
}

type ExportableAccount struct {
	Balance string `json:"balance"`
}

// ToExportable converts genesis to a format that works with standard geth init
func ToExportable(genesis *core.Genesis) *ExportableGenesis {
	alloc := make(map[string]ExportableAccount)
	for addr, account := range genesis.Alloc {
		alloc[addr.Hex()[2:]] = ExportableAccount{
			Balance: hexutil.EncodeBig(account.Balance),
		}
	}

	return &ExportableGenesis{
		Config:     genesis.Config,
		Nonce:      "0x0",
		Timestamp:  "0x0",
		ExtraData:  hexutil.Encode(genesis.ExtraData),
		GasLimit:   hexutil.EncodeUint64(genesis.GasLimit),
		Difficulty: "0x1",
		Alloc:      alloc,
	}
}
