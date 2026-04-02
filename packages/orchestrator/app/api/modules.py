"""Module management API endpoints."""

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_db
from app.models.chain import Chain
from app.services.genesis_builder import SYSTEM_ADDRESSES

router = APIRouter(prefix="/modules", tags=["modules"])


class ModuleInfo(BaseModel):
    name: str
    address: str
    active: bool


class ModulesResponse(BaseModel):
    chain_id: int
    modules: list[ModuleInfo]


@router.get("/{chain_id}", response_model=ModulesResponse)
async def get_modules(chain_id: int, db: AsyncSession = Depends(get_db)):
    """Get installed modules for a chain."""
    result = await db.execute(select(Chain).where(Chain.chain_id == chain_id))
    chain = result.scalar_one_or_none()
    if not chain:
        raise HTTPException(status_code=404, detail="Chain not found")

    config = chain.config
    module_config = config.get("modules", {})

    modules = [
        ModuleInfo(name="registry", address=SYSTEM_ADDRESSES["registry"], active=True),
        ModuleInfo(name="governance", address=SYSTEM_ADDRESSES["governance"], active=True),
        ModuleInfo(name="gas_config", address=SYSTEM_ADDRESSES["gas_config"], active=True),
        ModuleInfo(name="permissions", address=SYSTEM_ADDRESSES["permissions"], active=True),
        ModuleInfo(name="validator_manager", address=SYSTEM_ADDRESSES["validator_manager"], active=True),
    ]

    if module_config.get("faucet", False):
        modules.append(ModuleInfo(name="faucet", address=SYSTEM_ADDRESSES["faucet"], active=True))
    if module_config.get("bridge", False):
        modules.append(ModuleInfo(name="bridge", address=SYSTEM_ADDRESSES["bridge"], active=True))
    if module_config.get("explorer", False):
        modules.append(ModuleInfo(name="explorer", address="external", active=True))

    return ModulesResponse(chain_id=chain_id, modules=modules)
