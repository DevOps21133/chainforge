.PHONY: all contracts engine orchestrator webapp deployer dev clean

all: contracts engine orchestrator webapp

# Contracts - build and test with Foundry
contracts:
	cd packages/contracts && forge build

contracts-test:
	cd packages/contracts && forge test -vvv

# Chain Engine - build Go binary
engine:
	cd packages/chain-engine && go build -o bin/chainforge ./cmd/chainforge

engine-test:
	cd packages/chain-engine && go test ./...

# Orchestrator - install deps
orchestrator:
	cd packages/orchestrator && pip install -r requirements.txt

# Webapp - install and build
webapp:
	cd packages/webapp && npm install && npm run build

# Dev mode - run all services
dev:
	docker compose up --build

# Clean build artifacts
clean:
	rm -rf packages/contracts/out packages/contracts/cache
	rm -rf packages/chain-engine/bin
	rm -rf packages/webapp/dist
	rm -rf packages/orchestrator/__pycache__

# Deploy a chain from config
deploy-chain:
	@echo "Usage: make deploy-chain CONFIG=path/to/config.json"
	cd packages/orchestrator && python -m app.cli deploy $(CONFIG)

# Generate genesis from config
genesis:
	@echo "Usage: make genesis CONFIG=path/to/config.json"
	cd packages/orchestrator && python -m app.cli genesis $(CONFIG)
