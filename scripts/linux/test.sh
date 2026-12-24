#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."

./scripts/linux/check-tools.sh
scratch="${SCRATCH:-.build}"
exec ./scripts/swiftpm.sh test --scratch-path "$scratch" "$@"
