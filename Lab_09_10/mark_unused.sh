#!/bin/bash

TARGET_DIR="${1:-.}"

if [[ ! -d "$TARGET_DIR" ]]; then
    echo "Directory not found: $TARGET_DIR" >&2
    exit 2
fi

TARGET_DIR=$(realpath -- "$TARGET_DIR") || exit 2

COUNT=0

while IFS= read -r -d '' file; do

    dir_path=$(dirname -- "$file")
    base_name=$(basename -- "$file")

    new_file="$dir_path/~$base_name"

    if [[ -e "$new_file" || -L "$new_file" ]]; then
        echo "Skipped: $new_file already exists"
        continue
    fi

    if mv -- "$file" "$new_file"; then
        echo "Renamed: $file -> $new_file"
        COUNT=$((COUNT + 1))
    fi

done < <(
    find "$TARGET_DIR" -maxdepth 1 -type f \
        -mtime +30 ! -name "~*" -print0
)

echo "Renamed files: $COUNT"

if [[ "$COUNT" -gt 0 ]]; then
    exit 0
else
    exit 1
fi