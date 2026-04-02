package consensus

import (
	"fmt"
	"strings"

	"github.com/ethereum/go-ethereum/core/types"
)

// PoSEngine implements the Engine interface for Proof of Stake (Beacon-style).
// Phase 2 implementation — stub for now, will integrate with beacon chain client.
type PoSEngine struct {
	config     *Config
	validators map[string]bool
}

// NewPoSEngine creates a new PoS consensus engine
func NewPoSEngine(cfg *Config) *PoSEngine {
	validators := make(map[string]bool)
	for _, v := range cfg.Validators {
		validators[strings.ToLower(v)] = true
	}
	return &PoSEngine{
		config:     cfg,
		validators: validators,
	}
}

func (e *PoSEngine) Type() string {
	return "pos"
}

func (e *PoSEngine) VerifyHeader(header *types.Header) error {
	if header == nil {
		return fmt.Errorf("nil header")
	}
	// PoS header validation will be implemented with beacon chain integration
	return nil
}

func (e *PoSEngine) Author(header *types.Header) (string, error) {
	if header == nil {
		return "", fmt.Errorf("nil header")
	}
	return header.Coinbase.Hex(), nil
}

func (e *PoSEngine) IsValidator(address string) bool {
	return e.validators[strings.ToLower(address)]
}

func (e *PoSEngine) GetValidators() []string {
	result := make([]string, 0, len(e.validators))
	for v := range e.validators {
		result = append(result, v)
	}
	return result
}

func (e *PoSEngine) BlockTime() uint64 {
	return e.config.BlockTime
}
