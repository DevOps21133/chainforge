package consensus

import (
	"fmt"
	"strings"

	"github.com/ethereum/go-ethereum/core/types"
)

// PoAEngine implements the Engine interface using Clique (Proof of Authority).
// This wraps geth's built-in Clique consensus — battle-tested, zero extra infra.
type PoAEngine struct {
	config     *Config
	validators map[string]bool
}

// NewPoAEngine creates a new PoA consensus engine
func NewPoAEngine(cfg *Config) *PoAEngine {
	validators := make(map[string]bool)
	for _, v := range cfg.Validators {
		validators[strings.ToLower(v)] = true
	}
	return &PoAEngine{
		config:     cfg,
		validators: validators,
	}
}

func (e *PoAEngine) Type() string {
	return "poa"
}

func (e *PoAEngine) VerifyHeader(header *types.Header) error {
	// Clique consensus validation is handled by geth's built-in engine.
	// This is a wrapper for our module system to query consensus state.
	if header == nil {
		return fmt.Errorf("nil header")
	}
	return nil
}

func (e *PoAEngine) Author(header *types.Header) (string, error) {
	if header == nil {
		return "", fmt.Errorf("nil header")
	}
	return header.Coinbase.Hex(), nil
}

func (e *PoAEngine) IsValidator(address string) bool {
	return e.validators[strings.ToLower(address)]
}

func (e *PoAEngine) GetValidators() []string {
	result := make([]string, 0, len(e.validators))
	for v := range e.validators {
		result = append(result, v)
	}
	return result
}

func (e *PoAEngine) BlockTime() uint64 {
	return e.config.BlockTime
}

// AddValidator adds a validator to the set (called when ValidatorManager contract emits event)
func (e *PoAEngine) AddValidator(address string) {
	e.validators[strings.ToLower(address)] = true
}

// RemoveValidator removes a validator from the set
func (e *PoAEngine) RemoveValidator(address string) {
	delete(e.validators, strings.ToLower(address))
}
