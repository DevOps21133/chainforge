#!/bin/bash
# Initialize a geth data directory with the ChainForge genesis
# Usage: ./init_chain.sh <config_path> <data_dir>

set -euo pipefail

CONFIG_PATH="${1:-./config/chain.json}"
DATA_DIR="${2:-./data}"
GENESIS_PATH="$DATA_DIR/genesis.json"

echo "=== ChainForge Chain Initialization ==="
echo "Config: $CONFIG_PATH"
echo "Data dir: $DATA_DIR"

# Create data directory
mkdir -p "$DATA_DIR"

# Generate genesis using the chain engine
if command -v chainforge &> /dev/null; then
    echo "Generating genesis from config..."
    chainforge genesis --config "$CONFIG_PATH" --output "$GENESIS_PATH"
elif [ -f "$GENESIS_PATH" ]; then
    echo "Using existing genesis.json"
else
    echo "ERROR: Neither chainforge binary nor genesis.json found"
    echo "Build the chain engine first: cd packages/chain-engine && go build -o bin/chainforge ./cmd/chainforge"
    exit 1
fi

# Initialize geth data directory
if command -v geth &> /dev/null; then
    echo "Initializing geth data directory..."
    geth init --datadir "$DATA_DIR/geth" "$GENESIS_PATH"
    echo "Geth data directory initialized"
else
    echo "WARNING: geth not found. Install go-ethereum for full node support."
    echo "Genesis is ready at $GENESIS_PATH"
fi

# Copy static-nodes.json if it exists
if [ -f "$DATA_DIR/static-nodes.json" ]; then
    cp "$DATA_DIR/static-nodes.json" "$DATA_DIR/geth/static-nodes.json" 2>/dev/null || true
fi

echo ""
echo "=== Initialization Complete ==="
echo "Genesis: $GENESIS_PATH"
echo ""
echo "To start the node:"
echo "  chainforge run --config $CONFIG_PATH --datadir $DATA_DIR"
echo ""
echo "Or with geth directly:"
echo "  geth --datadir $DATA_DIR/geth --networkid \$(jq -r .config.chainId $GENESIS_PATH) \\"
echo "    --http --http.addr 0.0.0.0 --http.port 8545 --http.corsdomain '*' \\"
echo "    --ws --ws.addr 0.0.0.0 --ws.port 8546 --ws.origins '*' \\"
echo "    --mine --miner.etherbase <VALIDATOR_ADDRESS>"
