#!/bin/bash

# Цільова директорія за замовчуванням
TARGET_DIR="${1:-.}"

# Перевірка існування директорії
if [[ ! -d "$TARGET_DIR" ]]; then
    echo "Directory not found: $TARGET_DIR" >&2
    exit 2
fi

TARGET_DIR=$(realpath -- "$TARGET_DIR") || exit 2

# Лічильник перейменованих файлів
COUNT=0

# Пошук файлів, які не змінювалися понад 30 днів
while IFS= read -r -d '' file; do

    # Отримання шляху та імені файлу
    dir_path=$(dirname -- "$file")
    base_name=$(basename -- "$file")

    # Формування нового імені
    new_file="$dir_path/~$base_name"

    # Перевірка наявності файлу з новим іменем
    if [[ -e "$new_file" || -L "$new_file" ]]; then
        echo "Skipped: $new_file already exists"
        continue
    fi

    # Перейменування файлу
    if mv -- "$file" "$new_file"; then
        echo "Renamed: $file -> $new_file"
        COUNT=$((COUNT + 1))
    fi

done < <(
    find "$TARGET_DIR" -maxdepth 1 -type f \
        -mtime +30 ! -name "~*" -print0
)

echo "Renamed files: $COUNT"

# Повернення коду завершення
if [[ "$COUNT" -gt 0 ]]; then
    exit 0
else
    exit 1
fi