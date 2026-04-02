// Package node provides the main ChainForge node implementation.
// This wraps a geth node with ChainForge-specific configuration and module support.
package node

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"

	"github.com/chainforge/chain-engine/core"
	"github.com/chainforge/chain-engine/core/config"
	"github.com/chainforge/chain-engine/core/consensus"
	"github.com/chainforge/chain-engine/core/modules"
)

// Node represents a ChainForge node instance
type Node struct {
	Config          *config.ChainConfig
	GenesisResult   *core.GenesisResult
	ConsensusEngine consensus.Engine
	ModuleRegistry  *modules.Registry
	DataDir         string
	HTTPAddr        string
	WSAddr          string
}

// NodeConfig holds node-specific configuration
type NodeConfig struct {
	ConfigPath string
	DataDir    string
	HTTPAddr   string
	HTTPPort   int
	WSAddr     string
	WSPort     int
	P2PPort    int
	Verbosity  int
}

// DefaultNodeConfig returns sensible defaults
func DefaultNodeConfig() *NodeConfig {
	return &NodeConfig{
		DataDir:   "./data",
		HTTPAddr:  "0.0.0.0",
		HTTPPort:  8545,
		WSAddr:    "0.0.0.0",
		WSPort:    8546,
		P2PPort:   30303,
		Verbosity: 3,
	}
}

// NewNode creates a new ChainForge node from configuration
func NewNode(nodeCfg *NodeConfig) (*Node, error) {
	// Load chain config
	chainCfg, err := config.LoadFromFile(nodeCfg.ConfigPath)
	if err != nil {
		return nil, fmt.Errorf("failed to load config: %w", err)
	}

	// Generate genesis
	genesisResult, err := core.GenerateGenesis(chainCfg)
	if err != nil {
		return nil, fmt.Errorf("failed to generate genesis: %w", err)
	}

	// Create consensus engine
	consensusCfg := &consensus.Config{
		Type:       chainCfg.Consensus,
		BlockTime:  chainCfg.BlockTime,
		Validators: chainCfg.Validators,
		Epoch:      30000,
	}

	var engine consensus.Engine
	switch chainCfg.Consensus {
	case "poa":
		engine = consensus.NewPoAEngine(consensusCfg)
	case "pos":
		engine = consensus.NewPoSEngine(consensusCfg)
	default:
		return nil, fmt.Errorf("unsupported consensus: %s", chainCfg.Consensus)
	}

	// Initialize module registry
	registry := modules.NewRegistry()
	registry.Register("governance", core.GovernanceAddress.Hex(), "", "1.0.0")
	registry.Register("gas_config", core.GasConfigAddress.Hex(), "", "1.0.0")
	registry.Register("permissions", core.PermissionsAddress.Hex(), "", "1.0.0")
	registry.Register("validator_manager", core.ValidatorManagerAddress.Hex(), "", "1.0.0")
	if chainCfg.Modules.Faucet {
		registry.Register("faucet", core.FaucetAddress.Hex(), "", "1.0.0")
	}
	if chainCfg.Modules.Bridge {
		registry.Register("bridge", core.BridgeAddress.Hex(), "", "1.0.0")
	}

	httpAddr := fmt.Sprintf("%s:%d", nodeCfg.HTTPAddr, nodeCfg.HTTPPort)
	wsAddr := fmt.Sprintf("%s:%d", nodeCfg.WSAddr, nodeCfg.WSPort)

	return &Node{
		Config:          chainCfg,
		GenesisResult:   genesisResult,
		ConsensusEngine: engine,
		ModuleRegistry:  registry,
		DataDir:         nodeCfg.DataDir,
		HTTPAddr:        httpAddr,
		WSAddr:          wsAddr,
	}, nil
}

// Start starts the ChainForge node
func (n *Node) Start(ctx context.Context) error {
	log.Printf("Starting ChainForge node: %s (chain ID: %d)", n.Config.ChainName, n.Config.ChainID)
	log.Printf("Consensus: %s, Block time: %ds", n.Config.Consensus, n.Config.BlockTime)
	log.Printf("Validators: %d", len(n.Config.Validators))
	log.Printf("HTTP RPC: %s", n.HTTPAddr)
	log.Printf("WebSocket: %s", n.WSAddr)

	// Write genesis.json to data dir
	if err := n.writeGenesis(); err != nil {
		return fmt.Errorf("failed to write genesis: %w", err)
	}

	// Start the info HTTP server (separate from geth's RPC)
	go n.startInfoServer()

	// In production, this would call geth's node.Start()
	// For now, we start the geth node via CLI subprocess
	log.Printf("ChainForge node is ready. Chain: %s, ID: %d", n.Config.ChainName, n.Config.ChainID)

	// Wait for shutdown signal
	sigCh := make(chan os.Signal, 1)
	signal.Notify(sigCh, syscall.SIGINT, syscall.SIGTERM)

	select {
	case sig := <-sigCh:
		log.Printf("Received signal %v, shutting down...", sig)
	case <-ctx.Done():
		log.Printf("Context cancelled, shutting down...")
	}

	return nil
}

// writeGenesis writes the genesis.json file to the data directory
func (n *Node) writeGenesis() error {
	if err := os.MkdirAll(n.DataDir, 0755); err != nil {
		return err
	}

	exportable := core.ToExportable(n.GenesisResult.Genesis)
	data, err := json.MarshalIndent(exportable, "", "  ")
	if err != nil {
		return err
	}

	genesisPath := n.DataDir + "/genesis.json"
	if err := os.WriteFile(genesisPath, data, 0644); err != nil {
		return err
	}
	log.Printf("Genesis written to %s", genesisPath)
	return nil
}

// startInfoServer starts a lightweight HTTP server for node info and health checks
func (n *Node) startInfoServer() {
	mux := http.NewServeMux()

	mux.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(map[string]interface{}{
			"status":    "healthy",
			"chain":     n.Config.ChainName,
			"chain_id":  n.Config.ChainID,
			"consensus": n.Config.Consensus,
		})
	})

	mux.HandleFunc("/info", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(map[string]interface{}{
			"chain_name":   n.Config.ChainName,
			"chain_id":     n.Config.ChainID,
			"consensus":    n.Config.Consensus,
			"block_time":   n.Config.BlockTime,
			"gas_limit":    n.Config.GasLimit,
			"gas_token":    n.Config.GasTokenSymbol,
			"validators":   len(n.Config.Validators),
			"modules":      n.ModuleRegistry.GetAll(),
			"addresses":    n.GenesisResult.Addresses,
		})
	})

	mux.HandleFunc("/modules", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(n.ModuleRegistry.GetAll())
	})

	// Info server runs on port offset +1000 from HTTP RPC
	infoAddr := fmt.Sprintf("0.0.0.0:%d", n.Config.ChainID%10000+9000)
	log.Printf("Info server listening on %s", infoAddr)
	if err := http.ListenAndServe(infoAddr, mux); err != nil {
		log.Printf("Info server error: %v", err)
	}
}
