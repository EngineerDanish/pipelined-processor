#!/usr/bin/env bash
# Opens this repo's Vivado project. Creates it first if build/ is empty.
# Vivado is started from build/logs, so its logs, journals and .Xil folder land there.

set -eo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VIVADO_SETTINGS="${VIVADO_SETTINGS:-$HOME/Documents/VivadoTools/Vivado/Vivado/2018.2/settings64.sh}"
XPR="$REPO_DIR/build/vivado/pipelined_processor.xpr"

if [[ ! -f "$VIVADO_SETTINGS" ]]; then
    echo "Vivado settings not found: $VIVADO_SETTINGS"
    echo "Set VIVADO_SETTINGS to your settings64.sh path and rerun."
    exit 1
fi

mkdir -p "$REPO_DIR/build/logs"
source "$VIVADO_SETTINGS"
export LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libX11.so
cd "$REPO_DIR/build/logs"

if [[ -f "$XPR" ]]; then
    exec vivado "$XPR"
else
    exec vivado -source "$REPO_DIR/scripts/create_project.tcl"
fi
