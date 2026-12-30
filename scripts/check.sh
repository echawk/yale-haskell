#!/bin/sh
#
# check.sh -- the one command that says whether this checkout is good.
# CI runs it (.github/workflows/ci.yml), builders before review and
# reviewers before a merge.
#
#   scripts/check.sh [--quick | --ratchet] [--skip STAGE]... [-j JOBS] [-t SECONDS]
#
# Stages, in order:
#   - shellcheck    the repository's shell scripts (skipped without shellcheck)
#   - build         make
#   - ratchet       scripts/ratchet.sh: warning, lint and .xfail counts against
#                   scripts/ratchet-baseline.txt
#   - haskell98     make test, on tests/haskell98
#   - messages      tests/messages/run-tests: wrong programs and what is said
#   - cache         tests/cache/run-tests: one module of several compiled again
#   - haskell-1.2   make haskell-1.2, then tests/run-tests tests/haskell-1.2
#   - embed         make embed-test
#   - liquid        make liquid-test (its solver tests are skipped without Z3)
#
# --quick runs only the build (which the others need), the ratchet and
# tests/haskell98/smoke; --ratchet only the build and the ratchet.  --skip leaves a stage out; -j and -t go to
# tests/run-tests.  Every stage runs even if an earlier one failed, except
# that nothing is tested after a failed build.  Each stage's output goes to
# build/check/<stage>.log, and is shown, without its passing tests, when
# the stage fails.  The summary at the end has one line per stage: pass,
# FAIL or skip.  The exit status is 0 if no stage failed, 1 if one did and
# 2 for a wrong command line.

# The compiler checks its intermediate code after every pass
# (YALE_HASKELL_LINT; it takes about 3% longer to compile), so each test
# tests the passes too.

cd "$(dirname "$0")/.." || exit 2
export YALE_HASKELL_LINT="${YALE_HASKELL_LINT-1}"

stages="shellcheck build ratchet haskell98 messages cache haskell-1.2 embed liquid"

usage() {
  echo "usage: scripts/check.sh [--quick | --ratchet] [--skip STAGE]... [-j JOBS] [-t SECONDS]" >&2
  echo "stages: $stages" >&2
  exit 2
}

# is_in WORD WORDS: is WORD one of WORDS?
is_in() { case " $2 " in *" $1 "*) return 0 ;; esac; return 1; }

number() { case $1 in ''|*[!0-9]*|0) usage ;; esac; }

mode=full skip="" testflags=-v
while [ $# -gt 0 ]; do
  case $1 in
    --quick|--ratchet) [ "$mode" = full ] || usage; mode=${1#--}; shift ;;
    --skip) is_in "${2:-?}" "$stages" || usage; skip="$skip $2"; shift 2 ;;
    -j|-t) number "${2:-}"; testflags="$testflags $1 $2"; shift 2 ;;
    *) usage ;;
  esac
done

logs=build/check
mkdir -p "$logs" || exit 2
summary=$logs/summary
: > "$summary"
failed=no built=yes

# record STATUS STAGE SECONDS NOTE: a line of the summary.
record() {
  printf '%-5s %-12s %5s  %s\n' "$1" "$2" "$3" "$4" | sed 's/ *$//' >> "$summary"
}

# stage NAME COMMAND...: run a stage, unless it is not wanted.
stage() {
  name=$1; shift
  if is_in "$name" "$skip"; then
    record skip "$name" - "--skip $name"
    return
  fi
  if [ "$built" = no ] && is_in "$name" "ratchet haskell98 messages cache haskell-1.2 embed"; then
    record skip "$name" - "the build failed"
    return
  fi
  log=$logs/$name.log
  echo "==> $name"
  start=$(date +%s)
  "$@" > "$log" 2>&1
  status=$?
  secs=$(($(date +%s) - start))s
  case $status in
    0) record pass "$name" "$secs" "$(note | sed 's/; $//')" ;;
    "$skipped") record skip "$name" - "$(tail -n 1 "$log")" ;;
    *)
      failed=yes
      [ "$name" = build ] && built=no
      grep -aEv '^(pass|xfail) ' "$log" | tail -n 400
      record FAIL "$name" "$secs" "exit status $status; $(note)see $log" ;;
  esac
}

# What a stage returns when it could not run for want of a tool; the last
# line of its output says which.
skipped=77

# note: what a finished stage has to say: its test counts, and what it
# skipped.
note() {
  grep -aE '^(SKIPPED: |OK: |[0-9]+ (passed|raised), )' "$log" | awk '{ printf "%s; ", $0 }'
}

# The shell scripts are the files that start with a sh or bash #! line, and
# any *.sh, that git tracks or could add: not ocicl/, build/, the clones in
# ref/ or the submodule.
shell_scripts() {
  { git ls-files -co --exclude-standard -- '*.sh'
    git grep --untracked -lIE '^#! ?/.*[/ ](ba)?sh( |$)' | while read -r f; do
      read -r first < "$f"
      case $first in '#!'*) echo "$f" ;; esac
    done
  } | sort -u
}

shellcheck_stage() {
  command -v shellcheck > /dev/null 2>&1 || {
    echo "SKIPPED: shellcheck not found"
    return $skipped
  }
  scripts=$(shell_scripts)
  [ -n "$scripts" ] || { echo "no shell scripts found: is this a git checkout?"; return 1; }
  shellcheck --version | grep '^version:'
  echo "$scripts"
  echo "$scripts" | tr '\n' '\0' | xargs -0 shellcheck
}

haskell12_stage() {
  make haskell-1.2 || return
  # shellcheck disable=SC2086  # several options (YHS-0.3)
  tests/run-tests $testflags tests/haskell-1.2
}

[ "$mode" = full ] && stage shellcheck shellcheck_stage
stage build make
stage ratchet scripts/ratchet.sh
case $mode in
  quick) stage haskell98 make test TESTFLAGS="$testflags tests/haskell98/smoke" ;;
  full)
    stage haskell98 make test TESTFLAGS="$testflags tests/haskell98"
    stage messages tests/messages/run-tests
    stage cache tests/cache/run-tests
    stage haskell-1.2 haskell12_stage
    stage embed make embed-test
    stage liquid tools/bound 900 make liquid-test ;;
esac

echo
cat "$summary"
if [ "$failed" = yes ]; then echo "check: FAILED"; exit 1; fi
echo "check: ok"
