// ChainForge Chain Engine — EVM-compatible blockchain node
//
// This is the entry point for the ChainForge chain engine. It wraps go-ethereum (geth)
// with dynamic genesis generation, module precompiles, and swappable consensus.
//
// Usage:
//
//	chainforge init --config chain.json --datadir ./data
//	chainforge run --config chain.json --datadir ./data --http.port 8545
//	chainforge genesis --config chain.json --output genesis.json
package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"os"

	"github.com/chainforge/chain-engine/core"
	"github.com/chainforge/chain-engine/core/config"
	"github.com/chainforge/chain-engine/internal/node"
	"github.com/urfave/cli/v2"
)

var (
	version = "0.1.0"
)

func main() {
	app := &cli.App{
		Name:    "chainforge",
		Usage:   "ChainForge EVM Chain Engine",
		Version: version,
		Commands: []*cli.Command{
			initCommand,
			runCommand,
			genesisCommand,
			validateCommand,
		},
	}

	if err := app.Run(os.Args); err != nil {
		log.Fatal(err)
	}
}

var commonFlags = []cli.Flag{
	&cli.StringFlag{
		Name:     "config",
		Aliases:  []string{"c"},
		Usage:    "Path to chain configuration JSON",
		Required: true,
	},
	&cli.StringFlag{
		Name:    "datadir",
		Aliases: []string{"d"},
		Usage:   "Data directory for chain data",
		Value:   "./data",
	},
}

// init command — initialize the chain data directory
var initCommand = &cli.Command{
	Name:  "init",
	Usage: "Initialize a new chain from configuration",
	Flags: commonFlags,
	Action: func(c *cli.Context) error {
		cfg, err := config.LoadFromFile(c.String("config"))
		if err != nil {
			return fmt.Errorf("failed to load config: %w", err)
		}

		result, err := core.GenerateGenesis(cfg)
		if err != nil {
			return fmt.Errorf("failed to generate genesis: %w", err)
		}

		dataDir := c.String("datadir")
		if err := os.MkdirAll(dataDir, 0755); err != nil {
			return fmt.Errorf("failed to create data dir: %w", err)
		}

		// Write genesis
		exportable := core.ToExportable(result.Genesis)
		genesisJSON, err := json.MarshalIndent(exportable, "", "  ")
		if err != nil {
			return err
		}

		genesisPath := dataDir + "/genesis.json"
		if err := os.WriteFile(genesisPath, genesisJSON, 0644); err != nil {
			return err
		}

		// Write chain config for reference
		cfgJSON, _ := cfg.ToJSON()
		os.WriteFile(dataDir+"/chain_config.json", cfgJSON, 0644)

		// Write addresses
		addrJSON, _ := json.MarshalIndent(result.Addresses, "", "  ")
		os.WriteFile(dataDir+"/addresses.json", addrJSON, 0644)

		fmt.Printf("Chain initialized: %s (ID: %d)\n", cfg.ChainName, cfg.ChainID)
		fmt.Printf("Genesis: %s\n", genesisPath)
		fmt.Printf("Consensus: %s, Block time: %ds\n", cfg.Consensus, cfg.BlockTime)
		fmt.Printf("Validators: %d\n", len(cfg.Validators))
		fmt.Printf("\nSystem contract addresses:\n")
		for name, addr := range result.Addresses {
			fmt.Printf("  %s: %s\n", name, addr)
		}

		return nil
	},
}

// run command — start the chain node
var runCommand = &cli.Command{
	Name:  "run",
	Usage: "Start the chain engine node",
	Flags: append(commonFlags,
		&cli.StringFlag{
			Name:  "http.addr",
			Usage: "HTTP-RPC server listening address",
			Value: "0.0.0.0",
		},
		&cli.IntFlag{
			Name:  "http.port",
			Usage: "HTTP-RPC server listening port",
			Value: 8545,
		},
		&cli.StringFlag{
			Name:  "ws.addr",
			Usage: "WebSocket server listening address",
			Value: "0.0.0.0",
		},
		&cli.IntFlag{
			Name:  "ws.port",
			Usage: "WebSocket server listening port",
			Value: 8546,
		},
		&cli.IntFlag{
			Name:  "p2p.port",
			Usage: "P2P network listening port",
			Value: 30303,
		},
		&cli.IntFlag{
			Name:  "verbosity",
			Usage: "Log verbosity (0-5)",
			Value: 3,
		},
	),
	Action: func(c *cli.Context) error {
		nodeCfg := &node.NodeConfig{
			ConfigPath: c.String("config"),
			DataDir:    c.String("datadir"),
			HTTPAddr:   c.String("http.addr"),
			HTTPPort:   c.Int("http.port"),
			WSAddr:     c.String("ws.addr"),
			WSPort:     c.Int("ws.port"),
			P2PPort:    c.Int("p2p.port"),
			Verbosity:  c.Int("verbosity"),
		}

		n, err := node.NewNode(nodeCfg)
		if err != nil {
			return fmt.Errorf("failed to create node: %w", err)
		}

		return n.Start(context.Background())
	},
}

// genesis command — generate genesis.json without starting a node
var genesisCommand = &cli.Command{
	Name:  "genesis",
	Usage: "Generate genesis.json from configuration",
	Flags: append(commonFlags,
		&cli.StringFlag{
			Name:    "output",
			Aliases: []string{"o"},
			Usage:   "Output file path",
			Value:   "genesis.json",
		},
	),
	Action: func(c *cli.Context) error {
		cfg, err := config.LoadFromFile(c.String("config"))
		if err != nil {
			return err
		}

		result, err := core.GenerateGenesis(cfg)
		if err != nil {
			return err
		}

		exportable := core.ToExportable(result.Genesis)
		data, err := json.MarshalIndent(exportable, "", "  ")
		if err != nil {
			return err
		}

		output := c.String("output")
		if err := os.WriteFile(output, data, 0644); err != nil {
			return err
		}

		fmt.Printf("Genesis written to %s\n", output)
		return nil
	},
}

// validate command — validate a chain config without generating anything
var validateCommand = &cli.Command{
	Name:  "validate",
	Usage: "Validate a chain configuration file",
	Flags: []cli.Flag{
		&cli.StringFlag{
			Name:     "config",
			Aliases:  []string{"c"},
			Usage:    "Path to chain configuration JSON",
			Required: true,
		},
	},
	Action: func(c *cli.Context) error {
		cfg, err := config.LoadFromFile(c.String("config"))
		if err != nil {
			return fmt.Errorf("validation failed: %w", err)
		}

		fmt.Printf("Configuration valid: %s (ID: %d)\n", cfg.ChainName, cfg.ChainID)
		return nil
	},
}
