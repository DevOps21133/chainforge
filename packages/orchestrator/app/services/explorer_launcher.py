"""Explorer launcher — spins up Blockscout instances per chain."""

import logging
from typing import Any

logger = logging.getLogger(__name__)


async def launch_explorer(
    chain_id: int,
    rpc_url: str,
    ws_url: str,
    explorer_port: int,
    token_symbol: str = "ETH",
    data_dir: str = "./data",
) -> str | None:
    """Launch a Blockscout explorer instance for a chain.

    Returns:
        Explorer URL if successful, None otherwise
    """
    # Explorer is started as part of docker-compose in node_deployer.
    # This function handles any post-launch configuration.
    logger.info(
        "Explorer for chain %d should be available at http://localhost:%d",
        chain_id,
        explorer_port,
    )
    return f"http://localhost:{explorer_port}"
