#!/bin/bash

# Цільова директорія за замовчуванням
TARGET_DIR="${1:-.}"

# Визначення директорії розташування скриптів
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Запуск скрипта пошуку застарілих файлів
"$SCRIPT_DIR/mark_unused.sh" "$TARGET_DIR"

# Отримання коду завершення
STATUS=$?

# Перевірка результату виконання
case "$STATUS" in
    0)
        echo "Unused files found. Starting cleanup..."

        # Видалення зайвих файлів без підтвердження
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