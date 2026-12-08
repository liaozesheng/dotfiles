#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v shellcheck >/dev/null 2>&1; then
  echo "shellcheck 未安装；Ubuntu: sudo apt install shellcheck" >&2
  exit 1
fi

find "$ROOT_DIR" -type f -name '*.sh' -not -path '*/.git/*' -print0 |
  while IFS= read -r -d '' file; do
    shellcheck "$file"
  done
