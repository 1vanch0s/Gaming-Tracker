#!/usr/bin/env bash
set -e

source "$(dirname "$0")/_config.sh"

echo "Showing backend logs..."
cd "$BACKEND_DIR"
docker compose logs -f api