// Package precompiles provides custom EVM precompiled contracts for ChainForge.
// The module_manager precompile allows hot-swapping modules at the EVM level
// without requiring a hard fork.
package precompiles

import (
	"encoding/json"
	"fmt"

	"github.com/chainforge/chain-engine/core/modules"
	"github.com/ethereum/go-ethereum/common"
)

// ModuleManagerPrecompile address: 0xCF00000000000000000000000000000000000100
var ModuleManagerAddress = common.HexToAddress("0xCF00000000000000000000000000000000000100")

// ModuleManagerPrecompile provides EVM-level access to the module registry.
// Smart contracts can call this precompile to query module status without
// needing to know the module registry contract address.
type ModuleManagerPrecompile struct {
	registry *modules.Registry
}

// NewModuleManagerPrecompile creates a new module manager precompile
func NewModuleManagerPrecompile(registry *modules.Registry) *ModuleManagerPrecompile {
	return &ModuleManagerPrecompile{
		registry: registry,
	}
}

// RequiredGas returns the gas cost for the precompile call
func (p *ModuleManagerPrecompile) RequiredGas(input []byte) uint64 {
	return 2000 // Fixed gas cost for module queries
}

// Run executes the precompile. Input format:
// - First 4 bytes: function selector
// - Remaining bytes: ABI-encoded arguments
//
// Supported functions:
// - getModule(string name) -> (address proxy, address impl, string version, bool active)
// - isActive(string name) -> bool
// - getAllModules() -> Module[]
func (p *ModuleManagerPrecompile) Run(input []byte) ([]byte, error) {
	if len(input) < 4 {
		return nil, fmt.Errorf("input too short")
	}

	// Simple selector-based dispatch
	selector := input[:4]
	switch string(selector) {
	case "\x01\x00\x00\x00": // getModule
		return p.getModule(input[4:])
	case "\x02\x00\x00\x00": // isActive
		return p.isActive(input[4:])
	case "\x03\x00\x00\x00": // getAllModules
		return p.getAllModules()
	default:
		return nil, fmt.Errorf("unknown function selector")
	}
}

func (p *ModuleManagerPrecompile) getModule(input []byte) ([]byte, error) {
	// Decode module name from input
	name := string(input)
	mod, ok := p.registry.Get(name)
	if !ok {
		return nil, fmt.Errorf("module not found: %s", name)
	}
	return json.Marshal(mod)
}

func (p *ModuleManagerPrecompile) isActive(input []byte) ([]byte, error) {
	name := string(input)
	active := p.registry.IsActive(name)
	if active {
		return []byte{1}, nil
	}
	return []byte{0}, nil
}

func (p *ModuleManagerPrecompile) getAllModules() ([]byte, error) {
	mods := p.registry.GetAll()
	return json.Marshal(mods)
}
