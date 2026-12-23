# 0.1.2's Mac run on the release branch

The release's step 2 (the M5 plan, §4.9; ADR-0022, amended): the release branch's `make test` on
the Mac, with Apple's library and with Homebrew's, before the squash merge and the tag. The
branch is `release-0.1.2`: CHANGELOG.md's `[0.1.2]` entry, `Akku.manifest` at 0.1.2, and both
clone lines at `--branch v0.1.2`. If `akku` is installed on the Mac, step 4 also runs
`make check-akku` there, its first run on a Mac's `/bin/sh` and BSD tools (the ledger's Open
item).

These are its commands, for zsh, in your chez-sqlite3 clone. They carry no comments. They write
under `build/rel012-mac/`, which git ignores, and `rel012-mac.tgz` at the clone's root.

## 1. Get the release branch

Start from a clean tree: `git status --short` should print nothing that git tracks. The
`git log` line should be the branch's head, the one PR #68 shows.

```
git status --short
git fetch origin release-0.1.2
git switch release-0.1.2
git pull --ff-only
git log --oneline -1
mkdir -p build/rel012-mac
sw_vers | tee build/rel012-mac/macos.txt
git log --oneline -1 > build/rel012-mac/head.txt
```

## 2. Apple's library

```
unset CHEZ_SQLITE3_LIBRARY C_INCLUDE_PATH
make test 2>&1 | tee build/rel012-mac/apple-test.txt
```

## 3. Homebrew's library

```
export CHEZ_SQLITE3_LIBRARY=/opt/homebrew/opt/sqlite/lib/libsqlite3.dylib
export C_INCLUDE_PATH=/opt/homebrew/opt/sqlite/include
make test 2>&1 | tee build/rel012-mac/brew-test.txt
unset CHEZ_SQLITE3_LIBRARY C_INCLUDE_PATH
```

## 4. Akku, if it is installed

The line runs the check only when `akku` is on `PATH`, and prints nothing when it isn't. An
akku that isn't on `PATH` can be named instead: `make check-akku AKKU=/path/to/akku`.

```
command -v akku && make check-akku 2>&1 | tee build/rel012-mac/check-akku.txt
```

## 5. Back to `main`, and send back

```
git switch main
tar czf rel012-mac.tgz build/rel012-mac/*.txt
```

Send `rel012-mac.tgz`. A step that fails is a result too: carry on to the next one.

## What we will read

- `head.txt` names the branch's head, the commit CI tested.
- Each `make test` ends with `test: ran 93, passed 93, failed 0, hung 0`, as on Linux, and as
  0.1.1's run did on the Mac with each library ([its steps and results](../release-0.1.1/mac.md)).
- `test-docs` gives `# of expected passes      191` on both, as on Linux and as 0.1.1's did.
- The libraries are the ones README.org's Status names: Apple's run's P4 line names SQLite
  3.51.0, Homebrew's 3.54.1. `macos.txt` names macOS 26. Another version is a question for the
  Status before the tag.
- Apple's run names its unavailable rows as 0.1.1's did; Homebrew's names none.
- `test-manifest` passes on both, holding the manifest, the changelog and the clone lines at
  0.1.2 together.
- `make test` runs `check-help` before its suites, which prints nothing when it passes: a run
  that reaches its suites shows its `grep -o` passed on the Mac's BSD grep, which settles the
  ledger's Open item on it.
- `check-akku.txt`, if akku ran, ends with "src/'s 30 libraries and its legal notices installed
  and nothing else, and a consumer queried a database", as on Linux. ADR-0022's gate for the
  tag is the host's run, already done; a failure on the Mac is the check's, on a Mac's
  `/bin/sh` and BSD tools, and goes to the ledger as Open rather than holding the tag.

## What it gave

On `fa1dc29`, PR #68's head, macOS 26.7.1, 2026-12-22 ([outputs](out/mac/)); `head.txt` names
the head.

`make test` ran 93 and passed 93 with Apple's library and with Homebrew's. `test-docs` gave 191 on
each, and the P4 lines named 3.51.0 and 3.54.1. Apple's run named the same 140 rows unavailable
as 0.1.1's, line for line; Homebrew's named none. `test-manifest` passed on both, 107. Each run
reached its suites, so `check-help` passed on the Mac's BSD grep. `make check-akku` passed with
the Mac's akku, its first run on a Mac. The squash's tree is `fa1dc29`'s ([the release](README.md)).
