#!/usr/bin/env bash
# Проверяет ownership проектной документации и временного workspace.

set -u

repo="${1:-}"
if [ -z "$repo" ]; then
  repo=$(git rev-parse --show-toplevel 2>/dev/null) || {
    echo "DOC-STRUCTURE: не удалось определить корень git-репозитория" >&2
    exit 1
  }
fi

failed=0
fail() {
  echo "DOC-STRUCTURE: $1" >&2
  failed=1
}

primary_stack=""
lock="$repo/.harness/harness.lock"
if [ -f "$lock" ]; then
  primary_stack=$(python3 -c \
    "import json,sys; data=json.load(open(sys.argv[1], encoding='utf-8')); print((data.get('stacks') or [''])[0])" \
    "$lock" 2>/dev/null || true)
fi

if [ "$primary_stack" != "content" ]; then
  [ -f "$repo/README.md" ] || fail "для программного проекта отсутствует README.md"
  [ -f "$repo/AGENTS.md" ] || fail "для программного проекта отсутствует AGENTS.md"
  [ -f "$repo/docs/README.md" ] || fail "для программного проекта отсутствует docs/README.md"
fi

[ ! -d "$repo/docs/architecture/decisions" ] || \
  fail "устаревший путь docs/architecture/decisions/; ADR должны жить в docs/architecture/adr/"

if [ -d "$repo/.ai" ]; then
  while IFS= read -r path; do
    name=$(basename "$path")
    case "$name" in
      investigations|plans|reviews|evidence|archive) ;;
      *) fail "запрещён верхнеуровневый каталог .ai/$name/" ;;
    esac
  done < <(find "$repo/.ai" -mindepth 1 -maxdepth 1 -type d -print | sort)

  while IFS= read -r path; do
    name=$(basename "$path")
    [ "$name" = "README.md" ] || fail "артефакт .ai/$name должен находиться в разрешённой категории"
  done < <(find "$repo/.ai" -mindepth 1 -maxdepth 1 -type f -print | sort)
fi

exit "$failed"
