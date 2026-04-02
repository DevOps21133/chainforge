#!/bin/bash
# ChainForge — One-Command Start Script
# Starts the orchestrator API and webapp dev server

set -euo pipefail

echo "=== ChainForge ==="
echo "Starting development environment..."
echo ""

# Check prerequisites
command -v python >/dev/null 2>&1 || { echo "Python 3 is required"; exit 1; }
command -v node >/dev/null 2>&1 || { echo "Node.js is required"; exit 1; }

# Install Python deps
echo "[1/3] Installing orchestrator dependencies..."
cd packages/orchestrator
pip install -r requirements.txt -q 2>/dev/null || pip install -r requirements.txt
cd ../..

# Install webapp deps (if needed)
echo "[2/3] Installing webapp dependencies..."
cd packages/webapp
if [ ! -d "node_modules" ]; then
    npm install
fi
cd ../..

# Create data directory
mkdir -p data

# Start orchestrator in background
echo "[3/3] Starting services..."
echo ""

cd packages/orchestrator
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload &
ORCHESTRATOR_PID=$!
cd ../..

# Start webapp dev server
cd packages/webapp
npx vite --host &
WEBAPP_PID=$!
cd ../..

echo ""
echo "=== ChainForge is running ==="
echo ""
echo "  Webapp:       http://localhost:5173"
echo "  API:          http://localhost:8000"
echo "  API Docs:     http://localhost:8000/docs"
echo ""
echo "Press Ctrl+C to stop all services"

# Cleanup on exit
trap "kill $ORCHESTRATOR_PID $WEBAPP_PID 2>/dev/null; exit" INT TERM

# Wait for either process to exit
wait
