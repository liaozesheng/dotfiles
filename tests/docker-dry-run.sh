#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v docker >/dev/null 2>&1; then
  echo "docker 未安装，跳过容器 dry-run" >&2
  exit 1
fi

docker run --rm \
  -v "$ROOT_DIR:/src" \
  -w /src \
  ubuntu:24.04 \
  bash -lc './init.sh --list && ./init.sh --dry-run --yes'
