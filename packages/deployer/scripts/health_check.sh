#!/bin/bash
# Health check for a ChainForge node
# Usage: ./health_check.sh <rpc_url>
# Exit code 0 = healthy, 1 = unhealthy

set -euo pipefail

RPC_URL="${1:-http://localhost:8545}"

# Check if node is responding
RESPONSE=$(curl -s -X POST "$RPC_URL" \
    -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
    --max-time 5 2>/dev/null || echo "FAIL")

if [ "$RESPONSE" = "FAIL" ]; then
    echo "UNHEALTHY: Node not responding at $RPC_URL"
    exit 1
fi

# Parse block number
BLOCK_HEX=$(echo "$RESPONSE" | jq -r '.result // "0x0"' 2>/dev/null || echo "0x0")
BLOCK_NUM=$((16#${BLOCK_HEX#0x}))

# Check peer count
PEER_RESPONSE=$(curl -s -X POST "$RPC_URL" \
    -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"net_peerCount","params":[],"id":2}' \
    --max-time 5 2>/dev/null || echo '{"result":"0x0"}')

PEER_HEX=$(echo "$PEER_RESPONSE" | jq -r '.result // "0x0"' 2>/dev/null || echo "0x0")
PEER_COUNT=$((16#${PEER_HEX#0x}))

# Get chain ID
CHAIN_RESPONSE=$(curl -s -X POST "$RPC_URL" \
    -H "Content-Type: application/json" \
    -d '{"jsonrpc":"2.0","method":"eth_chainId","params":[],"id":3}' \
    --max-time 5 2>/dev/null || echo '{"result":"0x0"}')

CHAIN_HEX=$(echo "$CHAIN_RESPONSE" | jq -r '.result // "0x0"' 2>/dev/null || echo "0x0")
CHAIN_ID=$((16#${CHAIN_HEX#0x}))

echo "HEALTHY"
echo "  Chain ID: $CHAIN_ID"
echo "  Block: $BLOCK_NUM"
echo "  Peers: $PEER_COUNT"
exit 0
