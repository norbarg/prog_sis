#!/bin/bash

# Початкові параметри
TARGET_DIR="."
RECURSIVE=false
FORCE=false
TEST=false
DIR_SET=false

# Виведення довідки
show_help() {
    echo "Usage: $0 [-y] [-r] [-t] [directory]"
    echo "  -h, --help       Show help"
    echo "  -r, --recursive  Recursive cleanup"
    echo "  -y, --yes        Delete without confirmation (first argument)"
    echo "  -t, --test       Show files without deleting"
}

# Перевірка першого параметра
if [[ "$1" == "-y" || "$1" == "--yes" ]]; then
    FORCE=true
    shift
fi

# Обробка аргументів командного рядка
while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)
            show_help
            exit 0
            ;;
        -r|--recursive)
            RECURSIVE=true
            ;;
        -t|--test)
            TEST=true
            ;;
        -*)
            echo "Invalid option: $1" >&2
            exit 1
            ;;
        *)
            if [[ "$DIR_SET" == true ]]; then
                echo "Too many directories" >&2
                exit 1
            fi
            TARGET_DIR="$1"
            DIR_SET=true
            ;;
    esac
    shift
done

# Перевірка існування директорії
if [[ ! -d "$TARGET_DIR" ]]; then
    echo "Directory not found: $TARGET_DIR" >&2
    exit 1
fi

TARGET_DIR=$(realpath -- "$TARGET_DIR") || exit 1

# Налаштування глибини пошуку
DEPTH=()

if [[ "$RECURSIVE" == false ]]; then
    DEPTH=(-maxdepth 1)
fi

# Пошук та обробка зайвих файлів
while IFS= read -r -d '' file; do
    if [[ "$TEST" == true ]]; then
        echo "Would delete: $file"
    elif [[ "$FORCE" == true ]]; then
        rm -f -- "$file"
    else
        rm -i -- "$file" < /dev/tty
    fi
done < <(
    find "$TARGET_DIR" "${DEPTH[@]}" -type f \
        \( -name "*.tmp" -o -name "-*" \
        -o -name "_*" -o -name "~*" \) -print0
)

# Видалення порожніх вкладених директорій
if [[ "$RECURSIVE" == true && "$TEST" == false ]]; then
    find "$TARGET_DIR" -mindepth 1 -depth \
        -type d -empty -delete
fi