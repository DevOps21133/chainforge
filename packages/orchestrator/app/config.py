"""Application configuration."""

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""

    database_url: str = "sqlite+aiosqlite:///./data/chainforge.db"
    docker_host: str = "unix:///var/run/docker.sock"
    chain_engine_image: str = "chainforge/chain-engine:latest"
    explorer_image: str = "blockscout/blockscout:latest"
    data_dir: str = "./data"
    host: str = "0.0.0.0"
    port: int = 8000
    base_domain: str = "localhost"
    cors_origins: list[str] = ["http://localhost:3000", "http://localhost:5173"]

    # Port ranges for dynamic chain allocation
    rpc_port_start: int = 10000
    ws_port_start: int = 11000
    p2p_port_start: int = 12000
    explorer_port_start: int = 13000

    model_config = {"env_prefix": "CF_"}


settings = Settings()
