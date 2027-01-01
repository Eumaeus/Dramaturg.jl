#!/usr/bin/env bash
# Wrapper kept for the older docs path. The maintained script is ../../sync.sh.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
exec "$ROOT/sync.sh" "$@"
