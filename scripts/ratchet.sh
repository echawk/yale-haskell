#!/bin/sh
#
# ratchet.sh -- count things that must never increase and compare them with
# scripts/ratchet-baseline.txt.  Run it as `scripts/check.sh --ratchet`,
# which builds first: the SBCL counters read the build logs.
#
#   scripts/ratchet.sh
#
# Prints one line per counter.  Exit status 1 if a count is above its
# baseline, 0 otherwise.  A count below its baseline passes, with a
# reminder to lower the baseline.  ratchet-baseline.txt explains the
# counters and how they stay the same on Linux and macOS.

cd "$(dirname "$0")/.." || exit 2
LC_ALL=C; export LC_ALL			# the logs are not all valid UTF-8
baseline=scripts/ratchet-baseline.txt
logs=build/sbcl/logs
root=$(pwd -P)
raised=0 lowered=0 skipped=0

# base KEY: the baseline's count for KEY, or nothing.
base() { awk -v k="$1" '$1 == k { print $2; exit }' "$baseline"; }

line() { printf '%-6s %-38s %6s  %s\n' "$1" "$2" "$3" "$4" | sed 's/ *$//'; }

skip() { line skip "$1" - "$2"; skipped=$((skipped+1)); }

# compare KEY COUNT WHY: judge COUNT.  With a WHY, a rise is only reported:
# it says why the count cannot be held against the baseline here.
compare() {
  want=$(base "$1") why=$3
  case $want in
    '') want=0 ;;			# a new counter starts at nothing
    '?') line note "$1" "$2" "no baseline yet: record this count"; return ;;
    *'?') want=${want%?}
      why="the baseline was not measured with this script: record this count" ;;
  esac
  if [ "$2" -gt "$want" ] && [ -n "$why" ]; then
    line note "$1" "$2" "baseline $want; $why"
  elif [ "$2" -gt "$want" ]; then
    line RAISED "$1" "$2" "baseline $want"
    raised=$((raised+1))
  elif [ "$2" -lt "$want" ]; then
    line lower "$1" "$2" "baseline $want: lower it in $baseline"
    lowered=$((lowered+1))
  else
    line ok "$1" "$2" ""
  fi
}

### SBCL's WARNINGs and STYLE-WARNINGs, per build log

# partial LOG DIR...: did the build step that wrote LOG leave compiled files
# of an earlier step in the DIRs?  Then LOG lacks their warnings.  The
# Makefile touches LOG.start as the step begins.
partial() {
  start=$logs/$1.start; shift
  [ -f "$start" ] || return 0
  for dir; do
    [ -z "$(find "$dir" -name '*.fasl' ! -newer "$start" | head -n 1)" ] || return 0
  done
  return 1
}

# warnings KIND LOG: the "caught KIND" messages about this repository's own
# files.  SBCL writes the kind as WARNING or COMMON-LISP:WARNING, depending
# on the current package.  "; file:" names the file for the messages after
# it.
warnings() {
  awk -v kind="$1" -v libs="$root/ocicl/" '
    /^; file: / { file = $3 }
    /^; caught / {
      k = $3; sub(/^COMMON-LISP:/, "", k)
      if (k == kind ":" && index(file, libs) != 1) n++
    }
    END { print n + 0 }' "$logs/$2.log"
}

version=$("${SBCL:-sbcl}" --version | sed -n 's/^SBCL \([0-9]*\.[0-9]*\.[0-9]*\).*/\1/p')
why=""
[ "$version" = "$(base sbcl-version)" ] ||
  why="measured with SBCL $(base sbcl-version), this is $version"
logs_partial() { partial compiler build/sbcl/src || partial haskell98-image build/sbcl/asdf-cache; }
if logs_partial; then
  echo "The build logs cover only part of the source: rebuilding all of it."
  # make compiler by name: make alone lets a missing stamp be while the
  # executable is newer than the sources (.SECONDARY).
  rm -rf build/sbcl/src build/sbcl/asdf-cache build/sbcl/.compiler-stamp
  make compiler && make || exit 1
  if logs_partial; then echo "ratchet: the logs are still partial" >&2; exit 1; fi
fi
for log in compiler haskell98-prelude haskell98-image; do
  for kind in WARNING STYLE-WARNING; do
    compare "sbcl/$log/$kind" "$(warnings $kind $log)" "$why"
  done
done

### Lisp linters, per source directory; they read only .lisp files

# lint KEY COMMAND...: count the "file.lisp:LINE" lines COMMAND prints.
lint() {
  key=$1; shift
  out=$(tools/bound 60 "$@" 2>&1); status=$?
  n=$(printf '%s\n' "$out" | grep -cE '\.lisp:[0-9]+')
  if [ $status -eq 124 ]; then skip "$key" "$1 took more than 60 s"
  elif [ "$n" -eq 0 ] && [ $status -ne 0 ]; then
    skip "$key" "$1 failed or its output has changed: $(printf '%s\n' "$out" | tail -n 1)"
  else compare "$key" "$n" ""; fi
}

lisp_dirs() { git ls-files -co --exclude-standard -- 'src/*.lisp' 'tools/*.lisp' | cut -d/ -f1,2 | sort -u; }

if command -v ocicl > /dev/null 2>&1; then
  for dir in $(lisp_dirs); do lint "ocicl-lint/$dir" ocicl lint "$dir"; done
else skip ocicl-lint "ocicl not found"; fi

if command -v mallet > /dev/null 2>&1; then
  for dir in $(lisp_dirs); do lint "mallet/$dir" mallet "$dir"; done
else skip mallet "mallet not found"; fi

### Tests expected to fail

compare xfail "$(git ls-files -co --exclude-standard -- 'tests/*.xfail' | wc -l | tr -d ' ')" ""

echo "$raised raised, $lowered to lower, $skipped skipped"
[ "$raised" -eq 0 ]
