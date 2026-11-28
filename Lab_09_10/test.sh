#!/bin/bash

# Директорія розташування скриптів
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Створення тимчасової тестової директорії
TEST_DIR=$(mktemp -d) || exit 1

# Видалення тестової директорії після завершення
trap 'rm -rf -- "$TEST_DIR"' EXIT

PASSED=0
FAILED=0

# Функція перевірки результатів
check() {
    local description="$1"
    shift

    if "$@"; then
        echo "[PASS] $description"
        PASSED=$((PASSED + 1))
    else
        echo "[FAIL] $description"
        FAILED=$((FAILED + 1))
    fi
}

# Створення тестової структури
mkdir -p "$TEST_DIR/cleanup/nested"
mkdir -p "$TEST_DIR/cleanup/empty"
mkdir -p "$TEST_DIR/mark"
mkdir -p "$TEST_DIR/auto"

CLEAN="$TEST_DIR/cleanup"
MARK="$TEST_DIR/mark"
AUTO="$TEST_DIR/auto"

touch "$CLEAN/report.txt"
touch "$CLEAN/cache.tmp"
touch "$CLEAN/-temp.txt"
touch "$CLEAN/_backup.txt"
touch "$CLEAN/~old.txt"
touch "$CLEAN/temp file.tmp"
touch "$CLEAN/nested/data.tmp"
touch "$CLEAN/nested/notes.txt"

# Тест 1. Виведення довідки
echo "=== Test 1: Help mode ==="

OUTPUT=$("$SCRIPT_DIR/cleanup.sh" -h)
check "Help is displayed" grep -q "Usage:" <<< "$OUTPUT"

# Тест 2. Режим без видалення
echo
echo "=== Test 2: Dry-run mode ==="

OUTPUT=$("$SCRIPT_DIR/cleanup.sh" -t "$CLEAN")
echo "$OUTPUT"

check "Temporary file preserved" test -f "$CLEAN/cache.tmp"
check "File with spaces preserved" test -f "$CLEAN/temp file.tmp"
check "Nested file not listed" test "${OUTPUT#*nested/data.tmp}" = "$OUTPUT"

# Тест 3. Рекурсивний тестовий режим
echo
echo "=== Test 3: Recursive dry-run ==="

OUTPUT=$("$SCRIPT_DIR/cleanup.sh" -r -t "$CLEAN")
echo "$OUTPUT"

check "Nested file found" grep -q "nested/data.tmp" <<< "$OUTPUT"
check "Nested file preserved" test -f "$CLEAN/nested/data.tmp"
check "Empty directory preserved" test -d "$CLEAN/empty"

# Тест 4. Примусове рекурсивне видалення
echo
echo "=== Test 4: Recursive forced cleanup ==="

"$SCRIPT_DIR/cleanup.sh" -y -r "$CLEAN"

check "Temporary file removed" test ! -e "$CLEAN/cache.tmp"
check "Dash-prefixed file removed" test ! -e "$CLEAN/-temp.txt"
check "Underscore-prefixed file removed" test ! -e "$CLEAN/_backup.txt"
check "Tilde-prefixed file removed" test ! -e "$CLEAN/~old.txt"
check "File with spaces removed" test ! -e "$CLEAN/temp file.tmp"
check "Nested temporary file removed" test ! -e "$CLEAN/nested/data.tmp"
check "Empty directory removed" test ! -d "$CLEAN/empty"
check "Regular file preserved" test -f "$CLEAN/report.txt"
check "Nested regular file preserved" test -f "$CLEAN/nested/notes.txt"
check "Target directory preserved" test -d "$CLEAN"

# Тест 5. Маркування застарілих файлів
echo
echo "=== Test 5: Mark unused files ==="

touch -d "45 days ago" "$MARK/old.txt"
touch -d "2 months ago" "$MARK/~marked.txt"
touch "$MARK/new.txt"

"$SCRIPT_DIR/mark_unused.sh" "$MARK"
STATUS=$?

check "Exit status is 0" test "$STATUS" -eq 0
check "Old file renamed" test -f "$MARK/~old.txt"
check "Original filename removed" test ! -e "$MARK/old.txt"
check "New file preserved" test -f "$MARK/new.txt"
check "No duplicate prefix" test ! -e "$MARK/~~marked.txt"

# Тест 6. Повторне маркування
echo
echo "=== Test 6: Repeated marking ==="

"$SCRIPT_DIR/mark_unused.sh" "$MARK"
STATUS=$?

check "Exit status is 1" test "$STATUS" -eq 1
check "Marked file preserved" test -f "$MARK/~old.txt"

# Тест 7. Автоматичне очищення
echo
echo "=== Test 7: Automatic cleanup ==="

touch -d "2 months ago" "$AUTO/unused.txt"
touch "$AUTO/session.tmp"
touch "$AUTO/regular.txt"

"$SCRIPT_DIR/auto_clean.sh" "$AUTO"

check "Old file removed" test ! -e "$AUTO/unused.txt"
check "Marked file removed" test ! -e "$AUTO/~unused.txt"
check "Temporary file removed" test ! -e "$AUTO/session.tmp"
check "Regular file preserved" test -f "$AUTO/regular.txt"

# Тест 8. Відсутність нових застарілих файлів
echo
echo "=== Test 8: Automatic cleanup skipped ==="

touch "$AUTO/new.tmp"

"$SCRIPT_DIR/auto_clean.sh" "$AUTO"

check "Cleanup correctly skipped" test -f "$AUTO/new.tmp"

# Підсумки тестування
echo
echo "=============================="
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "=============================="

if [[ "$FAILED" -eq 0 ]]; then
    exit 0
else
    exit 1
fi