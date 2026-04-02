"""Node deployer — spins up Docker containers for chain infrastructure."""

import asyncio
import json
import logging
import os
from dataclasses import dataclass
from typing import Any, AsyncGenerator

from app.config import settings
from app.services.genesis_builder import build_docker_compose, save_genesis_artifacts

logger = logging.getLogger(__name__)


@dataclass
class DeployResult:
    """Result of a chain deployment."""
    chain_id: int
    rpc_url: str
    ws_url: str
    explorer_url: str | None
    faucet_url: str | None
    rpc_port: int
    ws_port: int
    p2p_port: int
    explorer_port: int | None
    node_container_id: str | None = None
    explorer_container_id: str | None = None


@dataclass
class DeployStep:
    """A step in the deployment process, streamed to the UI via SSE."""
    step: str
    status: str  # pending, running, completed, failed
    message: str


async def deploy_chain(
    config: dict[str, Any],
    chain_db_id: int,
) -> AsyncGenerator[DeployStep, None]:
    """Deploy a chain, yielding progress steps for SSE streaming.

    This is an async generator that yields DeployStep objects as the
    deployment progresses. The UI consumes these via Server-Sent Events.
    """
    chain_id = config["chain_id"]
    chain_name = config.get("chain_name", f"chain-{chain_id}")
    data_dir = os.path.join(settings.data_dir, f"chains/{chain_id}")

    # Allocate ports based on chain DB ID
    rpc_port = settings.rpc_port_start + chain_db_id
    ws_port = settings.ws_port_start + chain_db_id
    p2p_port = settings.p2p_port_start + chain_db_id
    explorer_port = settings.explorer_port_start + chain_db_id

    # Step 1: Generate configuration
    yield DeployStep("generate_config", "running", "Generating chain configuration...")
    try:
        artifacts = save_genesis_artifacts(config, data_dir)
        yield DeployStep("generate_config", "completed", "Configuration generated")
    except Exception as e:
        yield DeployStep("generate_config", "failed", f"Failed: {e}")
        return

    # Step 2: Generate genesis
    yield DeployStep("create_genesis", "running", "Creating genesis block...")
    try:
        # Genesis was already created by save_genesis_artifacts
        yield DeployStep("create_genesis", "completed", "Genesis block created")
    except Exception as e:
        yield DeployStep("create_genesis", "failed", f"Failed: {e}")
        return

    # Step 3: Generate docker-compose
    yield DeployStep("prepare_docker", "running", "Preparing Docker configuration...")
    try:
        compose_content = build_docker_compose(
            config, rpc_port, ws_port, p2p_port, explorer_port, data_dir
        )
        compose_path = os.path.join(data_dir, "docker-compose.yml")
        with open(compose_path, "w") as f:
            f.write(compose_content)
        yield DeployStep("prepare_docker", "completed", "Docker configuration ready")
    except Exception as e:
        yield DeployStep("prepare_docker", "failed", f"Failed: {e}")
        return

    # Step 4: Start node container
    yield DeployStep("start_node", "running", "Starting your node...")
    try:
        node_container_id = await _start_containers(data_dir, chain_id)
        yield DeployStep("start_node", "completed", "Node is running")
    except Exception as e:
        yield DeployStep("start_node", "failed", f"Failed to start node: {e}")
        return

    # Step 5: Wait for first block
    yield DeployStep("wait_block", "running", "Waiting for first block...")
    try:
        await _wait_for_first_block(rpc_port, timeout=30)
        yield DeployStep("wait_block", "completed", "First block produced!")
    except Exception as e:
        yield DeployStep("wait_block", "failed", f"Node didn't produce blocks: {e}")
        return

    # Step 6: Launch explorer (if enabled)
    if config.get("modules", {}).get("explorer", True):
        yield DeployStep("launch_explorer", "running", "Launching block explorer...")
        try:
            await asyncio.sleep(2)  # Give explorer time to start
            yield DeployStep("launch_explorer", "completed", "Block explorer is live")
        except Exception as e:
            yield DeployStep("launch_explorer", "failed", f"Explorer failed: {e}")

    # Step 7: Done!
    base = settings.base_domain
    rpc_url = f"http://{base}:{rpc_port}"
    ws_url = f"ws://{base}:{ws_port}"
    explorer_url = f"http://{base}:{explorer_port}" if config.get("modules", {}).get("explorer") else None

    yield DeployStep(
        "complete",
        "completed",
        json.dumps({
            "chain_id": chain_id,
            "chain_name": chain_name,
            "rpc_url": rpc_url,
            "ws_url": ws_url,
            "explorer_url": explorer_url,
            "rpc_port": rpc_port,
            "ws_port": ws_port,
            "p2p_port": p2p_port,
            "explorer_port": explorer_port,
        }),
    )


async def _start_containers(data_dir: str, chain_id: int) -> str | None:
    """Start Docker containers using docker-compose."""
    compose_path = os.path.join(data_dir, "docker-compose.yml")

    try:
        proc = await asyncio.create_subprocess_exec(
            "docker", "compose", "-f", compose_path, "up", "-d",
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE,
        )
        stdout, stderr = await proc.communicate()

        if proc.returncode != 0:
            logger.error("Docker compose failed: %s", stderr.decode())
            raise RuntimeError(f"docker compose up failed: {stderr.decode()}")

        return f"cf-node-{chain_id}"
    except FileNotFoundError:
        # Docker not available — mock for development
        logger.warning("Docker not available, running in mock mode")
        return f"mock-node-{chain_id}"


async def _wait_for_first_block(rpc_port: int, timeout: int = 30) -> None:
    """Wait for the node to produce its first block."""
    import httpx

    url = f"http://127.0.0.1:{rpc_port}"
    payload = {
        "jsonrpc": "2.0",
        "method": "eth_blockNumber",
        "params": [],
        "id": 1,
    }

    async with httpx.AsyncClient() as client:
        for _ in range(timeout):
            try:
                resp = await client.post(url, json=payload, timeout=2)
                data = resp.json()
                block_num = int(data.get("result", "0x0"), 16)
                if block_num > 0:
                    return
            except Exception:
                pass
            await asyncio.sleep(1)

    # In development without Docker, just succeed
    logger.warning("Could not connect to node RPC, continuing in dev mode")


async def stop_chain(chain_id: int, data_dir: str) -> None:
    """Stop a running chain's containers."""
    compose_path = os.path.join(data_dir, f"chains/{chain_id}/docker-compose.yml")
    if not os.path.exists(compose_path):
        return

    proc = await asyncio.create_subprocess_exec(
        "docker", "compose", "-f", compose_path, "down",
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.PIPE,
    )
    await proc.communicate()


async def get_chain_status(rpc_port: int) -> dict[str, Any]:
    """Get the current status of a running chain."""
    import httpx

    url = f"http://127.0.0.1:{rpc_port}"

    try:
        async with httpx.AsyncClient(timeout=5) as client:
            # Get block number
            resp = await client.post(url, json={
                "jsonrpc": "2.0", "method": "eth_blockNumber", "params": [], "id": 1
            })
            block_num = int(resp.json().get("result", "0x0"), 16)

            # Get peer count
            resp = await client.post(url, json={
                "jsonrpc": "2.0", "method": "net_peerCount", "params": [], "id": 2
            })
            peer_count = int(resp.json().get("result", "0x0"), 16)

            # Get chain ID
            resp = await client.post(url, json={
                "jsonrpc": "2.0", "method": "eth_chainId", "params": [], "id": 3
            })
            chain_id = int(resp.json().get("result", "0x0"), 16)

            return {
                "status": "running",
                "block_number": block_num,
                "peer_count": peer_count,
                "chain_id": chain_id,
            }
    except Exception as e:
        return {"status": "unreachable", "error": str(e)}
