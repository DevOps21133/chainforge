// Package config handles reading and translating user's drag-drop JSON configuration
// into chain parameters that the engine can consume.
package config

import (
	"encoding/json"
	"fmt"
	"math/big"
	"os"
)

// ChainConfig represents the user's chain configuration from the UI builder.
// This is the JSON that the drag-and-drop UI produces.
type ChainConfig struct {
	ChainID       uint64            `json:"chain_id"`
	ChainName     string            `json:"chain_name"`
	Consensus     string            `json:"consensus"` // "poa" or "pos"
	BlockTime     uint64            `json:"block_time"`
	GasLimit      uint64            `json:"gas_limit"`
	GasToken      string            `json:"gas_token"` // "native"
	GasTokenName  string            `json:"gas_token_name"`
	GasTokenSymbol string           `json:"gas_token_symbol"`
	InitialSupply string            `json:"initial_supply"` // wei string
	Permissions   string            `json:"permissions"`    // "open", "allowlist", "kyc"
	Governance    string            `json:"governance"`     // "single_admin", "multisig", "token_vote"
	AdminAddress  string            `json:"admin_address"`
	Validators    []string          `json:"validators"`
	Modules       ModuleConfig      `json:"modules"`
	Branding      BrandingConfig    `json:"branding"`
	ExtraAlloc    map[string]string `json:"extra_alloc"` // address => balance (wei)
}

// ModuleConfig represents which optional modules are enabled
type ModuleConfig struct {
	Bridge   bool `json:"bridge"`
	Explorer bool `json:"explorer"`
	Faucet   bool `json:"faucet"`
}

// BrandingConfig holds chain branding information
type BrandingConfig struct {
	PrimaryColor string `json:"primary_color"`
	LogoURL      string `json:"logo_url"`
}

// DefaultConfig returns a sensible default configuration
func DefaultConfig() *ChainConfig {
	return &ChainConfig{
		ChainID:        74312,
		ChainName:      "MyChain",
		Consensus:      "poa",
		BlockTime:      2,
		GasLimit:       30000000,
		GasToken:       "native",
		GasTokenName:   "Ether",
		GasTokenSymbol: "ETH",
		InitialSupply:  "1000000000000000000000000", // 1M tokens
		Permissions:    "open",
		Governance:     "single_admin",
		Validators:     []string{},
		Modules: ModuleConfig{
			Bridge:   false,
			Explorer: true,
			Faucet:   true,
		},
		Branding: BrandingConfig{
			PrimaryColor: "#00ff88",
		},
	}
}

// LoadFromFile reads a chain config from a JSON file
func LoadFromFile(path string) (*ChainConfig, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("failed to read config file: %w", err)
	}
	return LoadFromJSON(data)
}

// LoadFromJSON parses chain config from JSON bytes
func LoadFromJSON(data []byte) (*ChainConfig, error) {
	cfg := DefaultConfig()
	if err := json.Unmarshal(data, cfg); err != nil {
		return nil, fmt.Errorf("failed to parse config: %w", err)
	}
	if err := cfg.Validate(); err != nil {
		return nil, err
	}
	return cfg, nil
}

// Validate checks the configuration for errors
func (c *ChainConfig) Validate() error {
	if c.ChainID == 0 {
		return fmt.Errorf("chain_id must be > 0")
	}
	if c.ChainName == "" {
		return fmt.Errorf("chain_name is required")
	}
	if c.Consensus != "poa" && c.Consensus != "pos" {
		return fmt.Errorf("consensus must be 'poa' or 'pos', got '%s'", c.Consensus)
	}
	if c.BlockTime < 1 || c.BlockTime > 60 {
		return fmt.Errorf("block_time must be 1-60 seconds, got %d", c.BlockTime)
	}
	if c.GasLimit < 1000000 {
		return fmt.Errorf("gas_limit must be >= 1000000, got %d", c.GasLimit)
	}
	if c.AdminAddress == "" {
		return fmt.Errorf("admin_address is required")
	}
	if c.Consensus == "poa" && len(c.Validators) == 0 {
		return fmt.Errorf("at least one validator is required for PoA consensus")
	}
	return nil
}

// InitialSupplyBig returns the initial supply as a *big.Int
func (c *ChainConfig) InitialSupplyBig() *big.Int {
	supply, ok := new(big.Int).SetString(c.InitialSupply, 10)
	if !ok {
		supply = new(big.Int).Mul(big.NewInt(1000000), new(big.Int).Exp(big.NewInt(10), big.NewInt(18), nil))
	}
	return supply
}

// GovernanceMode returns the numeric governance mode for the contract
func (c *ChainConfig) GovernanceMode() uint8 {
	switch c.Governance {
	case "multisig":
		return 1
	case "token_vote":
		return 2
	default:
		return 0 // single_admin
	}
}

// PermissionMode returns the numeric permission mode for the contract
func (c *ChainConfig) PermissionMode() uint8 {
	switch c.Permissions {
	case "allowlist":
		return 1
	case "kyc":
		return 2
	default:
		return 0 // open
	}
}

// ToJSON serializes the config to JSON
func (c *ChainConfig) ToJSON() ([]byte, error) {
	return json.MarshalIndent(c, "", "  ")
}
