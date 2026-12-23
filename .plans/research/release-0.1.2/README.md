# The release of 0.1.2

ADR-0022 decision 12's steps, as amended on 2026-12-22, and then the publish of 0.1.2 to Akku,
each run by the M3 session, the lead, on 2026-12-23 (UTC), the evening of 2026-12-22 in EST.
The M4 session was offline throughout, so PR #68 had no read-only check. `v0.1.2` is the signed
tag object `1ce614d` on `72c6ca8`, the squash of PR #68.

## Why a release

The maintainer asked on 2026-12-22 to "publish it to Akku". v0.1.1 can't be published, since
its tree has no `.akkuignore` ([the research](../akku/README.md)). PR #67 added one, and
`make check-akku`, so 0.1.2 is the first release to publish. The maintainer's "do the release"
asked for it.

## The PR

- **PR #68:**
  - `dbefac8` is the bump. It holds CHANGELOG.md's `[0.1.2]` entry, dated 2026-12-22, the
    branch's local day (ADR-0022 decision 11): an Added entry for the contributor files and one
    for Akku. It also puts `Akku.manifest` at 0.1.2, both clone lines at `--branch v0.1.2`, and
    the Mac steps ([mac.md](mac.md)).
  - `3f73adb` holds the review's fixes, and `fa1dc29` the bump's runs. CI passed in all seven
    jobs on `fa1dc29` (run 51212940573).
- **`test-manifest` watched failing,** each time by name:
  - with CHANGELOG.md bumped alone, the manifest's row failed
    ([tm-changelog-only.txt](out/tm-changelog-only.txt));
  - with the clone lines left at `v0.1.1`, the clone lines' row failed
    ([tm-no-clone.txt](out/tm-no-clone.txt));
  - with `[0.1.2]` written in the first release's form, `releases/tag/v0.1.2`, the entry's row
    failed ([tm-plant-ref.txt](out/tm-plant-ref.txt)).

  The whole bump passed 107 ([tm-all.txt](out/tm-all.txt)).
- **`make test`** passed 93 of 93 in the container on `3f73adb`, the code's last commit
  ([make-test.txt](out/make-test.txt), its `test:` lines). The file names no commit: the run
  began at 00:50:39 UTC, nine seconds after `3f73adb`'s commit, in the release branch's
  worktree, by the session's log. `make check-akku` passed on the host
  on `3f73adb`, with akku 1.2.0 ([check-akku.txt](out/check-akku.txt)).
- **The branch's first `make test` failed `test-manifest`,** 92 of 93. The plant script had
  been piped into `head`, which exited early, so the script died between its third plant and
  that plant's restore, and the plant was left in the tree. The plant was undone, the bump
  committed, and every run made again with its output sent to a file.
- **The lead's Opus review of `dbefac8`,** read-only, found no blocker or major. It found four
  minors, all fixed in `3f73adb`:
  - the entry read as if Akku installs worked before the index lists the package: it now says
    "once the package is on Akku's index";
  - the Mac's step 4 ran `make check-akku` whether akku was installed or not: it now runs only
    when `akku` is on `PATH`, and names `AKKU=` for one that isn't;
  - the Mac's reads now say that a run reaching its suites settles `check-help`'s `grep -o`
    on BSD grep, and that a Mac failure of `check-akku` goes to the ledger rather than holding
    the tag;
  - `check-akku.txt` named neither its commit nor its akku: it was rerun on `3f73adb`, naming
    both.

  Its two nits are taken too: the entry links CONTRIBUTING.md and SECURITY.md, and
  CONTRIBUTING.md names `tar` among `check-akku`'s needs. It also asked for the first
  `make test`'s failure to be explained, as above. The reviewer fetched chez-srfi from GitHub
  in its own clone, against its brief.

## The steps

| Step | What ran | Result |
|---|---|---|
| 1 | The release branch, CI | 7 of 7 on `fa1dc29` |
| 2 | The maintainer's Mac `make test` on `fa1dc29` | 93 of 93 with Apple's 3.51.0 and Homebrew's 3.54.1; `check-akku` passes ([outputs](out/mac/)) |
| 3 | The squash, `main`'s push run | `72c6ca8`, its tree `2bcb8f4…` the tested head's; 51230310754, 7 of 7 |
| 4 | Pages, the environment, the ruleset; the live check on loopback | as set; `v0.1.2`'s render exits 0, `main`'s exits 1 on links |
| 4a | `make check-akku` on the host, before the tag | passes on `72c6ca8` |
| 5 | The tag, signed and pushed alone | `git tag -v`: a good signature, key `…8EAC5130`, the only one; read back |
| 6 | The tag's Pages and CI runs | 51236598652, build and deploy; 51236598640, 7 of 7 |
| 7 | The live check at the site | exits 0; as `v0.1.3`, exits 1 on links and clone |
| 8 | The GitHub Release, 493954252 | draft, body byte-equal, published as the latest, read back |
| 9 | The archives, listed | the same 835 entries, no `.plans/` or `AGENTS.md` |
| 10 | README's clone line, verbatim; the first program | clones `72c6ca8`; prints `(#("bird" 2) #("cat" 4))` |

- **Step 2, the Mac** (macOS 26.7.1, [macos.txt](out/mac/macos.txt)):
  - [head.txt](out/mac/head.txt) names `fa1dc29`, the tested head, whose tree is the tag's.
  - Each run ended `test: ran 93, passed 93, failed 0, hung 0`. `test-docs` gave 191 and
    `test-manifest` 107 on each.
  - The P4 lines named SQLite 3.51.0 for Apple's library and 3.54.1 for Homebrew's, the
    versions README.org's Status names.
  - Apple's run named the same 140 rows unavailable as 0.1.1's, line for line. Homebrew's named
    none. Each run's counts and verdicts, its `# of` and `test:` lines, equal 0.1.1's. The rest
    differs only in timings, the P4 line's among them, and in the engine sweeps' and the
    interrupt race's counts, which vary from run to run.
  - Each run reached its suites, so `check-help` passed, its `grep -o` on the Mac's BSD grep.
  - `make check-akku` passed with the Mac's akku ([check-akku.txt](out/mac/check-akku.txt)),
    its first run on a Mac's `/bin/sh` and BSD tools. The file doesn't name the akku's version.
- **Step 3:** `main`'s push run is 51230310754. `memory-1` took 33 min 40 s on #68's run,
  38 min 4 s on `main`'s and 37 min 47 s on the tag's, all on one tree.
- **Step 4:**
  - Pages builds from workflows, over HTTPS. The `github-pages` environment holds one policy,
    `v*`, a tag rule. The ruleset "release tags" is active on `refs/tags/v*`, with the rules
    `update` and `deletion` and no bypass actor. It is the repository's only ruleset.
  - The renders are `SITE_REF=v0.1.2 make site` and `SITE_REF=main make site`, run in the
    container on `72c6ca8`. Each was served by `python3 -m http.server --bind 127.0.0.1`.
  - `live-check.sh` was given `v0.1.2` as its tag. It exited 0 against `v0.1.2`'s render
    ([live-loopback-v0.1.2.txt](out/live-loopback-v0.1.2.txt)), and 1 against `main`'s, on links
    alone ([live-loopback-main.txt](out/live-loopback-main.txt)).
  - The check as `v0.1.2` against the live 0.1.1 site, before the tag, exited 1 on links and
    clone ([live-site-before-tag.txt](out/live-site-before-tag.txt)). Its pages all answered
    200, and as `v0.1.1` it passed, a run whose output wasn't kept. That's step 7's watched
    failure.
- **Step 4a:** `make check-akku` with akku 1.2.0, in the main checkout at `72c6ca8`
  ([check-akku-main.txt](out/check-akku-main.txt)).
- **Step 5:**
  - The tag was absent locally and on `origin` first. It was signed by the release key, as the
    releases identity, at 22:19 EST on 2026-12-22, the entry's date. Both come from git's
    global configuration, by an include for the organization's repositories, not from the
    repository's own.
  - `git verify-tag --raw` gave one `VALIDSIG`, `CC2923E50902E936049B696B9EBA259B8EAC5130`.
  - `git ls-remote origin 'refs/tags/v0.1.2*'` listed `1ce614d` at `refs/tags/v0.1.2`, and
    `72c6ca8` at `refs/tags/v0.1.2^{}`, as `git rev-parse` does locally.
- **Step 7:** the check exited 0 at the site ([live-site.txt](out/live-site.txt)), and 1 given
  `v0.1.3`, on links and clone ([live-site-v0.1.3.txt](out/live-site-v0.1.3.txt)). The five
  pages and the stylesheet, fetched from the site, are each byte-equal to step 4's `v0.1.2`
  render ([live-pages.txt](out/live-pages.txt), fetched again for this record).
- **Step 8, chez-curl ADR-0042's recipe:**
  - **The notes:** chez-curl's `extract.py v0.1.2 0.1.2` gave
    [notes-v0.1.2.md](out/notes-v0.1.2.md), 639 bytes. That's the entry from its intro to its
    last bullet.
  - **The draft:** `gh release create v0.1.2 --verify-tag --draft`, titled with the tag
    message's subject, "chez-sqlite3 v0.1.2 — packaging for Akku".
  - **The checks:** 0.1.0's [check.py](../m5-release/check.py) found the body equal to the notes
    as a draft ([check-draft.txt](out/check-draft.txt)), and again once published with
    `--latest` ([check-published.txt](out/check-published.txt)).
  - **The links:** the published body, rendered ([body.html](out/body.html)), has three links:
    `blob/v0.1.0/CHANGELOG.md#known-limitations`, and the entry's two relative links, which
    GitHub rendered as `blob/v0.1.2/CONTRIBUTING.md` and `blob/v0.1.2/SECURITY.md`. Each
    answers 200.
- **Step 9:**
  - The listings: GitHub's tarball, from `gh api repos/…/tarball/v0.1.2`
    ([github-tarball.txt](out/github-tarball.txt)), and `git archive v0.1.2`
    ([git-archive.txt](out/git-archive.txt)).
  - The tarball lists 836: its first entry is its folder, `…-chez-sqlite3-1ce614d/`, and the
    other 835 are `git archive`'s, once that prefix is stripped. The Release page's route,
    `archive/refs/tags/v0.1.2.tar.gz`, lists the same 835 under `chez-sqlite3-0.1.2/`
    ([archive-route.txt](out/archive-route.txt)).
  - That's 0.1.1's 827 and eight more, and none removed: `.akkuignore`, `.github/`'s templates
    (four entries), CONTRIBUTING.md, SECURITY.md and `tests/check-akku.sh`.
  - Neither holds `.plans/` or AGENTS.md. `vendor/chez-srfi/` is the last entry, with nothing
    under it. The tag's `Akku.manifest` names 0.1.2.
  - The watched failure is 0.1.0's, run again:
    `git archive d23cfc5 | tar -t | grep -c -E '^(\.plans/.|AGENTS\.md$)'` gives 879.
- **Step 10:**
  - README.org's clone line ran verbatim on the host, with git 2.55.0
    ([clone.txt](out/clone.txt)). It printed git's "is not a commit!" warning and cloned a
    detached HEAD at `72c6ca8`, as the quick start says it will.
  - In the clone, with the host's Chez 10.4.0, the quick start's first program, taken from the
    clone's `docs/quickstart.md`, printed `(#("bird" 2) #("cat" 4))`. `examples/basics.sps`
    printed its page's first text block, byte for byte. Neither wrote anything on stderr
    ([first-program.txt](out/first-program.txt)).

## The Akku publish

The maintainer's "after CI is green and you publish the release, go ahead and publish to Akku",
by the steps in [the research](../akku/README.md), Publishing 0.1.2.

**The order differed from the plan's.** The plan puts every step after the Release. Steps 1
and 2, the dry run and the script's two watched runs ran from 03:25 to 03:30 UTC, while the
tag's CI ran: before it went green, at 03:57:54, and before the Release was published, at
03:58:21. None of them could upload: the dry run answered `n`, and the watched runs signed
through a gpg that refuses. The upload came after both, its signature made at 03:58:47,
just after the signer's proof was run again.

1. **The clone** ([publish-clone.txt](out/publish-clone.txt)): `git clone` of the public URL,
   checked out at `v0.1.2`, is `72c6ca8`. Its `origin` is the `https` URL, and it holds the tags
   `v0.1.0` to `v0.1.2`. The tag's signature is good, one `VALIDSIG`, the release key's.
   `make check-akku` passed there ([publish-check-akku.txt](out/publish-check-akku.txt)), and
   left the clone clean. Its output is the main checkout's, line for line, since the check
   names no directory.
2. **The signer** ([signer-proof.txt](out/signer-proof.txt)):
   - The wrapper adds `--local-user` with the release key. Through it, `sh -c` signed a scratch
     file, and its verify gave exactly one `VALIDSIG`, whose last field is the release key's.
     The proof ran again just before the publish, with the same result.
   - The control, the same signing without the wrapper, failed: gpg's default secret key is
     the first in the keyring, another key, and gpg couldn't ask for its passphrase, having no
     terminal. A bare `akku publish` would have tried that key, and akku uploads the key of
     every signature it makes.
   - The key akku would attach, exported as akku exports it, holds the release key alone, with
     one uid, the releases identity.
3. **The record:**
   - A dry run, answering `n`, wrote the record and stopped at akku's question
     ([publish-dry-run.txt](out/publish-dry-run.txt), its backtrace cut). The record names the
     `https` URL, `(tag "v0.1.2")` and `(revision "72c6ca8eaf25a58ee72c9733d37e33a403d31b43")`.
     Nothing was signed.
   - The publish ran from a script, [akku-publish.sh](out/akku-publish.sh), that answers `y`
     only if akku's record is byte-equal to the dry run's and names the tag and its revision.
     That's the plan's step 3 made a check: the plan reads the record by eye.
   - The script was watched both ways, with a gpg that refuses first on `PATH`: given a wrong
     reference it answered `n` ([publish-gate-n.txt](out/publish-gate-n.txt)); given the right
     one it answered `y`, and akku stopped at its signing, with no upload
     ([publish-gate-y.txt](out/publish-gate-y.txt)).
   - The publish answered `y`. akku signed, and akkuscm.org queued the key, the signature and
     the record ([publish.txt](out/publish.txt)), at 03:58 UTC on 2026-12-23.
4. **The upload checked:** the record is byte-equal to the dry run's; the `.sig` verifies
   against it with one `VALIDSIG`, the release key's; and the `.key` holds the release key
   alone, byte-equal to step 2's export. The three files are in
   [out/akku-upload/](out/akku-upload/).
5. **The listing:** at 03:59 UTC akkuscm.org's page for chez-sqlite3 answered 404, and its
   index held no entry, where chez-cmark-gfm's page answered 200 and the index held its entry.
   A daily routine, "chez-sqlite3: Akku listing check", fetches those two pages and the index
   each day at 14:07 UTC, and notifies the maintainer only on a listing or a failure to reach
   the site.
   - Its first run, started by hand in the Default cloud environment, couldn't reach
     akkuscm.org, whose host that environment's network refuses, and said so by its control.
   - The maintainer chose "Move it to the bridge now", which runs it on the release's host.
     Its run there, started by hand at 11:04 UTC, reached the site and answered "not yet", as
     the host's own fetches did then.

The install from the index, and the docs' Akku lines, wait for the listing (steps 5 and 6 of
the research).
