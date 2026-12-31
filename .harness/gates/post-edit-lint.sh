#!/usr/bin/env bash
# Линтует только что изменённый файл средствами стека. Гейт никогда
# не блокирует работу, форматирует файлы последовательно. Всё, что должно блокировать,
# живёт в stop-gate.
#
# Стек реализует `stack_lint_file <repo> <path>` в .harness/stack.sh. Нет стека или нет
# функции, значит делать нечего.

set -u

input=$(cat)
cwd=$(printf '%s' "$input" | python3 -c \
  "import json,sys;print(json.load(sys.stdin).get('cwd',''))" 2>/dev/null)
[ -z "$cwd" ] && cwd="${CLAUDE_PROJECT_DIR:-$PWD}"
repo=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null) || exit 0

STACK="$repo/.harness/stack.sh"
[ -f "$STACK" ] || exit 0
# shellcheck source=/dev/null
. "$STACK"

type stack_lint_file >/dev/null 2>&1 || exit 0
while IFS= read -r -d '' path; do
  stack_lint_file "$repo" "$path" >/dev/null 2>&1 || :
done < <(printf '%s' "$input" | python3 "$repo/.harness/gates/rules-inject.py" --lint-paths "$repo")
exit 0
