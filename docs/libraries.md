# What varies by library

chez-sqlite3 passes your SQL to the SQLite library that it loaded, so
some behaviour depends on that library. This page lists every difference
that was seen between the libraries that the tests ran on. On this page,
"the floor" means the oldest SQLite version that
[README.org's Requirements](../README.org) allows.

| Library | Ran on |
|---|---|
| Ubuntu 24.04's SQLite | Linux, x86_64 |
| SQLite built from source at the floor, with the default options | Linux, x86_64 |
| SQLite 3.54.1 built from source with FTS5: one build with extension loading, and one build without it | Linux, x86_64 |
| Guix's SQLite 3.53.1 | Linux, x86_64 |
| Apple's SQLite 3.51.0 | macOS 26, arm64 |
| Homebrew's SQLite 3.54.1 | macOS 26, arm64 |

## Extension loading

- **Apple's library cannot load extensions,** and the 3.54.1 build without
  extension loading cannot either. On these libraries, an open that asks
  for `(enable-load-extension . #t)` raises a condition for which
  `sqlite-extensions-unavailable?` is true, and no database is opened.
- **Ubuntu 24.04's library opens every connection with SQLite's own switch
  for extension loading already on.** The other tested libraries that can
  load extensions open a connection with the switch off. chez-sqlite3 does
  not depend on that switch. On every library, `load-extension!` refuses a
  connection that was not opened with `(enable-load-extension . #t)`.
- **The SQL function `load_extension()` is refused.** The statement
  raises a condition for which `sqlite-error?` is true, with the code
  `error`. Apple's library does not have this function, and every library
  that can load extensions refuses to run it.

## Defensive mode

Apple's library opens a connection with `defensive` on. The other tested
libraries open a connection with `defensive` off. When `defensive` is on,
SQL cannot write to the schema directly: `PRAGMA writable_schema = 1`
runs, but has no effect. To get the same behaviour on every library, give
the setting when you open the database: `(defensive . #t)` or
`(defensive . #f)`.

## Full-text search

SQLite built from source with no options does not include FTS5. The floor
build that the tests use is such a build. The libraries of Ubuntu 24.04,
Guix, Apple and Homebrew include FTS5, and so do both 3.54.1 builds.
Without FTS5, `create virtual table ... using fts5` can be
prepared. When that statement is stepped, it raises a condition for which
`sqlite-error?` is true, with the code `error`. So check for FTS5 first,
with [`sqlite-compile-option?`](reference.md#sqlite-compile-option).

## Double-quoted words

Every tested library opens a connection with `dqs-dml` and `dqs-ddl` on.
When these settings are off, a double-quoted word that is not the name of
a column is an error on every library. The statement fails when it is
prepared, with the code `error`. SQLite's message for this failure depends on the version.
So check the code in your program, not the message:

| Library | The message for `select "no_such_column"` |
|---|---|
| Ubuntu 24.04's library, and the floor build | `no such column: no_such_column` |
| The libraries of Guix, Apple and Homebrew, and the 3.54.1 builds | `no such column: "no_such_column" - should this be a string literal in single-quotes?` |

## Out of memory in a transaction

A statement that runs out of memory fails with the code `nomem`. After
that failure, the transaction may still be open, or SQLite may have ended
it. The result depends on the statement and on how the library was built,
not only on the library's version.

In the tests, an `insert ... select` ran out of memory. Homebrew's
library, which is built with `ENABLE_MEMORY_MANAGEMENT`, left the
transaction open. Guix's library, and SQLite built from source with the
default options, ended the transaction.

So after a `nomem`, call
[`in-transaction?`](reference.md#in-transaction). `with-transaction` makes
this check for you, and rolls back only a transaction that is still open.

## Threads

Apple's library is built with `THREADSAFE=2`, and the other tested
libraries are built with `THREADSAFE=1`. chez-sqlite3 opens every
connection with SQLite's lock on the connection, unless you give the
`no-mutex` option. So a connection has the lock on both kinds of library.

## On a Mac

- **If the first try fails, `load-extension!` tries again with `.dylib`
  added to the path.** On Linux, it adds `.so`.
- **The message of a failed load comes from the macOS loader,** and its
  wording differs from the Linux loader's message. The message can be
  long. SQLite keeps only the first part of the message: the length of the
  path plus 298 bytes.
- **`DYLD_LIBRARY_PATH` can make macOS load a different file** from the
  file that was requested. This applies to the SQLite library and to an
  extension: see
  [Finding SQLite](finding-sqlite.md#dyld_library_path-on-a-mac).

## Running the tests on Apple's library

Apple's library does not count SQLite's memory use, cannot load
extensions, and refuses `sqlite3_auto_extension`, a C function that some
tests call. So with Apple's library, `make test` reports which checks are
unavailable, such as the memory check and the out-of-memory tests, and
passes on the other checks.

With Homebrew's library, every check runs. Set the path of Homebrew's
header files too, because the tests compile C code with the first
`sqlite3.h` that the compiler finds:

```sh
export CHEZ_SQLITE3_LIBRARY=/opt/homebrew/opt/sqlite/lib/libsqlite3.dylib
export C_INCLUDE_PATH=/opt/homebrew/opt/sqlite/include
```
