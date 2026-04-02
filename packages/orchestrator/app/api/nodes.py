"""Node management API endpoints."""

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db
from app.models.chain import Chain
from app.services.node_deployer import get_chain_status

router = APIRouter(prefix="/nodes", tags=["nodes"])


class NodeStatusResponse(BaseModel):
    chain_id: int
    status: str
    block_number: int | None = None
    peer_count: int | None = None
    rpc_url: str | None = None
    ws_url: str | None = None


@router.get("/{chain_id}/status", response_model=NodeStatusResponse)
async def node_status(chain_id: int, db: AsyncSession = Depends(get_db)):
    """Get the live status of a chain's node."""
    result = await db.execute(select(Chain).where(Chain.chain_id == chain_id))
    chain = result.scalar_one_or_none()
    if not chain:
        raise HTTPException(status_code=404, detail="Chain not found")

    if chain.rpc_port:
        status = await get_chain_status(chain.rpc_port)
        return NodeStatusResponse(
            chain_id=chain.chain_id,
            status=status.get("status", "unknown"),
            block_number=status.get("block_number"),
            peer_count=status.get("peer_count"),
            rpc_url=chain.rpc_url,
            ws_url=chain.ws_url,
        )

    return NodeStatusResponse(
        chain_id=chain.chain_id,
        status=chain.status.value,
        rpc_url=chain.rpc_url,
        ws_url=chain.ws_url,
    )
