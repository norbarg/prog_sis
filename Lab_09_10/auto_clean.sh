#!/bin/bash

TARGET_DIR="${1:-.}"

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

"$SCRIPT_DIR/mark_unused.sh" "$TARGET_DIR"

STATUS=$?

case "$STATUS" in
    0)
        echo "Unused files found. Starting cleanup..."

       
        "$SCRIPT_DIR/cleanup.sh" -y "$TARGET_DIR"
        ;;
    1)
        echo "No new unused files found. Cleanup skipped."
        ;;
    *)
        echo "Error while marking unused files." >&2
        exit 1
        ;;
esac