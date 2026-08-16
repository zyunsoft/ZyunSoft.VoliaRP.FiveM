#!/usr/bin/env bash

set -euo pipefail

resource_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../txData/server/resources/[deps]/screencapture" && pwd)"

cd "$resource_dir"
corepack pnpm@9.11.0 install --frozen-lockfile
corepack pnpm@9.11.0 build:game
corepack pnpm@9.11.0 build:gameview
corepack pnpm@9.11.0 build:nui

echo "screencapture built successfully"
