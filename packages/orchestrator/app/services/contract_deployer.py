"""Contract deployer — deploys and upgrades modules via web3.py."""

import logging
from typing import Any

logger = logging.getLogger(__name__)


async def deploy_module(
    rpc_url: str,
    admin_key: str,
    module_name: str,
    bytecode: str,
    abi: list[dict[str, Any]],
) -> str:
    """Deploy a new module contract.

    Returns:
        Deployed contract address
    """
    from web3 import AsyncWeb3
    from web3.middleware import ExtraDataToPOAMiddleware

    w3 = AsyncWeb3(AsyncWeb3.AsyncHTTPProvider(rpc_url))
    w3.middleware_onion.inject(ExtraDataToPOAMiddleware, layer=0)

    account = w3.eth.account.from_key(admin_key)
    nonce = await w3.eth.get_transaction_count(account.address)

    contract = w3.eth.contract(abi=abi, bytecode=bytecode)
    tx = await contract.constructor().build_transaction({
        "from": account.address,
        "nonce": nonce,
        "gas": 3000000,
        "gasPrice": await w3.eth.gas_price,
    })

    signed = account.sign_transaction(tx)
    tx_hash = await w3.eth.send_raw_transaction(signed.raw_transaction)
    receipt = await w3.eth.wait_for_transaction_receipt(tx_hash, timeout=60)

    logger.info(
        "Deployed %s at %s (tx: %s)",
        module_name,
        receipt.contractAddress,
        tx_hash.hex(),
    )
    return receipt.contractAddress


async def upgrade_module(
    rpc_url: str,
    admin_key: str,
    registry_address: str,
    module_name: str,
    new_implementation: str,
    new_version: str,
    governance_address: str | None = None,
) -> str:
    """Upgrade a module to a new implementation.

    Returns:
        Transaction hash
    """
    from web3 import AsyncWeb3
    from web3.middleware import ExtraDataToPOAMiddleware

    w3 = AsyncWeb3(AsyncWeb3.AsyncHTTPProvider(rpc_url))
    w3.middleware_onion.inject(ExtraDataToPOAMiddleware, layer=0)

    account = w3.eth.account.from_key(admin_key)
    nonce = await w3.eth.get_transaction_count(account.address)

    # If governance is set, call through governance.execute()
    if governance_address:
        # Encode the registry.upgradeModule call
        registry_abi = [
            {
                "inputs": [
                    {"name": "name", "type": "string"},
                    {"name": "newImplementation", "type": "address"},
                    {"name": "newVersion", "type": "string"},
                ],
                "name": "upgradeModule",
                "outputs": [],
                "stateMutability": "nonpayable",
                "type": "function",
            }
        ]
        registry = w3.eth.contract(address=registry_address, abi=registry_abi)
        inner_data = registry.encodeABI(
            fn_name="upgradeModule",
            args=[module_name, new_implementation, new_version],
        )

        # Call governance.execute(registry, innerData)
        gov_abi = [
            {
                "inputs": [
                    {"name": "target", "type": "address"},
                    {"name": "data", "type": "bytes"},
                ],
                "name": "execute",
                "outputs": [],
                "stateMutability": "nonpayable",
                "type": "function",
            }
        ]
        gov = w3.eth.contract(address=governance_address, abi=gov_abi)
        tx = await gov.functions.execute(registry_address, inner_data).build_transaction({
            "from": account.address,
            "nonce": nonce,
            "gas": 500000,
            "gasPrice": await w3.eth.gas_price,
        })
    else:
        # Direct call to registry
        registry_abi = [
            {
                "inputs": [
                    {"name": "name", "type": "string"},
                    {"name": "newImplementation", "type": "address"},
                    {"name": "newVersion", "type": "string"},
                ],
                "name": "upgradeModule",
                "outputs": [],
                "stateMutability": "nonpayable",
                "type": "function",
            }
        ]
        registry = w3.eth.contract(address=registry_address, abi=registry_abi)
        tx = await registry.functions.upgradeModule(
            module_name, new_implementation, new_version
        ).build_transaction({
            "from": account.address,
            "nonce": nonce,
            "gas": 500000,
            "gasPrice": await w3.eth.gas_price,
        })

    signed = account.sign_transaction(tx)
    tx_hash = await w3.eth.send_raw_transaction(signed.raw_transaction)
    await w3.eth.wait_for_transaction_receipt(tx_hash, timeout=60)

    logger.info("Upgraded %s to %s (tx: %s)", module_name, new_version, tx_hash.hex())
    return tx_hash.hex()
