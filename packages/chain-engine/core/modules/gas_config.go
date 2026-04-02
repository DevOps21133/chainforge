package modules

// GasConfig holds the Go-side gas configuration state
type GasConfig struct {
	TokenName    string `json:"token_name"`
	TokenSymbol  string `json:"token_symbol"`
	TokenDecimals uint8 `json:"token_decimals"`
	CustomBaseFee uint64 `json:"custom_base_fee"`
	GaslessEnabled bool  `json:"gasless_enabled"`
}

// NewGasConfig creates a default gas configuration
func NewGasConfig(name, symbol string) *GasConfig {
	return &GasConfig{
		TokenName:     name,
		TokenSymbol:   symbol,
		TokenDecimals: 18,
	}
}
