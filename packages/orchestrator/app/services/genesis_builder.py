"""Genesis builder — translates drag-and-drop config into genesis.json and docker-compose."""

import hashlib
import json
import os
from typing import Any


# System contract addresses (must match chain-engine/core/genesis.go)
SYSTEM_ADDRESSES = {
    "registry": "0xCF00000000000000000000000000000000000001",
    "governance": "0xCF00000000000000000000000000000000000002",
    "gas_config": "0xCF00000000000000000000000000000000000003",
    "permissions": "0xCF00000000000000000000000000000000000004",
    "validator_manager": "0xCF00000000000000000000000000000000000005",
    "faucet": "0xCF00000000000000000000000000000000000006",
    "bridge": "0xCF00000000000000000000000000000000000007",
}


def build_genesis(config: dict[str, Any]) -> dict[str, Any]:
    """Build a geth-compatible genesis.json from user config.

    Args:
        config: Chain configuration from the UI builder

    Returns:
        genesis.json as a dict
    """
    chain_id = config["chain_id"]
    block_time = config.get("block_time", 2)
    gas_limit = config.get("gas_limit", 30000000)
    admin = config["admin_address"]
    validators = config.get("validators", [admin])
    initial_supply = config.get("initial_supply", "1000000000000000000000000")

    # Build chain config (all forks enabled from block 0)
    chain_config = {
        "chainId": chain_id,
        "homesteadBlock": 0,
        "eip150Block": 0,
        "eip155Block": 0,
        "eip158Block": 0,
        "byzantiumBlock": 0,
        "constantinopleBlock": 0,
        "petersburgBlock": 0,
        "istanbulBlock": 0,
        "muirGlacierBlock": 0,
        "berlinBlock": 0,
        "londonBlock": 0,
        "shanghaiTime": 0,
    }

    # Consensus config
    consensus = config.get("consensus", "poa")
    if consensus == "poa":
        chain_config["clique"] = {
            "period": block_time,
            "epoch": 30000,
        }

    # Build extra data for Clique PoA
    extra_data = _build_clique_extra_data(validators) if consensus == "poa" else "0x"

    # Build alloc
    alloc: dict[str, dict[str, str]] = {}

    # Admin gets initial supply
    alloc[admin.lower().removeprefix("0x")] = {
        "balance": hex(int(initial_supply))
    }

    # Validators get some balance
    validator_balance = hex(100 * 10**18)
    for v in validators:
        addr = v.lower().removeprefix("0x")
        if addr in alloc:
            # Add to existing balance
            existing = int(alloc[addr]["balance"], 16)
            alloc[addr]["balance"] = hex(existing + 100 * 10**18)
        else:
            alloc[addr] = {"balance": validator_balance}

    # Fund faucet
    if config.get("modules", {}).get("faucet", False):
        faucet_addr = SYSTEM_ADDRESSES["faucet"].lower().removeprefix("0x")
        alloc[faucet_addr] = {"balance": hex(10000 * 10**18)}

    genesis = {
        "config": chain_config,
        "nonce": "0x0",
        "timestamp": "0x0",
        "extraData": extra_data,
        "gasLimit": hex(gas_limit),
        "difficulty": "0x1",
        "alloc": alloc,
    }

    return genesis


def _build_clique_extra_data(validators: list[str]) -> str:
    """Build Clique extra data: 32 bytes vanity + signer addresses + 65 bytes seal."""
    vanity = b"ChainForge" + b"\x00" * 22  # 32 bytes
    signers = b""
    for v in validators:
        addr = bytes.fromhex(v.removeprefix("0x"))
        signers += addr
    seal = b"\x00" * 65
    return "0x" + (vanity + signers + seal).hex()


def build_docker_compose(
    config: dict[str, Any],
    rpc_port: int,
    ws_port: int,
    p2p_port: int,
    explorer_port: int,
    data_dir: str,
) -> str:
    """Build a docker-compose.yml for a chain's infrastructure.

    Args:
        config: Chain configuration
        rpc_port: Host port for JSON-RPC
        ws_port: Host port for WebSocket
        p2p_port: Host port for P2P
        explorer_port: Host port for block explorer
        data_dir: Host directory for chain data

    Returns:
        docker-compose.yml content as string
    """
    chain_id = config["chain_id"]
    chain_name = config.get("chain_name", f"chain-{chain_id}")
    enable_explorer = config.get("modules", {}).get("explorer", True)
    enable_faucet = config.get("modules", {}).get("faucet", True)

    services = {
        f"{chain_name}-node": {
            "image": "chainforge/chain-engine:latest",
            "container_name": f"cf-node-{chain_id}",
            "restart": "unless-stopped",
            "ports": [
                f"{rpc_port}:8545",
                f"{ws_port}:8546",
                f"{p2p_port}:30303",
                f"{p2p_port}:30303/udp",
            ],
            "volumes": [
                f"{data_dir}/config:/config:ro",
                f"{data_dir}/data:/data",
            ],
            "command": [
                "run",
                "--config", "/config/chain.json",
                "--datadir", "/data",
                "--http.port", "8545",
                "--ws.port", "8546",
            ],
            "healthcheck": {
                "test": ["CMD", "wget", "-qO-", "http://localhost:8545"],
                "interval": "10s",
                "timeout": "5s",
                "retries": 3,
            },
        }
    }

    if enable_explorer:
        services[f"{chain_name}-explorer"] = {
            "image": "blockscout/blockscout:latest",
            "container_name": f"cf-explorer-{chain_id}",
            "restart": "unless-stopped",
            "ports": [f"{explorer_port}:4000"],
            "environment": {
                "ETHEREUM_JSONRPC_VARIANT": "geth",
                "ETHEREUM_JSONRPC_HTTP_URL": f"http://cf-node-{chain_id}:8545",
                "ETHEREUM_JSONRPC_WS_URL": f"ws://cf-node-{chain_id}:8546",
                "DATABASE_URL": f"postgresql://blockscout:blockscout@cf-db-{chain_id}:5432/blockscout",
                "CHAIN_ID": str(chain_id),
                "COIN": config.get("gas_token_symbol", "ETH"),
            },
            "depends_on": [f"{chain_name}-node", f"{chain_name}-db"],
        }

        services[f"{chain_name}-db"] = {
            "image": "postgres:16-alpine",
            "container_name": f"cf-db-{chain_id}",
            "restart": "unless-stopped",
            "environment": {
                "POSTGRES_USER": "blockscout",
                "POSTGRES_PASSWORD": "blockscout",
                "POSTGRES_DB": "blockscout",
            },
            "volumes": [f"{data_dir}/postgres:/var/lib/postgresql/data"],
        }

    compose = {
        "version": "3.8",
        "services": services,
        "networks": {
            "default": {
                "name": f"cf-network-{chain_id}",
            }
        },
    }

    return json.dumps(compose, indent=2)


def build_static_nodes(validators: list[str], p2p_port: int = 30303) -> list[str]:
    """Build static-nodes.json for peer discovery."""
    # In production, this would use actual enode URLs
    # For now, return empty — single node chains discover via bootnodes
    return []


def save_genesis_artifacts(config: dict[str, Any], output_dir: str) -> dict[str, str]:
    """Generate and save all genesis artifacts to disk.

    Returns:
        Dict of artifact name -> file path
    """
    os.makedirs(output_dir, exist_ok=True)
    os.makedirs(os.path.join(output_dir, "config"), exist_ok=True)

    artifacts = {}

    # Save chain config
    config_path = os.path.join(output_dir, "config", "chain.json")
    with open(config_path, "w") as f:
        json.dump(config, f, indent=2)
    artifacts["chain_config"] = config_path

    # Save genesis
    genesis = build_genesis(config)
    genesis_path = os.path.join(output_dir, "genesis.json")
    with open(genesis_path, "w") as f:
        json.dump(genesis, f, indent=2)
    artifacts["genesis"] = genesis_path

    # Save static nodes
    static_nodes = build_static_nodes(config.get("validators", []))
    static_path = os.path.join(output_dir, "static-nodes.json")
    with open(static_path, "w") as f:
        json.dump(static_nodes, f)
    artifacts["static_nodes"] = static_path

    # Save system addresses
    addresses_path = os.path.join(output_dir, "addresses.json")
    with open(addresses_path, "w") as f:
        json.dump(SYSTEM_ADDRESSES, f, indent=2)
    artifacts["addresses"] = addresses_path

    return artifacts
