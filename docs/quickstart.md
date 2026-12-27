# Quick start

Install chez-sqlite3, from a clone or with Akku, and run a first query.

## What you need

- Chez Scheme, built with threads.
- SQLite's library, `libsqlite3`.

[README.org's Requirements](../README.org) lists the versions. A program
needs nothing else: no compiler, and no build step.

The `chezscheme` package of Ubuntu 24.04 is version 9.5.8, which is too
old. Build Chez from [its source](https://github.com/cisco/ChezScheme), or
install Chez with Guix or Homebrew.

## Get it

```sh
git clone --branch v0.1.2 https://github.com/Kiyomi-Computation-Systems/chez-sqlite3.git
```

Git may print a warning that the tag "is not a commit!", and a message
that you are in a "detached HEAD" state. Both are normal for a release
tag. The clone contains the release.

There is nothing to build. chez-sqlite3 is Scheme source code, and it
loads SQLite's library when your program runs. The `src/` directory
contains the library that you import, `(chez-sqlite3)`.

## Put it on the library path

Add `src` to Chez's library path, and run your program:

```sh
scheme --libdirs chez-sqlite3/src --program app.sps
```

Homebrew installs Chez with the name `chez`. On a Mac with Homebrew's
Chez, type `chez` where these pages show `scheme`.

## Or install it with Akku

chez-sqlite3 is on [Akku's index](https://akkuscm.org/packages/chez-sqlite3/).
If you have the [`akku`](https://akkuscm.org/) command, you do not need
the clone. Run these commands in your project's directory:

```sh
akku update
akku install chez-sqlite3
. .akku/bin/activate
scheme --program app.sps
```

- `akku update` downloads the index.
- `akku install` adds chez-sqlite3 to your `Akku.manifest`, and puts the
  library in `.akku/lib`. If you have no `Akku.manifest`, Akku creates one.
- `. .akku/bin/activate` adds `.akku/lib` to Chez's library path, for the
  current shell only. Run this command again in each new shell.

Akku installs only the library. The examples and the tests are in the
clone.

## A first program

Save this program as `app.sps`. If you cloned the repository, save it in
the directory that contains the `chez-sqlite3` directory. If you use
Akku, save it in your project's directory.

```scheme
(import (rnrs) (chez-sqlite3))

(write
 (call-with-database ":memory:"
   (lambda (db)
     (execute! db "create table pets (name text, legs integer)")
     (execute! db "insert into pets values (?, ?)" "cat" 4)
     (execute! db "insert into pets values (?, ?)" "bird" 2)
     (query db "select name, legs from pets order by legs"))))
(newline)
```

Run the program with the clone's command, or with the Akku commands,
above. It prints:

```text
(#("bird" 2) #("cat" 4))
```

- `call-with-database` opens the database, calls your procedure with the
  connection, and closes the connection afterwards. Here the database is
  in memory.
- `execute!` runs SQL. The values after the SQL are bound to its `?`
  marks, in order.
- `query` returns every row. Each row is a vector of values.

Many examples on these pages omit the `import` and the `write`. When the
last line of a block starts with `;; =>`, the block is the body of a
program. The tests run that program, and the `;; =>` line shows the value
that the body returns. This block is the same query:

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (execute! db "create table pets (name text, legs integer)")
    (execute! db "insert into pets values (?, ?)" "cat" 4)
    (execute! db "insert into pets values (?, ?)" "bird" 2)
    (query db "select name, legs from pets order by legs")))
;; => (#("bird" 2) #("cat" 4))
```

## On a Mac

- **On macOS 26, chez-sqlite3 finds Apple's library automatically:**
  `/usr/lib/libsqlite3.dylib`. On an older macOS, Apple's library may be
  too old. chez-sqlite3 then refuses it, with the reason `below-floor`.
  In that case, use Homebrew's library, as
  [Who needs the override](finding-sqlite.md#who-needs-the-override)
  describes.
- **chez-sqlite3 does not find Homebrew's SQLite.** Set
  `CHEZ_SQLITE3_LIBRARY` to the library's absolute path. On an arm64 Mac,
  the path is:

  ```sh
  export CHEZ_SQLITE3_LIBRARY=/opt/homebrew/opt/sqlite/lib/libsqlite3.dylib
  ```

- **Apple's library cannot load extensions.** An open that asks for
  extension loading raises a condition for which
  `sqlite-extensions-unavailable?` is true. To load
  [extensions](reference.md#extensions), use a different library, such as
  Homebrew's library.

## Which SQLite did it load?

This program prints which library it loaded, or why it refused a library:

```scheme
(import (rnrs) (rnrs eval) (chez-sqlite3))

(write
 (guard (e ((sqlite-library-unavailable? e)
            (list 'refused
                  (sqlite-library-unavailable-reason e)
                  (sqlite-library-unavailable-path e))))
   (eval '(list (sqlite-version) (sqlite-library-path) (sqlite-library-source))
         (environment '(rnrs) '(chez-sqlite3)))))
(newline)
```

- **Loaded:** the program prints the version, the path, and the source of
  the path. The source is `override` when the path came from
  `CHEZ_SQLITE3_LIBRARY`. Otherwise the source is the place where the
  library was found, such as `system` or `macos-system`.
- **Refused:** the program prints `refused`, the reason (such as
  `not-found` or `below-floor`), and the path. The path is `#f` when no
  path was chosen.
  [Finding SQLite](finding-sqlite.md#when-a-library-is-refused) explains
  each reason.

Almost every procedure of chez-sqlite3 loads SQLite. When a program uses
one of these procedures directly, outside `eval`, the program loads SQLite
when it starts, before any `guard` is active. For this reason, this
program uses those procedures only inside `eval`, and the `eval` runs
inside the `guard`. The predicates and accessors of the conditions do not
load SQLite ([The library](reference.md#the-library)).

## Running the tests

Run the tests from a clone, not from a release archive. The tests need a
git submodule at a fixed commit, which git downloads once, and a release
archive is not a git repository. The tests also need the tools that
[README.org's Requirements](../README.org) lists. Run these commands in
the directory that contains the `chez-sqlite3` directory:

```sh
cd chez-sqlite3
git submodule update --init --recursive
make test
```

The tests compile C code with the first `sqlite3.h` that the compiler
finds. Nothing checks that this header belongs to the library that is
loaded. Set `C_INCLUDE_PATH` to the directory of the library's `sqlite3.h`
in two cases:

- the compiler cannot find the header;
- you test a different SQLite, which you choose with
  `CHEZ_SQLITE3_LIBRARY`.

`make help` lists every target.

## Next

- [Examples](examples.md): five complete programs for common tasks.
- [Finding SQLite](finding-sqlite.md): which SQLite library is loaded, and
  how to choose a different one.
- [What varies by library](libraries.md): the differences between the
  SQLite libraries that the tests ran on.
- [API reference](reference.md): every name that `(chez-sqlite3)` exports.
