"""Chain and Node database models."""

import enum
from datetime import datetime

from sqlalchemy import Column, DateTime, Enum, Integer, JSON, String, Text
from sqlalchemy.orm import DeclarativeBase


class Base(DeclarativeBase):
    pass


class ChainStatus(str, enum.Enum):
    PENDING = "pending"
    DEPLOYING = "deploying"
    RUNNING = "running"
    STOPPED = "stopped"
    ERROR = "error"


class Chain(Base):
    __tablename__ = "chains"

    id = Column(Integer, primary_key=True, autoincrement=True)
    chain_id = Column(Integer, unique=True, nullable=False, index=True)
    name = Column(String(255), nullable=False)
    status = Column(Enum(ChainStatus), default=ChainStatus.PENDING)
    config = Column(JSON, nullable=False)  # Full chain config JSON
    genesis_hash = Column(String(66))
    admin_address = Column(String(42), nullable=False)

    # Endpoints
    rpc_url = Column(String(512))
    ws_url = Column(String(512))
    explorer_url = Column(String(512))
    faucet_url = Column(String(512))

    # Port assignments
    rpc_port = Column(Integer)
    ws_port = Column(Integer)
    p2p_port = Column(Integer)
    explorer_port = Column(Integer)

    # Docker container IDs
    node_container_id = Column(String(64))
    explorer_container_id = Column(String(64))

    # Metadata
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    error_message = Column(Text)


class DeployLog(Base):
    __tablename__ = "deploy_logs"

    id = Column(Integer, primary_key=True, autoincrement=True)
    chain_id = Column(Integer, nullable=False, index=True)
    step = Column(String(100), nullable=False)
    status = Column(String(20), nullable=False)  # pending, running, completed, failed
    message = Column(Text)
    timestamp = Column(DateTime, default=datetime.utcnow)
