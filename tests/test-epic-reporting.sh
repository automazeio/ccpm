#!/bin/bash
set -eu

scripts="$(cd "$(dirname "${BASH_SOURCE[0]}")/../skill/ccpm/references/scripts" && pwd)"
workspace=$(mktemp -d)
trap 'rm -rf -- "$workspace"' EXIT
cd "$workspace"

mkdir -p .claude/epics/demo
cat > .claude/epics/demo/epic.md <<'DATA'
---
name: demo
status: in-progress
---
DATA
cat > .claude/epics/demo/1.md <<'DATA'
---
name: First
status: open
parallel: true
---
DATA
cat > .claude/epics/demo/2.md <<'DATA'
---
name: Second
status: in-progress
---
DATA
cat > .claude/epics/demo/3.md <<'DATA'
---
name: Third
status: closed
---
DATA
cat > .claude/epics/demo/4.md <<'DATA'
---
name: Fourth
status: in_progress
---
DATA
cat > .claude/epics/demo/5.md <<'DATA'
---
name: Fifth
status: open
depends_on: [2]
---
DATA
cat > .claude/epics/demo/6.md <<'DATA'
---
name: Sixth
---
DATA
cat > .claude/epics/demo/7-analysis.md <<'DATA'
---
name: Not a task
status: open
---
DATA

show_output=$(bash "$scripts/epic-show.sh" demo)
status_output=$(bash "$scripts/epic-status.sh" demo)
next_output=$(bash "$scripts/next.sh")
failures=0

assert_line() {
  if ! printf '%s\n' "$1" | grep -Fxq -- "$2"; then
    printf 'Missing expected line: %s\n' "$2" >&2
    failures=$((failures + 1))
  fi
}

assert_line "$show_output" '  ⬜ #1 - First (parallel)'
assert_line "$show_output" '  ⬜ #2 - Second'
assert_line "$show_output" '  ✅ #3 - Third'
assert_line "$status_output" '  Total tasks: 6'
assert_line "$status_output" '  ✅ Completed: 1'
assert_line "$status_output" '  🔄 Available: 2'
assert_line "$status_output" '  🚧 In progress: 2'
assert_line "$status_output" '  ⏸️ Blocked: 1'
assert_line "$next_output" '📊 Summary: 2 tasks ready to start'

if [ "$failures" -ne 0 ]; then
  printf '\n%s\n\n%s\n' "$show_output" "$status_output" >&2
  exit 1
fi
printf 'Epic reporting regression checks passed.\n'
