"""Chain monitor — health checks, block height, peer count tracking."""

import asyncio
import logging
from typing import Any

import httpx

logger = logging.getLogger(__name__)


class ChainMonitor:
    """Monitors running chains and tracks health metrics."""

    def __init__(self):
        self._chains: dict[int, dict[str, Any]] = {}
        self._running = False

    def register_chain(self, chain_id: int, rpc_port: int, config: dict[str, Any]):
        """Register a chain for monitoring."""
        self._chains[chain_id] = {
            "rpc_port": rpc_port,
            "config": config,
            "last_block": 0,
            "peer_count": 0,
            "status": "unknown",
            "last_check": None,
        }

    def unregister_chain(self, chain_id: int):
        """Remove a chain from monitoring."""
        self._chains.pop(chain_id, None)

    async def start(self, interval: int = 10):
        """Start the monitoring loop."""
        self._running = True
        logger.info("Chain monitor started (interval: %ds)", interval)

        while self._running:
            for chain_id in list(self._chains.keys()):
                await self._check_chain(chain_id)
            await asyncio.sleep(interval)

    async def stop(self):
        """Stop the monitoring loop."""
        self._running = False

    async def _check_chain(self, chain_id: int):
        """Check a single chain's health."""
        chain = self._chains.get(chain_id)
        if not chain:
            return

        rpc_port = chain["rpc_port"]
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

                chain["last_block"] = block_num
                chain["peer_count"] = peer_count
                chain["status"] = "healthy"
                chain["last_check"] = asyncio.get_event_loop().time()

        except Exception as e:
            chain["status"] = "unhealthy"
            logger.warning("Chain %d health check failed: %s", chain_id, e)

    def get_status(self, chain_id: int) -> dict[str, Any] | None:
        """Get the latest status for a chain."""
        return self._chains.get(chain_id)

    def get_all_statuses(self) -> dict[int, dict[str, Any]]:
        """Get statuses for all monitored chains."""
        return dict(self._chains)


# Singleton monitor instance
monitor = ChainMonitor()
