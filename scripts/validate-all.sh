#!/bin/bash
# validate-all.sh — Run terraform validate across all modules and environments

set -e
ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
PASS=0; FAIL=0

validate_dir() {
  local dir="$1"
  echo -n "  Validating $dir ... "
  if terraform -chdir="$dir" init -backend=false -input=false -no-color > /dev/null 2>&1 && \
     terraform -chdir="$dir" validate -no-color > /dev/null 2>&1; then
    echo "OK"
    PASS=$((PASS+1))
  else
    echo "FAILED"
    terraform -chdir="$dir" validate
    FAIL=$((FAIL+1))
  fi
}

echo ""
echo "=== Modules ==="
for dir in "$ROOT"/modules/*/; do validate_dir "$dir"; done

echo ""
echo "=== Environments ==="
for dir in "$ROOT"/environments/*/; do validate_dir "$dir"; done

echo ""
echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
