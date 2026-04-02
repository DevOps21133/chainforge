#!/bin/bash
# Generate validator node keys for a ChainForge chain
# Usage: ./generate_keys.sh <output_dir> <num_validators>

set -euo pipefail

OUTPUT_DIR="${1:-.}"
NUM_VALIDATORS="${2:-1}"

echo "Generating $NUM_VALIDATORS validator key(s) in $OUTPUT_DIR"

mkdir -p "$OUTPUT_DIR/keys"

for i in $(seq 1 "$NUM_VALIDATORS"); do
    KEY_DIR="$OUTPUT_DIR/keys/validator-$i"
    mkdir -p "$KEY_DIR"

    # Generate a new account using geth
    if command -v geth &> /dev/null; then
        PASSWORD=$(openssl rand -hex 16)
        echo "$PASSWORD" > "$KEY_DIR/password.txt"

        geth account new --datadir "$KEY_DIR" --password "$KEY_DIR/password.txt" 2>/dev/null

        # Extract the address from the keystore filename
        KEYFILE=$(ls "$KEY_DIR/keystore/" | head -1)
        ADDRESS=$(echo "$KEYFILE" | grep -oP '[0-9a-f]{40}')
        echo "0x$ADDRESS" > "$KEY_DIR/address.txt"
        echo "Validator $i: 0x$ADDRESS"
    else
        # Fallback: generate using openssl (less secure, for dev only)
        PRIVATE_KEY=$(openssl rand -hex 32)
        echo "$PRIVATE_KEY" > "$KEY_DIR/private_key.txt"
        echo "Validator $i: key generated (install geth for proper keystore)"
    fi
done

echo ""
echo "Keys generated in $OUTPUT_DIR/keys/"
echo "IMPORTANT: Back up these keys securely!"
