#!/usr/bin/env bash
set -e

source "$(dirname "$0")/_config.sh"

echo "Starting backend and database..."
cd "$BACKEND_DIR"
docker compose up -d --build