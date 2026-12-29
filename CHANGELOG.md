# Changelog

All notable changes to chez-sqlite3 are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project uses
[semantic versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- **The newest SQLite tested is 3.55.0,** where it was 3.54.1. The
  library's code is unchanged.
- **Docs:** from SQLite 3.55.0, a `-0.0` stored in a REAL column reads
  back as `-0.0`. Below 3.55.0 it reads back as `0.0`, and the reference
  said so for every version.

## [0.1.2] - 2026-12-22

Packaging for Akku, and files for contributors. The library is unchanged
from 0.1.0, and so are
[0.1.0's known limitations](https://github.com/Kiyomi-Computation-Systems/chez-sqlite3/blob/v0.1.0/CHANGELOG.md#known-limitations).

### Added

- **Contributing:** [CONTRIBUTING.md](CONTRIBUTING.md) and
  [SECURITY.md](SECURITY.md), which README.org links, and issue and
  pull-request templates for GitHub.
- **Akku:** an `.akkuignore`, so that once the package is on Akku's
  index, an install puts only `src/`'s libraries on a consumer's library
  path; and `make check-akku`, which installs it as a consumer would and
  checks what lands.

## [0.1.1] - 2026-11-22

Examples, and a page that shows them. The library is unchanged from
0.1.0, and so are
[0.1.0's known limitations](https://github.com/Kiyomi-Computation-Systems/chez-sqlite3/blob/v0.1.0/CHANGELOG.md#known-limitations).

### Added

- **Examples:** five programs in `examples/`, each shown in full, with
  what it prints, on [their page](docs/examples.md): basics,
  transactions and errors, prepared statements, a database file with
  its migrations, and SQLite's JSON functions.

### Changed

- **The quick start** says that git may warn, as it clones the tag,
  that the tag "is not a commit!", and that the clone is a detached
  HEAD: both are expected.

## [0.1.0] - 2026-11-20

The first release: SQLite for Chez Scheme, bound to SQLite's own C
library, which is found and loaded the first time a program needs it.
Nothing is built: put the clone's `src` on Chez's library path.

### Added

- **Connections:** `open-database` and `call-with-database`, with the
  open's options and a settings list, and `close-database!`, which
  finalizes the connection's statements first. A connection belongs to
  the thread that opened it, and `interrupt-database!` may be called
  from any thread. See the [quick start](docs/quickstart.md) and the
  [reference](docs/reference.md#connections).
- **Statements and values:** prepare, bind, step, read columns, reset,
  clear bindings and finalize, and `sql-null` for SQL's NULL
  ([Statements](docs/reference.md#statements),
  [Values](docs/reference.md#values)).
- **Conveniences:** `execute!`, `query`, `query-row` and `query-fold`,
  each through a statement cache per connection; `execute-script!`,
  uncached; the counters `changes`, `total-changes` and
  `last-insert-rowid`; and `in-transaction?`
  ([Conveniences and counters](docs/reference.md#conveniences-and-counters)).
- **Transactions:** `with-transaction`, nested as savepoints, rolled
  back on a raise ([Transactions](docs/reference.md#transactions)).
- **Extensions:** `load-extension!`, behind an opt-in at open
  ([Extensions](docs/reference.md#extensions)).
- **Settings:** eleven, set as a connection opens, among them the busy
  timeout, the journal mode, the statement cache's size, and four of
  `sqlite3_db_config`'s: `enable-load-extension`, `defensive`,
  `dqs-dml` and `dqs-ddl` ([Settings](docs/reference.md#settings)).
- **Finding SQLite:** a list of candidates for each system, or
  `CHEZ_SQLITE3_LIBRARY` to name one, and refusals that say what to do
  ([Finding SQLite](docs/finding-sqlite.md)).
- **Conditions:** one condition type for each kind of failure, with
  SQLite's code, message and SQL
  ([Conditions](docs/reference.md#conditions)).
- **The library:** SQLite's version, its compile options, and where it
  was loaded from ([The library](docs/reference.md#the-library)).

### Known limitations

- **The API may change** in any release before 1.0.
- **Platforms:** the suites have run on Linux on x86_64 and on macOS 26
  on arm64. Linux on arm64, macOS on amd64, and macOS 14 and 15 have
  not run them. Windows is not supported.
- **Older systems:** chez-sqlite3 refuses a SQLite below the floor in
  README.org's Requirements as `below-floor`, as an older macOS's may
  be. Name a newer one with `CHEZ_SQLITE3_LIBRARY`, or, on Linux,
  install one where discovery looks before the file it refused
  ([when it is refused](docs/finding-sqlite.md#when-a-library-is-refused),
  [who needs the override](docs/finding-sqlite.md#who-needs-the-override)).
  Ubuntu 24.04's own `chezscheme` package is too old as well: build
  Chez from its source, or use Guix's or Homebrew's
  ([what you need](docs/quickstart.md#what-you-need)).
- **What varies by library,** such as extension loading, defensive
  mode, full-text search and double-quoted words, is on
  [its page](docs/libraries.md).
- **Left out of this version:** anything SQLite calls back into Scheme,
  such as custom functions, aggregates, collations, hooks, authorizers
  and trace; and `sqlite3_config`, shared cache, the backup API,
  incremental blob I/O, sessions, serialize and unlock-notify.
- **Engines:** `call-with-database`, `call-with-statement`,
  `with-transaction`, `query-fold` and `execute-script!` don't survive
  an engine's preemption; each one's entry says what to use instead
  ([`call-with-database`](docs/reference.md#call-with-database),
  [`call-with-statement`](docs/reference.md#call-with-statement),
  [`with-transaction`](docs/reference.md#with-transaction),
  [`query-fold`](docs/reference.md#query-fold),
  [`execute-script!`](docs/reference.md#execute-script)).
- **Not prevented:** on a Mac, `DYLD_LIBRARY_PATH` can redirect the
  file an absolute path loads; `interrupt-database!` doesn't stop a
  busy wait; and `close-database!` is refused when something other
  than chez-sqlite3, such as an extension, left a statement, a blob or
  a backup open. By then full-text tables have lost their unsaved
  changes, so roll back, never commit
  ([`close-database!`](docs/reference.md#close-database)).
- **The tests run from a clone,** not from a release's archive, which
  is no git repository
  ([the quick start](docs/quickstart.md#running-the-tests)).

[Unreleased]: https://github.com/Kiyomi-Computation-Systems/chez-sqlite3/compare/v0.1.2...HEAD
[0.1.2]: https://github.com/Kiyomi-Computation-Systems/chez-sqlite3/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/Kiyomi-Computation-Systems/chez-sqlite3/compare/v0.1.0...v0.1.1
[0.1.0]: https://github.com/Kiyomi-Computation-Systems/chez-sqlite3/releases/tag/v0.1.0
