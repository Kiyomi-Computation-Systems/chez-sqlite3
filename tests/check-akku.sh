#!/bin/sh
# check-akku: install this package with Akku the way a consumer would, and
# check what lands on the consumer's library path (ADR-0022).
#
# A consumer project is made in a temporary directory. Its Akku.lock points
# the package at a directory unpacked from `git archive`, which is what
# Akku's archive serves for a tag, so .gitattributes' export-ignore rules
# apply. `git stash create` snapshots tracked files as they are on disk, so
# uncommitted edits to them, and new files once `git add`ed, are what gets
# tested. Before installing:
#
#   0. the archive must leave out .plans and AGENTS.md, and hold
#      src/chez-sqlite3.sls, so that an empty archive cannot pass.
#
# After `akku install`:
#
#   1. what the package installs, by the consumer's .akku/list, must be
#      R6RS libraries and its legal notices alone (LICENSE, and any file
#      Akku takes for one): each library a copy of a .sls file under the
#      archive's src/, and each of those landing. Any other kind of entry
#      fails, an R7RS library or a program among them. The
#      docs site's (site ...) libraries, and the test fixtures, several of
#      which are libraries named (chez-sqlite3 private ...), would land on
#      every consumer's library path; .akkuignore keeps them out. The
#      site's are named first.
#   2. a consumer program, run with only the library path that
#      .akku/bin/activate sets, must import (chez-sqlite3) and query a
#      database in memory. The variables activate builds that path from
#      are cleared first, so no library from elsewhere answers an import.
#
# Akku.manifest names no runtime dependency, and this check installs none:
# it fails if one is named.
#
# Runs on the host, not in the container: it needs git, tar, akku, and a
# threaded Chez that finds libsqlite3 itself (ADR-0002). AKKU and CHEZ name
# the last two. AKKU_INSTALL_LIMIT is the install's limit in seconds.
set -eu
AKKU=${AKKU:-akku}
CHEZ=${CHEZ:-scheme}
limit=${AKKU_INSTALL_LIMIT:-120}
root=$(cd "$(dirname "$0")/.." && pwd)

fail() { echo "check-akku: $*" >&2; exit 1; }

case $limit in
  ''|*[!0-9]*|0*) fail "AKKU_INSTALL_LIMIT is '$limit'; give a whole number of seconds, from 1" ;;
esac
[ "${#limit}" -le 5 ] || fail "AKKU_INSTALL_LIMIT is '$limit'; give at most 99999 seconds"

for tool in git tar "$AKKU" "$CHEZ"; do
  command -v "$tool" >/dev/null 2>&1 ||
    fail "$tool not found; this check runs on the host, with AKKU and CHEZ naming akku and Chez if they are not on PATH"
done

# AKKU and CHEZ as absolute paths, since the check runs them from its own
# directories: command -v gives a found name's path, and a relative path
# as it was given.
absolute() {
  found=$(command -v "$1")
  case $found in
    /*) echo "$found" ;;
    *) echo "$PWD/$found" ;;
  esac
}
AKKU=$(absolute "$AKKU")
CHEZ=$(absolute "$CHEZ")

# Whatever is still running at exit is stopped: the install and its
# watchdog, when an interrupt, a hangup, a quit or a failure ends the
# check during them. Untrapped, those signals would end the check without
# its exit trap.
akku=
watchdog=
work=$(mktemp -d)
cleanup() {
  [ -z "$watchdog" ] || kill "$watchdog" 2>/dev/null || :
  [ -z "$akku" ] || kill "$akku" 2>/dev/null || :
  rm -rf "$work"
}
trap cleanup EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 131' QUIT
trap 'exit 143' TERM

# The package's name and version on one line, then one runtime dependency
# per line.
cat > "$work/manifest.ss" <<'EOF'
(with-input-from-file "Akku.manifest"
  (lambda ()
    (let loop ()
      (let ((d (read)))
        (cond ((eof-object? d) (error 'check-akku "no akku-package form"))
              ((and (pair? d) (eq? (car d) 'akku-package))
               (display (car (cadr d))) (display " ")
               (display (cadr (cadr d))) (newline)
               (for-each (lambda (dep) (display (car dep)) (newline))
                         (cond ((assq 'depends (cddr d)) => cdr)
                               (else '()))))
              (else (loop)))))))
EOF
manifest=$(cd "$root" && "$CHEZ" -q --script "$work/manifest.ss") ||
  fail "could not read Akku.manifest"
package=$(echo "$manifest" | sed -n '1s/ .*//p')
version=$(echo "$manifest" | sed -n '1s/.* //p')
depends=$(echo "$manifest" | sed '1d')
[ -n "$package" ] && [ -n "$version" ] || fail "Akku.manifest gave no name and version"
[ -z "$depends" ] ||
  fail "Akku.manifest names a runtime dependency ($(echo $depends)), and this check installs none"

# The archive of the tracked files as they are on disk. `git stash create`
# prints nothing when the tree is clean. A pipeline's status is its last
# command's, so the archive goes through a file: under set -e, a failing
# git or tar fails the script.
ref=$(cd "$root" && git stash create)
(cd "$root" && git archive --format=tar "${ref:-HEAD}") > "$work/$package.tar"
mkdir -p "$work/pkg/$package"
(cd "$work/pkg/$package" && tar -xf -) < "$work/$package.tar"

# 0. What the archive ships: no design records, and the library.
tar -tf "$work/$package.tar" > "$work/archive.txt"
awk -F/ '!seen[$1]++ { print $1 }' "$work/archive.txt" > "$work/archive-top.txt"
for record in .plans AGENTS.md; do
  ! grep -qxF "$record" "$work/archive-top.txt" ||
    fail "the package would ship $record; .gitattributes must mark it export-ignore"
done
grep -qxF src/chez-sqlite3.sls "$work/archive.txt" ||
  fail "the archive holds no src/chez-sqlite3.sls, so it cannot be the package"

mkdir "$work/consumer"
cd "$work/consumer"
cat > Akku.manifest <<EOF
#!r6rs
(import (akku format manifest))
(akku-package ("check-akku-consumer" "0.0.0")
  (synopsis "check-akku's consumer") (authors "check-akku") (license "MIT")
  (depends ("$package" "^$version")))
EOF
cat > Akku.lock <<EOF
#!r6rs
(import (akku format lockfile))
(projects ((name "$package") (location (directory "$work/pkg/$package"))))
EOF
echo "check-akku: installing $package $version as a consumer would"
# Akku parses every Scheme source it scans before it drops a test's, and
# its parser never finishes an import whose `only` names the import set
# itself, as one fixture's does. So the install has a limit, and passing
# it fails.
# The watchdog marks the limit before it stops the install, so the mark is
# there by the time the install's wait returns; it is stopped once the
# install ends, so it doesn't go on polling a process ID already reaped.
"$AKKU" install > install.log 2>&1 &
akku=$!
( i=0
  while [ "$i" -lt "$limit" ] && kill -0 "$akku" 2>/dev/null; do sleep 1; i=$((i + 1)); done
  if kill -0 "$akku" 2>/dev/null; then
    touch "$work/timed-out" 2>/dev/null || :
    kill "$akku" 2>/dev/null || :
  fi ) &
watchdog=$!
status=0
wait "$akku" || status=$?
akku=
kill "$watchdog" 2>/dev/null || :
wait "$watchdog" 2>/dev/null || :
watchdog=
if [ "$status" -ne 0 ]; then
  cat install.log >&2
  [ ! -e "$work/timed-out" ] ||
    fail "akku install ran past ${limit}s and was stopped; a file it scans may never finish parsing (.akkuignore must list it)"
  fail "akku install failed"
fi

# 1. The package installs R6RS libraries and its legal notices alone. Each
# library that lands is a copy of a file under the archive's src/, and each
# file there lands. Akku names a file by its library and by the Schemes it
# suits (connection.chezscheme.sls, and chez-sqlite3/main.sls beside
# chez-sqlite3.sls), so files are matched by content, not by path.
awk -F '\t' -v p="$package" '$2 == p && $3 != "r6rs-library" && $3 != "legal-notice-file" { print $1 " (" $3 ")" }' \
  .akku/list > other.txt
[ ! -s other.txt ] ||
  fail "$package installs what is no R6RS library of src/ nor a legal notice: $(tr '\n' ' ' < other.txt)"
awk -F '\t' -v p="$package" '$2 == p && $3 == "r6rs-library" { print $1 }' .akku/list |
  LC_ALL=C sort > installed.txt
site=$(awk '/^\.akku\/lib\/site\// { sub("^\\.akku/lib/", ""); printf "%s%s", sep, $0; sep = " " }' installed.txt)
[ -z "$site" ] ||
  fail "$package installs the docs site's libraries ($site): .akkuignore must list site"
(cd "$work/pkg/$package" && find src -name '*.sls' -type f) | LC_ALL=C sort > sources.txt
[ -s sources.txt ] || fail "the archive holds no .sls file under src/"
: > matched.txt
: > extra.txt
while IFS= read -r lib; do
  found=
  while IFS= read -r src; do
    if cmp -s "$lib" "$work/pkg/$package/$src"; then found=$src; break; fi
  done < sources.txt
  if [ -n "$found" ]; then echo "$found" >> matched.txt; else echo "${lib#.akku/lib/}" >> extra.txt; fi
done < installed.txt
LC_ALL=C sort -u matched.txt | LC_ALL=C comm -23 sources.txt - > missing.txt
[ ! -s extra.txt ] ||
  fail "$package installs libraries that are no file of src/: $(tr '\n' ' ' < extra.txt)"
[ ! -s missing.txt ] ||
  fail "$package does not install these files of src/: $(tr '\n' ' ' < missing.txt)"

# 2. A consumer imports the library with only Akku's library path.
cat > consumer.sps <<'EOF'
(import (rnrs) (chez-sqlite3))
(define db (open-database ":memory:"))
(write (query-row db "select 'akku', 1 + 1"))
(newline)
(close-database! db)
EOF
# The single quotes are deliberate: $0 is expanded by the inner shell.
# shellcheck disable=SC2016
out=$(env -u CHEZSCHEMELIBDIRS -u CHEZSCHEMELIBEXTS -u R6RS_PATH -u R7RS_PATH \
        sh -c '. .akku/bin/activate && exec "$0" --program consumer.sps' "$CHEZ" 2>&1) ||
  fail "consumer.sps failed with Akku's library path: $out"
[ "$out" = '#("akku" 2)' ] ||
  fail "consumer.sps printed '$out', not '#(\"akku\" 2)'"

echo "check-akku: no records in the archive, src/'s $(wc -l < sources.txt | tr -d ' ') libraries and its legal notices installed and nothing else, and a consumer queried a database"
