// Package modules provides Go-side tracking of the on-chain module registry.
// This mirrors the Solidity ModuleRegistry contract state for the node to query
// without making RPC calls.
package modules

import (
	"sync"
)

// ModuleStatus represents the current state of a module
type ModuleStatus struct {
	Name           string `json:"name"`
	Proxy          string `json:"proxy"`
	Implementation string `json:"implementation"`
	Version        string `json:"version"`
	Active         bool   `json:"active"`
}

// Registry tracks installed modules on the Go side
type Registry struct {
	mu      sync.RWMutex
	modules map[string]*ModuleStatus
}

// NewRegistry creates a new module registry
func NewRegistry() *Registry {
	return &Registry{
		modules: make(map[string]*ModuleStatus),
	}
}

// Register adds or updates a module in the registry
func (r *Registry) Register(name, proxy, impl, version string) {
	r.mu.Lock()
	defer r.mu.Unlock()
	r.modules[name] = &ModuleStatus{
		Name:           name,
		Proxy:          proxy,
		Implementation: impl,
		Version:        version,
		Active:         true,
	}
}

// Disable marks a module as inactive
func (r *Registry) Disable(name string) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if mod, ok := r.modules[name]; ok {
		mod.Active = false
	}
}

// Enable marks a module as active
func (r *Registry) Enable(name string) {
	r.mu.Lock()
	defer r.mu.Unlock()
	if mod, ok := r.modules[name]; ok {
		mod.Active = true
	}
}

// Get returns a module by name
func (r *Registry) Get(name string) (*ModuleStatus, bool) {
	r.mu.RLock()
	defer r.mu.RUnlock()
	mod, ok := r.modules[name]
	return mod, ok
}

// GetAll returns all registered modules
func (r *Registry) GetAll() []*ModuleStatus {
	r.mu.RLock()
	defer r.mu.RUnlock()
	result := make([]*ModuleStatus, 0, len(r.modules))
	for _, mod := range r.modules {
		result = append(result, mod)
	}
	return result
}

// IsActive checks if a module is active
func (r *Registry) IsActive(name string) bool {
	r.mu.RLock()
	defer r.mu.RUnlock()
	mod, ok := r.modules[name]
	return ok && mod.Active
}
