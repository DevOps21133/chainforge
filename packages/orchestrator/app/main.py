"""ChainForge Orchestrator — FastAPI backend for chain management."""

import asyncio
import logging
import os

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api import chains, modules, nodes
from app.api.deps import engine
from app.config import settings
from app.models.chain import Base
from app.services.chain_monitor import monitor

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)

app = FastAPI(
    title="ChainForge Orchestrator",
    description="API for creating, deploying, and managing custom EVM blockchains",
    version="0.1.0",
)

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Routes
app.include_router(chains.router, prefix="/api")
app.include_router(nodes.router, prefix="/api")
app.include_router(modules.router, prefix="/api")


@app.on_event("startup")
async def startup():
    """Initialize database and start background services."""
    # Ensure data directory exists
    os.makedirs(settings.data_dir, exist_ok=True)

    # Create database tables
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    logger.info("Database initialized")

    # Start chain monitor in background
    asyncio.create_task(monitor.start(interval=15))
    logger.info("Chain monitor started")

    logger.info(
        "ChainForge Orchestrator running on %s:%d",
        settings.host,
        settings.port,
    )


@app.on_event("shutdown")
async def shutdown():
    """Cleanup on shutdown."""
    await monitor.stop()
    await engine.dispose()
    logger.info("Orchestrator shut down")


@app.get("/health")
async def health():
    return {"status": "healthy", "service": "chainforge-orchestrator"}


@app.get("/api/system/addresses")
async def system_addresses():
    """Return system contract addresses."""
    from app.services.genesis_builder import SYSTEM_ADDRESSES
    return SYSTEM_ADDRESSES


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(
        "app.main:app",
        host=settings.host,
        port=settings.port,
        reload=True,
    )
