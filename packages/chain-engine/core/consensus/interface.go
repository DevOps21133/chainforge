// Package consensus defines the swappable consensus interface for ChainForge.
package consensus

import (
	"github.com/ethereum/go-ethereum/core/types"
)

// Engine defines the interface that all consensus engines must implement.
// This allows hot-swapping between PoA (Clique) and PoS (Beacon) without
// changing the rest of the chain engine code.
type Engine interface {
	// Type returns the consensus engine type name
	Type() string

	// VerifyHeader checks whether a header conforms to the consensus rules
	VerifyHeader(header *types.Header) error

	// Author returns the address that minted the block
	Author(header *types.Header) (string, error)

	// IsValidator checks if an address is a current validator
	IsValidator(address string) bool

	// GetValidators returns the current validator set
	GetValidators() []string

	// BlockTime returns the target block time in seconds
	BlockTime() uint64
}

// Config holds consensus-agnostic configuration
type Config struct {
	Type       string   `json:"type"` // "poa" or "pos"
	BlockTime  uint64   `json:"block_time"`
	Validators []string `json:"validators"`
	Epoch      uint64   `json:"epoch"`
}
