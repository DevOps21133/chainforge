"""Chain management API endpoints."""

import json
from typing import Any

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sse_starlette.sse import EventSourceResponse

from app.api.deps import get_db
from app.models.chain import Chain, ChainStatus, DeployLog
from app.services.chain_monitor import monitor
from app.services.node_deployer import deploy_chain, stop_chain

router = APIRouter(prefix="/chains", tags=["chains"])


# ─── Request/Response Models ─────────────────────────────────────────


class ModuleConfig(BaseModel):
    bridge: bool = False
    explorer: bool = True
    faucet: bool = True


class BrandingConfig(BaseModel):
    primary_color: str = "#00ff88"
    logo_url: str = ""


class CreateChainRequest(BaseModel):
    chain_name: str = Field(..., min_length=1, max_length=100)
    consensus: str = Field(default="poa", pattern="^(poa|pos)$")
    block_time: int = Field(default=2, ge=1, le=60)
    gas_limit: int = Field(default=30000000, ge=1000000)
    gas_token_name: str = Field(default="Ether", max_length=50)
    gas_token_symbol: str = Field(default="ETH", max_length=10)
    initial_supply: str = Field(default="1000000000000000000000000")
    permissions: str = Field(default="open", pattern="^(open|allowlist|kyc)$")
    governance: str = Field(default="single_admin", pattern="^(single_admin|multisig|token_vote)$")
    admin_address: str = Field(..., min_length=42, max_length=42)
    validators: list[str] = Field(default_factory=list)
    modules: ModuleConfig = Field(default_factory=ModuleConfig)
    branding: BrandingConfig = Field(default_factory=BrandingConfig)


class ChainResponse(BaseModel):
    id: int
    chain_id: int
    name: str
    status: str
    rpc_url: str | None = None
    ws_url: str | None = None
    explorer_url: str | None = None
    admin_address: str
    config: dict[str, Any]
    created_at: str

    model_config = {"from_attributes": True}


class ChainStatusResponse(BaseModel):
    chain_id: int
    status: str
    block_number: int | None = None
    peer_count: int | None = None


# ─── Endpoints ────────────────────────────────────────────────────────


@router.post("", response_model=ChainResponse)
async def create_chain(req: CreateChainRequest, db: AsyncSession = Depends(get_db)):
    """Create a new chain configuration."""
    # Generate a unique chain ID
    import random
    chain_id = random.randint(10000, 99999)

    # Ensure chain ID is unique
    existing = await db.execute(select(Chain).where(Chain.chain_id == chain_id))
    while existing.scalar_one_or_none():
        chain_id = random.randint(10000, 99999)
        existing = await db.execute(select(Chain).where(Chain.chain_id == chain_id))

    # If no validators specified, use admin as validator
    validators = req.validators or [req.admin_address]

    config = {
        "chain_id": chain_id,
        "chain_name": req.chain_name,
        "consensus": req.consensus,
        "block_time": req.block_time,
        "gas_limit": req.gas_limit,
        "gas_token": "native",
        "gas_token_name": req.gas_token_name,
        "gas_token_symbol": req.gas_token_symbol,
        "initial_supply": req.initial_supply,
        "permissions": req.permissions,
        "governance": req.governance,
        "admin_address": req.admin_address,
        "validators": validators,
        "modules": req.modules.model_dump(),
        "branding": req.branding.model_dump(),
    }

    chain = Chain(
        chain_id=chain_id,
        name=req.chain_name,
        status=ChainStatus.PENDING,
        config=config,
        admin_address=req.admin_address,
    )
    db.add(chain)
    await db.commit()
    await db.refresh(chain)

    return ChainResponse(
        id=chain.id,
        chain_id=chain.chain_id,
        name=chain.name,
        status=chain.status.value,
        admin_address=chain.admin_address,
        config=chain.config,
        created_at=chain.created_at.isoformat(),
    )


@router.get("", response_model=list[ChainResponse])
async def list_chains(db: AsyncSession = Depends(get_db)):
    """List all chains."""
    result = await db.execute(select(Chain).order_by(Chain.created_at.desc()))
    chains = result.scalars().all()
    return [
        ChainResponse(
            id=c.id,
            chain_id=c.chain_id,
            name=c.name,
            status=c.status.value,
            rpc_url=c.rpc_url,
            ws_url=c.ws_url,
            explorer_url=c.explorer_url,
            admin_address=c.admin_address,
            config=c.config,
            created_at=c.created_at.isoformat(),
        )
        for c in chains
    ]


@router.get("/{chain_id}", response_model=ChainResponse)
async def get_chain(chain_id: int, db: AsyncSession = Depends(get_db)):
    """Get a chain by chain ID."""
    result = await db.execute(select(Chain).where(Chain.chain_id == chain_id))
    chain = result.scalar_one_or_none()
    if not chain:
        raise HTTPException(status_code=404, detail="Chain not found")

    return ChainResponse(
        id=chain.id,
        chain_id=chain.chain_id,
        name=chain.name,
        status=chain.status.value,
        rpc_url=chain.rpc_url,
        ws_url=chain.ws_url,
        explorer_url=chain.explorer_url,
        admin_address=chain.admin_address,
        config=chain.config,
        created_at=chain.created_at.isoformat(),
    )


@router.post("/{chain_id}/deploy")
async def deploy(chain_id: int, db: AsyncSession = Depends(get_db)):
    """Deploy a chain — returns SSE stream of progress."""
    result = await db.execute(select(Chain).where(Chain.chain_id == chain_id))
    chain = result.scalar_one_or_none()
    if not chain:
        raise HTTPException(status_code=404, detail="Chain not found")
    if chain.status == ChainStatus.RUNNING:
        raise HTTPException(status_code=400, detail="Chain is already running")

    chain.status = ChainStatus.DEPLOYING
    await db.commit()

    async def event_generator():
        try:
            async for step in deploy_chain(chain.config, chain.id):
                # Log to database
                log = DeployLog(
                    chain_id=chain.chain_id,
                    step=step.step,
                    status=step.status,
                    message=step.message,
                )
                db.add(log)
                await db.commit()

                yield {
                    "event": "deploy_step",
                    "data": json.dumps({
                        "step": step.step,
                        "status": step.status,
                        "message": step.message,
                    }),
                }

                # Update chain record on completion
                if step.step == "complete" and step.status == "completed":
                    deploy_result = json.loads(step.message)
                    chain.status = ChainStatus.RUNNING
                    chain.rpc_url = deploy_result["rpc_url"]
                    chain.ws_url = deploy_result["ws_url"]
                    chain.explorer_url = deploy_result.get("explorer_url")
                    chain.rpc_port = deploy_result["rpc_port"]
                    chain.ws_port = deploy_result["ws_port"]
                    chain.p2p_port = deploy_result["p2p_port"]
                    chain.explorer_port = deploy_result.get("explorer_port")
                    await db.commit()

                    # Register with monitor
                    monitor.register_chain(
                        chain.chain_id, chain.rpc_port, chain.config
                    )

                elif step.status == "failed":
                    chain.status = ChainStatus.ERROR
                    chain.error_message = step.message
                    await db.commit()

        except Exception as e:
            chain.status = ChainStatus.ERROR
            chain.error_message = str(e)
            await db.commit()
            yield {
                "event": "error",
                "data": json.dumps({"error": str(e)}),
            }

    return EventSourceResponse(event_generator())


@router.post("/{chain_id}/stop")
async def stop(chain_id: int, db: AsyncSession = Depends(get_db)):
    """Stop a running chain."""
    result = await db.execute(select(Chain).where(Chain.chain_id == chain_id))
    chain = result.scalar_one_or_none()
    if not chain:
        raise HTTPException(status_code=404, detail="Chain not found")

    from app.config import settings

    await stop_chain(chain.chain_id, settings.data_dir)
    chain.status = ChainStatus.STOPPED
    await db.commit()
    monitor.unregister_chain(chain.chain_id)

    return {"status": "stopped", "chain_id": chain_id}


@router.get("/{chain_id}/status", response_model=ChainStatusResponse)
async def chain_status(chain_id: int, db: AsyncSession = Depends(get_db)):
    """Get the live status of a running chain."""
    result = await db.execute(select(Chain).where(Chain.chain_id == chain_id))
    chain = result.scalar_one_or_none()
    if not chain:
        raise HTTPException(status_code=404, detail="Chain not found")

    status = monitor.get_status(chain.chain_id)
    if status:
        return ChainStatusResponse(
            chain_id=chain.chain_id,
            status=status["status"],
            block_number=status.get("last_block"),
            peer_count=status.get("peer_count"),
        )

    return ChainStatusResponse(
        chain_id=chain.chain_id,
        status=chain.status.value,
    )
