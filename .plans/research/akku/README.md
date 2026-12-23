# Akku: what it installs from this package, and how to publish it

The maintainer asked on 2026-12-22, "publish it to Akku", and then, "we don't want to install the
test fixtures or site". Their answers to the questions that followed: "Host check, release step"
(`make check-akku`, run on the host before each tag, in neither `make test` nor CI); "After it's
listed" (the docs name Akku only once the index lists the package); and "Library path only"
(Akku may unpack `tests/` and `site/` into a consumer's `.akku/src`, as long as nothing of them
is on the library path). ADR-0022's amendment of 2026-12-22 records the decisions; this records
what they rest on.

Akku here is 1.2.0 (`akku version`), built on this host by
`guix build akku --with-commit=akku=v1.2.0` from Guix's 1.1.0 recipe, as chez-http-server's
release records have it. It isn't on `PATH`; each run named it with `AKKU=`. Its sources cited
below are its `akku/lib/*.scm`.

## What Akku does with a package

- **It parses every Scheme source it scans, then drops some.** `find-artifacts*`
  (`repo-scanner.scm`) skips a name that starts with a dot or ends in `~`; the names `_darcs`,
  `Akku.lock` and `Akku.manifest`; a symbolic link inside the package; and each name
  `.akkuignore` lists. A listed name matches a file or a directory of exactly that name at any
  depth: `read-ignore-file` reads the package root's file, and the scan compares each basename
  with it. Every other file whose name is a Scheme source's is parsed: no extension, or `.sls`,
  `.sps`, `.ss`, `.scm`, `.sld`, `.sch` or `.sc`, with or without a Scheme's infix. The rest
  are only matched against the names of legal notices.
- **A dependency's tests go after the scan.** `install-project` (`install.scm`) drops a
  dependency's artifact when `artifact-for-test?` (`file-parser.scm`) holds: a path with a
  `test` or `tests` component, or a path whose part before its first dot ends in `-test`,
  `-tests` or `/test`, or starts with `test-`, as a root file or directory named `test-…` does.
  That is after every Scheme source was parsed.
- **Libraries are copied byte for byte.** A library that imports `(chezscheme)` lands as
  `NAME.chezscheme.sls`; a portable one under every Scheme's name for it, here
  `chez-sqlite3.sls` and a symbolic link to it, `chez-sqlite3/main.sls`. All 31 files that
  landed compared equal to their sources with `cmp`.
- **`.akku/list` names each entry's kind:** `r6rs-library`, `r7rs-library`, `r6rs-program`,
  `module`, `legal-notice-file`, `included-file`, `generic-file`, `artifact` (an R7RS program
  among them) or `unknown` (`install.scm`, `installed-type`). A program lands, in `.akku/bin`,
  only from a `bin`, `programs` or `demos` directory (`artifact-for-bin?`): with `examples/`
  not ignored, none of its five did. A legal notice is a root file whose name starts with
  `LICENSE`, `COPYING`, `COPYRIGHT`, `AUTHORS`, `CREDITS`, `NOTICE` or `THANKS`, or one under
  `LICENSES/` (`rx-legal-notice-filename`), and lands in `.akku/notices`, off the library path.
  Besides the libraries, `.akku/list` held Akku's own `akku/metadata.sls` and this package's
  `LICENSE`.
- **The whole archive is unpacked** into the consumer's `.akku/src/chez-sqlite3/`, `tests/` and
  `site/` with the rest, its regular files only, so not the ten symbolic links under
  `tests/fixtures` (`fetch.scm`, `extract-tarball`); `.akkuignore` decides only what is
  installed from there. The review of the first commit found it, from a cached archive.
- **`akku publish`** (`publish.scm`) writes the package record: `Akku.manifest`'s fields and a
  lock naming the https remote, the tag `v` plus the version, and the tag's commit. It shows the
  record and asks "Submit the files shown above? (y/N)". Then, with no further question, it
  signs the record with `gpg --sign --detach --no-armor`, run by `/bin/sh -c` with `PATH`,
  verifies the signature, exports the key of every `VALIDSIG` line with `export-minimal`, shows
  them with `gpg --show-keys`, and uploads the keys, the signature and the record to the
  archive's `packages/`. So the signers show only once the upload can't be stopped. gpg signs
  with its default key, and on this host that is the maintainer's personal key (chez-httparse's
  `.plans/lessons.md`); and it signs once for each local user, so a `local-user` line in
  `gpg.conf` adds a signer to a wrapper's `--local-user`, where a `default-key` line is
  overridden. In a scratch keyring with two test keys, a `local-user` line naming one and the
  wrapper's flag naming the other gave two `VALIDSIG` lines, one per key; with `default-key`
  instead, one, the flag's. It refuses a directory whose
  `.git` isn't a directory, so a git worktree, and a remote that isn't https, git or a GitHub or
  GitLab ssh URL ("Unrecognized remote"), so a clone of a local checkout.

## Why v0.1.1 can't be published

With no `.akkuignore`, the tree as v0.1.1 has it:

- **The install never ends.** `akku install` ran at full CPU for 5 min 36 s, with
  `tests/fixtures/seam/cannot-read-import/chez-sqlite3/private/m4.sls` open, before it was
  stopped by hand ([out/hang-stopped-by-hand.txt](out/hang-stopped-by-hand.txt)). That fixture's
  import is `#0=(only #0# x)`. The reader finishes the cycle; `parse-r6rs-import-spec`
  (`file-parser.scm`) parses an `only`'s import set again, here the form itself, without end.
  In a package of one library each, a cyclic datum in the library's body installed in under a
  second, and that `only` in its import was stopped by `timeout 20`. With the check's limit at
  30 s, it failed by name ([out/plant-no-akkuignore.txt](out/plant-no-akkuignore.txt)).
- **The site's libraries land.** With `tests` listed alone, the install finished and put the
  docs site's eight `(site …)` libraries on the consumer's library path
  ([out/plant-tests-only.txt](out/plant-tests-only.txt)).

Akku reads `.akkuignore` from the tag's archive, so neither can be fixed after the tag: 0.1.2,
with `.akkuignore`, is the first release to publish.

## The siblings

| Sibling | `.akkuignore` | `check-akku` | Matches Akku's names by |
|---|---|---|---|
| chez-cmark-gfm | `site` | `make`, and CI, with akku 1.1.0's tarball | folding `.chezscheme.sls` |
| chez-httparse | `site` | `make`, on the host | paths as they are |
| chez-libuv | `site build vendor` | `make`, on the host | folding `.chezscheme.sls` and a `main.sls` twin |
| chez-http-server | `.plans build examples site test tests vendor` | `make`, on the host | folding `.chezscheme.sls` and a `main.sls` twin |
| chez-websocket | ten names, `src` among them | none | — |
| chez-sodium, chez-curl | none | none | not published |

None hit a hang: no sibling's tests hold such an import. This check matches files by content
instead of folding names, so it doesn't follow Akku's naming rules, and a fixture that reuses
a library's name fails by its content.

## `make check-akku`

`tests/check-akku.sh`, from chez-httparse's `test/akku/check-akku.sh`. It installs the
archive of the tracked tree into a throwaway consumer, then fails unless:

0. the archive leaves out `.plans` and `AGENTS.md`, and holds `src/chez-sqlite3.sls`;
1. the package installs R6RS libraries and its license alone, by `.akku/list`; each library is
   a copy of a file under the archive's `src/`, and each of those lands, the site's libraries
   named first;
2. a program imports `(chez-sqlite3)` and queries a database in memory, with only the library
   path `.akku/bin/activate` sets: `CHEZSCHEMELIBDIRS`, `CHEZSCHEMELIBEXTS`, `R6RS_PATH` and
   `R7RS_PATH` are cleared first, since activate builds its path from the last two.

Its install has a limit, `AKKU_INSTALL_LIMIT`, 120 s by default, a whole number of seconds from
1 to 99999; it fails if `Akku.manifest` names a runtime dependency, since it installs none. On a
`HUP`, an `INT`, a `QUIT` or a `TERM`, it stops the install and its watchdog. The passing run
took 1 s. Each run's output is recorded with Akku's colour codes taken out.

Each clause watched failing, one plant at a time, each on the tree with `site` and `tests`
listed but the one it changes:

| Plant | Failed with | Run |
|---|---|---|
| No `.akkuignore` (limit 30 s) | "akku install ran past 30s and was stopped" | [out/plant-no-akkuignore.txt](out/plant-no-akkuignore.txt) |
| `tests` listed alone | "installs the docs site's libraries (site/io.sls …)" | [out/plant-tests-only.txt](out/plant-tests-only.txt) |
| `plant/extra.sls`, a library outside `src/` | "installs libraries that are no file of src/: plant/extra.sls" | [out/plant-extra.txt](out/plant-extra.txt) |
| `utf8.sls` listed | "does not install these files of src/: src/chez-sqlite3/private/utf8.sls" | [out/plant-missing.txt](out/plant-missing.txt) |
| `/.plans export-ignore` removed | "the package would ship .plans" | [out/plant-records.txt](out/plant-records.txt) |
| `CHEZ_SQLITE3_LIBRARY` a missing file | "consumer.sps failed with Akku's library path", the loader's refusal | [out/plant-consumer.txt](out/plant-consumer.txt) |
| `depends` on chez-srfi | "Akku.manifest names a runtime dependency (chez-srfi)" | [out/plant-depends.txt](out/plant-depends.txt) |
| `docs/planted.sld`, an R7RS library | "installs what is no R6RS library of src/ nor a legal notice: …planted.sld (r7rs-library)" | [out/plant-r7rs.txt](out/plant-r7rs.txt) |
| `examples/bin/sqlite-tool.sps`, a program | "…: .akku/bin/sqlite-tool.sps (r6rs-program)" | [out/plant-bin.txt](out/plant-bin.txt) |
| `(plant-undeclared)` imported, found by `R6RS_PATH` | "library (plant-undeclared) not found" | [out/plant-r6rs-path.txt](out/plant-r6rs-path.txt) |
| `AKKU_INSTALL_LIMIT=2m` | "AKKU_INSTALL_LIMIT is '2m'; give a whole number of seconds, from 1" | [out/plant-limit-word.txt](out/plant-limit-word.txt) |
| `AKKU_INSTALL_LIMIT=0` | the same | [out/plant-limit-zero.txt](out/plant-limit-zero.txt) |
| `AKKU_INSTALL_LIMIT=99999999999999999999` | "give at most 99999 seconds" | [out/plant-limit-long.txt](out/plant-limit-long.txt) |
| None | "src/'s 30 libraries and its legal notices installed and nothing else" | [out/pass.txt](out/pass.txt) |

The review of the first commit found the R7RS, program and `R6RS_PATH` plants passing; each
passed that commit's check here too ([out/plant-r7rs-before.txt](out/plant-r7rs-before.txt),
[out/plant-bin-before.txt](out/plant-bin-before.txt),
[out/plant-r6rs-path-before.txt](out/plant-r6rs-path-before.txt)). It also found that an
interrupt left the install running. With no `.akkuignore` and a 60 s limit, each run in a
session of its own with `SIGINT` at its default, as a terminal's foreground job has it:

- that commit's check, sent `INT` as a group: 4 s later its `akku` was still running, at 116%
  CPU, and was stopped by hand. `akku` itself ignores `SIGINT`, as a non-interactive shell's
  background command does;
- this check, sent `TERM` to its script, and in another run `INT` as a group: 4 s later
  nothing of either group was left.

The second review found `HUP` and `QUIT` untrapped. Under dash, Ubuntu's `sh`, put first on
`PATH` as `sh`:

- the first fix's check, sent `HUP` to its script: 4 s later its `akku` was still running, at
  129% CPU, with the watchdog, and its work directory was left in `/tmp`;
- this check, sent `HUP` to its script, and in another run `QUIT` as a group: 4 s later
  nothing of either group was left, and no work directory.

## Publishing 0.1.2

After 0.1.2's GitHub Release, each step asked for first:

1. `git clone https://github.com/Kiyomi-Computation-Systems/chez-sqlite3.git`, checked out at
   `v0.1.2`; `git tag -v v0.1.2` there, the release key's signature; and `make check-akku`.
2. A `gpg` wrapper first on `PATH` that adds `--local-user` with the release key, the key of the
   tags. Through it, as akku runs it, `sh -c 'gpg --sign --detach --no-armor "$F"'` signs a
   scratch file, and `gpg --status-fd 1 --verify` of that must give exactly one `VALIDSIG`
   line, whose last field, the primary key's fingerprint, is the release key's. Only then the
   next step.
3. `akku publish` in the clone, with the wrapper on `PATH`. Before answering its question, its
   record is read: the `(revision …)` must be the commit 0.1.2's close-out records for the tag,
   and the `(tag …)` `v0.1.2`.
4. `gpg --verify` of the `.sig` against the record: the release key, by fingerprint.
5. Once akkuscm.org lists chez-sqlite3 0.1.2, `akku install` from the index in a throwaway
   project, and the program of `check-akku`'s clause 2 run there.
6. Then the docs' Akku lines, in a PR of their own.

Steps 1 to 4 ran on 2026-12-23, and akkuscm.org queued the upload at 03:58 UTC
([the release](../release-0.1.2/README.md), The Akku publish). The default secret key on the
release's host is another key, not the release key, so the wrapper is what named the signer.
Steps 5 and 6 wait for the listing, which a daily routine checks.
