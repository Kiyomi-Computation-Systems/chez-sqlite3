# API reference

This page has one entry for every name that `(chez-sqlite3)` exports.
Import the library with `(import (chez-sqlite3))`.

- [Connections](#connections)
- [Extensions](#extensions)
- [Conveniences and counters](#conveniences-and-counters)
- [Transactions](#transactions)
- [Statements](#statements)
- [Values](#values)
- [The library](#the-library)
- [Conditions](#conditions)

Types are written in the style of Typed Racket:

- `(U a b)` is a value of either type;
- `a -> b` is a procedure;
- `A ...` is any number of values;
- `(Listof a)` is a list;
- `#f` is false.

The type names have these meanings:

```text
Database               a connection, made by open-database
Statement              a prepared statement, made by prepare-statement
Void                   no useful value
Integer                an exact integer
Natural                an exact integer, 0 or more
Positive-Integer       an exact integer, 1 or more
Value                  an exact integer, a flonum, a string, a bytevector or sql-null
Row                    a vector of a row's values, in column order
Mode                   one of 'deferred, 'immediate and 'exclusive
SqlNull                the one value sql-null
Bytevector             a bytevector
SqliteError            a condition for which sqlite-error? is true
SqliteLibraryUnavailable  a condition for which sqlite-library-unavailable? is true
SqliteWrongThread      a condition for which sqlite-wrong-thread? is true
SqliteInvalidText      a condition for which sqlite-invalid-text? is true
SqliteSettingMismatch  a condition for which sqlite-setting-mismatch? is true
Settings               a list of pairs, each a setting's name and its value
```

When the last line of a code block starts with `;; =>`, the tests run the
block, and that line shows the value that the block returns.

## Connections

A connection belongs to the thread that opened it. If any other thread
uses the connection, the call raises a wrong-thread condition. There is
one exception: any thread may interrupt a connection. A connection is not
closed automatically: close it yourself, or open it with
`call-with-database`, which closes it.

### `open-database`

```text
open-database : String (U Symbol Settings) ... -> Database
```

Opens the database file that the string names, and returns the
connection. Each symbol after the name is an option. Give each option at
most once, in any order. One of these arguments may be a list instead of a
symbol: the [settings](#settings).

| Option | What it does |
|---|---|
| `read-only` | Opens for reading only. |
| `read-write` | Opens for reading and writing. The file must exist. |
| `create` | Opens for reading and writing, and creates the file if it is missing. |
| `uri` | Treats the name as a URI. |
| `memory` | Opens a database in memory. |
| `no-follow` | Refuses a name that is a symbolic link. |
| `no-mutex` | Opens the connection without SQLite's lock. As with every connection, only one thread may use it. |

`read-only`, `read-write` and `create` are the mode options. If you give
no mode option, the database is opened with `read-write` and `create`.
`read-write` without `create` does not create the file. You cannot give
`read-only` together with `read-write` or `create`.

These mistakes are assertion violations, and nothing is opened:

- an option that is not in the table;
- an option given twice;
- `read-only` together with `read-write` or `create`;
- a name that is not a string, or a name that contains U+0000.

A name that starts with `file:` is a URI, so it needs the `uri` option.
Without `uri`, the name is refused. To open a file whose real name is
`file:x.db`, write `./file:x.db`.

```scheme run
(guard (e ((assertion-violation? e) 'refused))
  (open-database "file:x.db"))
;; => refused
```

```scheme
(open-database "app.db")                          ; read-write, creating
(open-database "app.db" 'read-only)
(open-database "file:app.db?mode=ro" 'uri 'read-only)
(open-database "./file:x.db")                     ; a file named file:x.db
```

When SQLite cannot open the file, `open-database` raises a condition for
which `sqlite-error?` is true, and nothing is left open.

```scheme run
(guard (e ((sqlite-error? e) (sqlite-error-code e)))
  (open-database "/no/such/directory/app.db" 'read-only))
;; => cantopen
```

Each call opens the database one time, and applies each setting one time.
A program can re-enter a call that has already begun: through a
continuation, through a timer's handler, or by resuming an engine a second
time. A re-entry does nothing to the connection. A re-entry before the
call's last step raises a condition for which `sqlite-closed?` is true. A
re-entry after the last step ends the call again, in the same way that it
ended the first time. A
continuation that was captured before the call began starts a new call.

#### Settings

A settings list configures the connection while it opens. The list holds
pairs of a setting's name and its value. Give each name at most once, in
any order. `'()` applies no setting.

```scheme
(open-database "app.db" '((journal-mode . wal) (busy-timeout . 5000)))
(open-database "app.db" 'read-only '((busy-timeout . 250)))
```

| Setting | Values | What it sets |
|---|---|---|
| `busy-timeout` | an exact integer, 0 to 2147483647 | The number of milliseconds to wait for another connection's lock before the call raises busy. |
| `foreign-keys` | `#t` or `#f` | Whether foreign keys are enforced. |
| `journal-mode` | `delete`, `truncate`, `persist` or `wal` | How the file keeps its journal. `wal` is saved in the file. |
| `synchronous` | `off`, `normal`, `full` or `extra` | How carefully SQLite waits for a write to reach the disk. |
| `temp-store` | `default`, `file` or `memory` | Where temporary tables and indexes are kept. |
| `trusted-schema` | `#t` or `#f` | Whether the SQL inside the schema, including its views and triggers, may use any function. |
| `statement-cache` | an exact integer, 0 to 1024 | The number of statements that the conveniences keep for reuse. The default is 32, and 0 keeps none. This setting is not passed to SQLite. |
| `enable-load-extension` | `#t` or `#f` | `#t` allows the connection to load SQLite extensions. `#f` is the same as omitting the setting. |
| `defensive` | `#t` or `#f` | SQLite's defensive mode: SQL cannot corrupt the file, for example by writing to the schema directly. |
| `dqs-dml` | `#t` or `#f` | Whether a double-quoted word that is not the name of a column is a string, in `select`, `insert`, `update` and `delete`. |
| `dqs-ddl` | `#t` or `#f` | The same, in `create table`, `create index` and the other schema statements. |

These mistakes are assertion violations, and nothing is opened:

- a name that is not in the table;
- a name given twice;
- a value that is not in the name's row;
- a list that is not a list of such pairs;
- a second list.

SQLite itself would ignore a wrong name, and would silently change a wrong
value. So chez-sqlite3 checks the list first.

`busy-timeout` is applied first, wherever it is in the list. The other
settings are then applied in the order of the list. After each setting is
applied, chez-sqlite3 reads its value back. If SQLite kept a different
value, the open raises a condition for which `sqlite-setting-mismatch?` is
true. Two cases are always a mismatch:

- Any `journal-mode` on an in-memory database: `":memory:"`, or a database
  opened with `memory`. The journal of such a database is kept in memory,
  so every value reads back as `memory`.
- `wal` on a temporary database, `""`. It reads back as `delete`.

```scheme run
(guard (e ((sqlite-setting-mismatch? e)
           (list (sqlite-setting-mismatch-setting e)
                 (sqlite-setting-mismatch-expected e)
                 (sqlite-setting-mismatch-actual e))))
  (open-database ":memory:" '((journal-mode . wal))))
;; => (journal-mode wal memory)
```

When a setting fails, or reads back with a different value, the connection
is closed, and then the condition is raised. chez-sqlite3 applies only the
settings in the list. For example, without `busy-timeout`, a lock that
another connection holds raises busy immediately.

The last four settings of the table are each applied with one C call, not
with SQL. The value is read back from the result of that call. If the list
omits one of these settings, the connection starts in this state:

| Setting | Default |
|---|---|
| `defensive` | off in most libraries; on in Apple's library |
| `dqs-dml`, `dqs-ddl` | on in every tested library |
| `enable-load-extension` | not allowed: `load-extension!` refuses, whatever the state of the library's own switch |

So a program that needs the same behaviour on every library must include
the setting.

With `defensive` on, `PRAGMA writable_schema = 1` runs, but has no effect:

```scheme run
(call-with-database ":memory:" '((defensive . #t))
  (lambda (db)
    (execute! db "PRAGMA writable_schema = 1")
    (query-row db "PRAGMA writable_schema")))
;; => #(0)
```

With `dqs-dml` or `dqs-ddl` off, a double-quoted word that is not the name
of a column fails when the statement is prepared, with the code `error`.
SQLite's message for this failure depends on the version. With the setting
on, the word is a string:

```scheme run
(list (call-with-database ":memory:" '((dqs-dml . #t))
        (lambda (db) (query db "select \"x\"")))
      (call-with-database ":memory:" '((dqs-dml . #f))
        (lambda (db)
          (guard (e ((sqlite-error? e) (sqlite-error-code e)))
            (query db "select \"x\"")))))
;; => ((#("x")) error)
```

A library that was built without extension loading, such as Apple's
library, refuses `(enable-load-extension . #t)` before anything is opened.
The open raises a condition for which `sqlite-extensions-unavailable?` is
true. Mistakes in the list itself are reported first.

```scheme
(guard (e ((sqlite-extensions-unavailable? e) 'no-extension-loading))
  (open-database "app.db" '((enable-load-extension . #t))))
;; on Apple's library: no-extension-loading
```

When another connection is using the same file, some settings wait for
that connection's lock. They wait up to `busy-timeout`, and then raise
busy. If the other connection releases the lock during the wait, the open
continues. In two cases the setting raises busy immediately, with any
timeout:

| The other connection | Waits | Raises busy immediately |
|---|---|---|
| is reading | `(journal-mode . wal)` | |
| is in `begin immediate`, or in `begin` and has written | | `(journal-mode . wal)` |
| is in `begin exclusive` | `journal-mode`, `synchronous` | |
| has read a WAL file, even if it is idle now | | `journal-mode` with any value except `wal` |

The first three rows apply to a file in the default journal mode. Every
other setting runs without waiting. On a file that is already in WAL mode,
`(journal-mode . wal)` runs without waiting, whatever the other
connections are doing. So every connection to that file can use this
setting. There is one exception: a connection that has set `locking_mode`
to `exclusive`. While that connection holds the file, no other connection
can read the file.

### `close-database!`

```text
close-database! : Database -> Void
```

Closes the connection. A second close does nothing. After a close, every
other procedure that uses the connection, except `interrupt-database!`,
raises a condition for which `sqlite-closed?` is true. A close from
another thread raises a wrong-thread condition, whether the connection is
closed or open.

A close first finalizes the connection's live statements, starting with
the oldest. If a finalize fails, the connection is still closed, and the
first failure is raised after the close.

A close is refused in one case only: code other than chez-sqlite3 left
work open on the connection. That work is a statement, a blob or a backup.
It comes from a bug, or from foreign code such as an extension. After a
refused close, the connection stays open. chez-sqlite3 has already
finalized its own statements and emptied its statement cache.

At that point, SQLite has also discarded the changes that full-text tables
(FTS3, FTS4 and FTS5) had not saved. Ordinary tables and RTREE tables keep
their changes. So roll back an open transaction, and never commit it. If
you commit it, or if a write that was still running commits it, the
full-text index no longer matches the rows of its table. For an ordinary
full-text table `t`, the table's rebuild command,
`insert into t(t) values ('rebuild')`, repaired such an index in our
tests.

```scheme run
(let ((db (open-database ":memory:")))
  (close-database! db)
  (close-database! db)
  (database? db))
;; => #t
```

### `call-with-database`

```text
call-with-database : String (U Symbol Settings) ... (Database -> A ...) -> A ...
```

Opens a database in the same way as `open-database`, with the same options
and [settings](#settings). The procedure is the last argument.
`call-with-database` calls the procedure with the connection, and returns
the values that the procedure returns.

When a setting fails, the connection is closed, the setting's condition is
raised, and the procedure is never called.

The connection is closed when the procedure returns, when it raises, and
when control leaves it through a continuation. The
connection's live statements are finalized in the same way as by
`close-database!`. Whatever the procedure raises reaches the caller
unchanged. After a normal return, the close can still raise its own
failure, for example a commit that was lost. In that case,
`call-with-database` returns no values.

`call-with-database` refuses the same arguments as `open-database`. A name
that is not a string or that contains U+0000, a bad option, and a bad
settings list are assertion violations, and nothing is opened.

```scheme run
(call-with-database ":memory:" (lambda (db) (database? db)))
;; => #t
```

```scheme run
(call-with-database ":memory:" '((foreign-keys . #t) (busy-timeout . 250))
  (lambda (db) (query-row db "pragma foreign_keys")))
;; => #(1)
```

```scheme run
(guard (e ((symbol? e) e))
  (call-with-database ":memory:" (lambda (db) (raise 'boom))))
;; => boom
```

`call-with-database` does not work across an engine's preemption. When an
engine runs out of fuel, control leaves the procedure, and the connection
is closed while the procedure is still using it. That close can fail, for
example when an extension has left a statement open on the connection.
Then the engine is lost: the engine's caller gets Chez's own assertion
violation, "no engine active", and the connection stays open. If you use
engines, call `open-database`, and close the connection yourself.

Each call opens the database one time and applies each setting one time,
like `open-database`. A re-entry into the open or into the settings raises
a condition for which `sqlite-closed?` is true, and the connection is
closed when control leaves the call. A re-entry after the open and the
settings calls the procedure again.

### `database?`

```text
database? : Any -> Boolean
```

Returns whether the value is a connection, open or closed.

```scheme run
(list (database? 'x) (call-with-database ":memory:" database?))
;; => (#f #t)
```

### `interrupt-database!`

```text
interrupt-database! : Database -> Void
```

Asks SQLite to stop the work that the connection is running. Any thread
may call it: this is how another thread stops a long query. The procedure
whose statement was stopped raises a condition for which
`sqlite-interrupt?` is true.

What an interrupt stops, and what it does not stop:

- **A running step or prepare** stops immediately.
- **A wait for another connection's lock** does not stop. The wait ends
  only when the `busy-timeout` ends, or when the other connection releases
  its lock. So do not set a timeout longer than you can wait.
- **A statement that is at a row** counts as running. The interrupt stays
  active until that statement is reset or finalized. Until then, every new
  statement on the connection fails with the interrupt, including `commit`
  and `rollback`.
- **An interrupt that arrives while nothing is running** is lost, and the
  next statement runs normally.
- **An interrupted write** ends its transaction. An interrupted `select`
  does not.
- **While `with-transaction` rolls back,** an interrupt does nothing, so
  the rollback runs. If an interrupt stops the `commit` of
  `with-transaction`, the transaction is rolled back. A statement that is
  at a row still stops the rollback, as described above.

An interrupt can arrive between two statements and be lost. So a watchdog
calls `interrupt-database!` repeatedly until the work has stopped:

```scheme
;; on the watchdog's thread, until the owner says it is done
(let loop ()
  (unless (done?)
    (interrupt-database! db)
    (sleep (make-time 'time-duration 1000000 0))
    (loop)))
```

On a connection that is closed or closing, `interrupt-database!` does
nothing.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (let ((st (prepare-statement db "select 1")))
      (step! st)
      (interrupt-database! db)
      (let ((stopped (guard (e ((sqlite-interrupt? e) 'interrupted))
                       (query-row db "select 2"))))
        (reset! st)
        (list stopped (query-row db "select 2"))))))
;; => (interrupted #(2))
```

```scheme run
(let ((db (open-database ":memory:")))
  (close-database! db)
  (interrupt-database! db)
  'nothing-happened)
;; => nothing-happened
```

## Extensions

An extension is a shared library of C code that adds functions, virtual
tables and other features to SQLite. Loading an extension takes two steps.
First open the connection with `(enable-load-extension . #t)`. Then give
the absolute path of the file to `load-extension!`.

```scheme
(define db (open-database "app.db" '((enable-load-extension . #t))))
(load-extension! db "/opt/app/lib/ext.so")
```

Without the setting, `load-extension!` refuses before anything is loaded,
and its message tells you to add `(enable-load-extension . #t)`:

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (guard (e ((assertion-violation? e) (condition-irritants e)))
      (load-extension! db "/opt/app/lib/ext.so"))))
;; => (extension-loading-not-enabled)
```

So no extension is loaded on a connection that did not ask for extension
loading, whatever the state of the library's own switch. chez-sqlite3 also
never turns on the SQL function `load_extension()`. Only the C code of an
extension could turn it on.

### `load-extension!`

```text
load-extension! : (case-> (Database String -> Void) (Database String String -> Void))
```

Loads the extension at the path into the connection. The connection must
have been opened with `(enable-load-extension . #t)`. Call
`load-extension!` on the connection's own thread, like every procedure
except `interrupt-database!`.

The path must be absolute. A relative path, a file name with no directory,
and `""` are assertion violations. With such a path, the working directory
or the loader's own search would choose the file. SQLite tries the path as given.
If that fails, it tries the path with `.so` added, or `.dylib` on a Mac.
So `/opt/app/lib/ext` loads `/opt/app/lib/ext.so`.

On Linux, the loader uses an absolute path unchanged. On a Mac, it may
not. When `DYLD_LIBRARY_PATH` is set, the macOS loader first searches the
directories of `DYLD_LIBRARY_PATH` for a file with the same name, and
loads that file instead. It does the same for the SQLite library itself
([Which SQLite](#which-sqlite)).

The second form takes the name of the extension's entry point, the C function
that sets the extension up. Without an entry point, SQLite tries
`sqlite3_extension_init`. Then it tries a name that it builds from the
file's name: `sqlite3_`, then the letters of the file's name after any
leading `lib` and before the first dot, in lower case, then `_init`. For
`/opt/app/lib/libgeo.so`, that name is `sqlite3_geo_init`.

```scheme
(load-extension! db "/opt/app/lib/geo.so" "geo_setup")
```

A failure raises a condition for which `sqlite-error?` is true. Its code
is the code that SQLite returned: `error` for a file that SQLite cannot
load or set up, and `nomem` when memory runs out. Its message is SQLite's
own message, and it differs between Linux and a Mac. When the file cannot
be opened, the message contains the last path that was tried, which has
the suffix added.

When the extension's setup fails, the message starts with SQLite's "error
during initialization: ". The rest of the message depends on how the setup
failed:

- The setup gives its reason in its own message. That message is always
  quoted after the prefix.
- The setup fails because one of its own calls failed. Then the reason is
  on the connection, and it is added to the message only when the failed
  call changed the connection's error code. So when the connection already
  had that code before the load, the message is SQLite's text alone. The
  connection can already have that code because an earlier call failed
  with the same code. For example, a load fails while a statement is at a
  row, and a second load then fails in the same way.

What a load does to the connection:

- Each load runs the extension's setup again. The features that the setup
  adds belong to this connection only.
- The extension stays loaded until the connection closes, and the close
  unloads it. The exception is an extension whose setup asks to stay
  loaded for the life of the process.
- A load can replace functions that an earlier load added. Such a load
  fails while a statement of the connection is at a row. When no statement
  is at a row, the load succeeds, and statements that were prepared before
  it are prepared again at their next step.
- If the extension leaves a statement, a blob or a backup open,
  `close-database!` refuses. The extension must finish that work.

An extension is C code that runs in your process, so load only files that
you trust. On a Mac, `DYLD_LIBRARY_PATH` must also contain only
directories that you trust, or be unset. A library that was built without
extension loading, such as Apple's library, refuses the setting when the
database is opened. The open raises a condition for which
`sqlite-extensions-unavailable?` is true.

## Conveniences and counters

The conveniences run SQL for you. Each convenience prepares the statement,
binds your values, steps the statement, reads the result that you asked
for, and finishes the statement before it returns or raises. Most programs
need only the procedures of this section.

The values after the SQL are bound to the SQL's parameters by position:
the first value to parameter 1, the next value to parameter 2, and so on,
with one value for each parameter. A named parameter, such as `:a`, gets
the value at the parameter's index. The number of values and every value
are checked before any value is bound, in the same way as by `bind-all!`.

A row is a vector of the row's values, in column order. Each value is read
in the same way as by `column-value`.

SQL that contains no statement, or more than one statement, is refused in
the same way as by `prepare-statement`. Only `execute-script!` runs
several statements. Each connection keeps up to 32 statements for reuse,
or the number that its `statement-cache` setting gives. A kept statement
is reset, and it is used again when the same SQL is run again. When you
set `foreign_keys` or `trusted_schema`, each kept statement is prepared
again, one time, at its next use.

A raise always finishes the statement, including a raise from the handler
of a timer or of a keyboard interrupt. Two other
exits can leave the statement at a row until the connection closes:

- the handler of a timer or of a keyboard interrupt leaves through a
  continuation;
- an engine runs out of fuel, and is never resumed.

While the statement is at a row, an interrupt on the connection stays
active, and if the statement writes, a `commit` is refused as busy. Close
the connection to clear this state.

Each call runs one time. A program can re-enter a call that has already
begun: through a continuation, through a timer's handler, or by resuming
an engine a second time. After the call's statement has been finished, a
re-entry does nothing to the connection: it raises a condition for which `sqlite-closed?`
is true.

For `execute!`, `query` and `query-row`, this is true even when two
re-entries are in progress at the same time. The call makes its statement
one time and takes each step one time, by whichever re-entry reaches the
step first. If another re-entry has already taken a step, a re-entry that
tries to take the same step raises the same condition. A re-entry after the end of the call ends again in the same way
that the call ended.

A re-entry into the library's own internal code raises an assertion
violation instead. A continuation that was captured before the call began
starts a new call.

### `execute!`

```text
execute! : Database String Value ... -> Void
```

Runs one statement to its end, with the values bound to its parameters,
and returns no useful value. Any rows that the statement produces are
discarded, so a `pragma` that produces a row also runs. `changes` returns
the number of rows that the statement changed.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (execute! db "create table t (id, name)")
    (execute! db "insert into t values (?, ?)" 1 "a")
    (changes db)))
;; => 1
```

### `query`

```text
query : Database String Value ... -> (Listof Row)
```

Returns every row that the statement produces, in order, as a list of
vectors. The list is `()` when there is no row.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (execute! db "create table t (id, name)")
    (execute! db "insert into t values (1, 'a'), (2, 'b')")
    (query db "select id, name from t where id > ? order by id" 0)))
;; => (#(1 "a") #(2 "b"))
```

### `query-row`

```text
query-row : Database String Value ... -> (U Row #f)
```

Returns the first row, or `#f` when there is no row. It never reads a
second row.

An `insert ... returning` of several rows, outside a transaction, commits
only when `query-row` finishes the statement after the first row. That
commit can fail, for example while another connection is reading. If it
fails, `query-row` raises the failure, and the insert is undone.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (list (query-row db "select 1, 2")
          (query-row db "select 1 where 0"))))
;; => (#(1 2) #f)
```

### `query-fold`

```text
query-fold : Database String (A Row -> A) A Value ... -> A
```

Calls the procedure on each row in order, as `(proc acc row)`, like
`fold-left`. `acc` starts as the value that follows the procedure in the
arguments, and each result of the procedure is the next `acc`.
`query-fold` returns the last result, or the starting value when there is
no row. Whatever the procedure raises reaches the caller unchanged.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (query-fold db "select 1 union all select 2 union all select 3"
                (lambda (acc row) (+ acc (vector-ref row 0)))
                0)))
;; => 6
```

While the procedure runs, the statement is at a row, so the connection is
reading. This has two effects:

- If the procedure writes, and another connection holds the write lock,
  the write fails immediately as busy. Without the read, the write would
  wait.
- An interrupt stays active until the fold ends.

When the procedure writes, run the fold inside a transaction that you
began with `begin immediate`, which takes the write lock first.

The statement is finished when the procedure returns, when it raises, and
when control leaves it through a continuation. A
continuation that re-enters a finished fold never calls the procedure
again. The re-entry raises a condition for which `sqlite-closed?` is true,
or an assertion violation. A re-entry after the last step returns the
fold's result again.

`query-fold` does not work across an engine's preemption. When an engine
runs out of fuel while the fold holds its statement, the statement is
finished while the fold is still using it. Then:

- If the engine ran out before the last step, for example while the
  procedure was running, the resumed fold raises a condition for which
  `sqlite-closed?` is true.
- If the engine ran out after the last step, the resumed fold returns its
  result.
- If finishing the statement fails when the engine runs out, the engine is
  lost: the engine's caller gets Chez's own assertion violation, "no
  engine active". The `commit` of a write can fail in this way while
  another connection is reading.

If you use engines, call `prepare-statement`, and finalize the statement
yourself.

### `execute-script!`

```text
execute-script! : Database String -> Void
```

Runs every statement of the SQL in order, each to its end, and returns no
useful value. It takes no values to bind, and it discards any rows. Each
statement is prepared only after the statement before it has run. SQL that
contains no statement, such as `""` or only a comment, does nothing.

`execute-script!` stops at the first error and raises it. The statements
before the error stay done. `execute-script!` does not begin, commit or
roll back anything itself. So a script that fails after its own `begin`
leaves that transaction open. The `sqlite-error-sql` of the error is the
whole script. Its `sqlite-error-offset` is the position of the token that
SQLite reports, or, when SQLite reports none, the start of the statement
that failed.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (guard (e ((sqlite-error? e) (list (sqlite-error-code e) (sqlite-error-offset e))))
      (execute-script! db "create table t (x unique); insert into t values (1); insert into t values (1)"))))
;; => (constraint 53)
```

A script that contains U+0000 is an assertion violation, and nothing runs.
The statements of a script are never kept for reuse.

`execute-script!` does not work across an engine's preemption. When an
engine runs out of fuel inside it, the script's copy is freed, and a
resume of the engine is refused. If you use engines, split the script into
its statements, and run each statement with `execute!`.

A re-entry into a script, through a continuation or by resuming an engine
a second time, never runs a statement of the script again. This is true
for a re-entry before the first statement and for a re-entry between two
statements. The re-entry raises a condition for which `sqlite-closed?` is
true, or, inside a statement, an assertion violation.

### `changes`

```text
changes : Database -> Natural
```

Returns the number of rows that the last finished `insert`, `update` or
`delete` on this connection changed. The number does
not include rows that the statement's triggers changed, or rows that a
foreign key's cascade changed.

Other statements, such as `create table`, `select`, `pragma`, `begin` and
`commit`, do not change the number, so it can be the number of an older
statement. An `insert ... returning` is counted only after it is finished.
The writes of another connection never change the number.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (execute! db "create table t (x)")
    (execute! db "insert into t values (1), (2), (3)")
    (execute! db "create index i on t (x)")
    (list (changes db) (total-changes db) (last-insert-rowid db))))
;; => (3 3 3)
```

### `total-changes`

```text
total-changes : Database -> Natural
```

Returns the number of rows that the `insert`, `update` and `delete`
statements of this connection have changed since the connection was
opened. The number includes rows that triggers and cascades changed, and
rows that were rolled back later.

### `last-insert-rowid`

```text
last-insert-rowid : Database -> Integer
```

Returns the rowid of the last row that an `insert` on this connection
added. The rowid can belong to a row that no longer exists, because a
failed statement or a `rollback` removed the row. An insert into a
`without rowid` table does not change the value, and the `do update` of an
upsert does not change it. The inserts of another connection never change
it.

### `in-transaction?`

```text
in-transaction? : Database -> Boolean
```

Returns whether the connection is inside a transaction. The result is `#t`
from `begin` until `commit` or `rollback`, including the time before the
transaction has read anything. A `select` that runs outside a transaction
is reading, but it is not a transaction: the result is `#f`.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (let* ((before (in-transaction? db))
           (inside (begin (execute! db "begin") (in-transaction? db)))
           (after (begin (execute! db "commit") (in-transaction? db))))
      (list before inside after))))
;; => (#f #t #f)
```

## Transactions

`with-transaction` runs your procedure inside a transaction. It commits
when the procedure returns. It rolls back when the procedure raises, or when
control leaves the procedure in another way.

### `with-transaction`

```text
with-transaction : (case-> (Database (-> A ...) -> A ...) (Database Mode (-> A ...) -> A ...))
```

Runs the procedure, which takes no arguments. After the transaction has
committed, `with-transaction` returns the values that the procedure
returned.

`Mode` is `'deferred`, `'immediate` or `'exclusive`, with the same meaning
as in SQLite's `begin`. The default is `'immediate`. `'immediate` and
`'deferred` take the write lock at different times:

- An `'immediate` transaction takes the write lock first, so its writes do
  not fail as busy in the middle of the transaction.
- A `'deferred` transaction takes the write lock at its first write. If
  the transaction has already read, that write cannot wait. It fails
  immediately as busy if another connection holds the lock, or has
  committed after the read. [`sqlite-busy?`](#sqlite-busy) describes what
  to do.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (execute! db "create table t (x)")
    (list (with-transaction db
            (lambda () (execute! db "insert into t values (1)") 'done))
          (query db "select x from t"))))
;; => (done (#(1)))
```

When a transaction is already open, `with-transaction` makes a savepoint
instead. The open transaction can be one that `with-transaction` began, or
one that you began with `begin`. The savepoint's name is `chez_sqlite3_`
followed by a number, and the mode has no effect. A rollback undoes only
that level. A commit of that level commits nothing until the outer
transaction commits. Tables that were created inside the level are rolled
back with its other changes.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (execute! db "create table t (x)")
    (with-transaction db 'deferred
      (lambda ()
        (execute! db "insert into t values ('kept')")
        (guard (e ((symbol? e) e))
          (with-transaction db
            (lambda () (execute! db "insert into t values ('undone')") (raise 'oops))))))
    (query db "select x from t")))
;; => (#("kept"))
```

Whatever the procedure raises reaches the caller unchanged.

Some failures end the whole transaction themselves: `insert or rollback`,
an interrupted write, and, in many statements, a full disk or running out
of memory. Running out of memory ends the transaction even in a `select`
that reads a table. The transaction ends at the step. If SQLite ran out of
memory while a column was read, the transaction ends at the statement's next `reset!` or
finalize.

The error's code and its SQL do not tell you whether the transaction
ended. The same out-of-memory failure ends the transaction in one
statement and not in another, and the way SQLite was built can change the
result. Call `in-transaction?` after the failure to find out.
`with-transaction` also calls it, and rolls back its own level only if the
transaction is still open.

When `with-transaction` cannot commit, for example because a deferred
foreign key is missing, it rolls back and raises the commit's error.

While `with-transaction` rolls back, `interrupt-database!` does nothing.
So a watchdog cannot stop the rollback and leave the transaction open. A
watchdog can stop the commit. Then the transaction is rolled back, and the
interrupt condition is raised.

The procedure can catch an error that ended the transaction, and then
return. In that case there is nothing left to commit, and
`with-transaction` raises a condition for which
`sqlite-transaction-ended?` is true (the *ended condition*). The writes that the procedure made
after the transaction ended were not part of a transaction. Each of those
writes was saved immediately, and it stays saved.

`with-transaction` refuses to begin, with an assertion violation, while a
statement of the connection is at a row or has failed. Call `reset!` on
that statement, or finalize it, first. The irritants of the violation
identify the statement: `statement-not-finished`, the statement's state
(`row` or `failed`), and its SQL.

A handler or an engine that never returned can leave a statement at a row.
Such a statement cannot be reset, and every later `with-transaction` on
the connection refuses. Close the connection. To write from inside
`query-fold`, run the fold inside `with-transaction`.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (let ((st (prepare-statement db "select 1")))
      (step! st)
      (guard (e ((assertion-violation? e) (condition-irritants e)))
        (with-transaction db (lambda () 'ran))))))
;; => (statement-not-finished row "select 1")
```

A rollback works while a statement is at a row, and that statement
continues to return rows. There is one exception: if the transaction
changed the schema, the statement's next step raises SQLite's abort,
`abort-rollback`. Also, if the connection is interrupted while such a
statement is at a row, the rollback fails, and the transaction stays open.
`in-transaction?` then returns `#t`. Reset the statement, and then roll
back with `execute!`.

A handler that `with-exception-handler` installs runs before the call
unwinds, so the handler is part of the procedure. If the handler begins a
transaction and leaves it open, that transaction is committed or rolled
back with the procedure's own work, because SQLite cannot separate the
two. Sometimes the call has already ended its level itself, for example
when it raises the ended condition. Then there is nothing left to roll
back, and the handler's transaction stays open. A `guard` clause runs
after the unwind, and is not affected.

Each call begins at most one time and commits at most one time. A program
can re-enter a call: through a continuation, through a handler that
resumes the call, or by resuming an engine a second time. A re-entry never
commits again. It returns the same result as before, raises the ended
condition, or is refused with an assertion violation. Only an engine that
was stopped before the call started makes a new call when it is resumed.

`with-transaction` does not work across an engine's preemption. When an
engine runs out of fuel inside it, the transaction is rolled back. That
rollback can fail. For example, a nested level's `RELEASE` fails while an
`insert ... returning` of the procedure is at a row. Then the engine
is lost: the engine's caller gets Chez's own assertion violation, "no
engine active".

Code inside the call can resume an engine that was started outside the
call, or call a continuation that was captured outside the call. In both
cases, control leaves the call, and the call's own level is rolled back.
If the call later returns, it raises the ended condition. If you use engines, run `begin` and `commit` yourself, with
`execute!`.

### `sqlite-transaction-ended?`

```text
sqlite-transaction-ended? : Any -> Boolean
```

Returns whether the value is the condition that `with-transaction` raises
when its procedure returns after the transaction has already ended. That
call committed nothing more. The writes that the procedure made after the
transaction ended were saved immediately, so running the call again makes
those writes again.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (execute! db "create table t (x unique)")
    (execute! db "insert into t values (1)")
    (guard (e ((sqlite-transaction-ended? e) 'ended))
      (with-transaction db
        (lambda ()
          (guard (e ((sqlite-error? e) 'caught))
            (execute! db "insert or rollback into t values (1)")))))))
;; => ended
```

## Statements

A statement is one piece of SQL that is prepared on a connection. The
statement belongs to that connection, and to the thread that owns the
connection. Parameters are numbered from 1, and columns from 0. To bind
values to a statement's parameters, and to read its columns, use the
procedures in [Values](#values).

Until it is finalized, a statement is always in one of four states: ready,
at a row, done, or failed. `prepare-statement` and `reset!` make a statement ready. `step!`
puts it at a row, or makes it done or failed. Only `reset!` makes a done
or failed statement ready again. `step!` on a done or failed statement is
an assertion violation, and the state does not change.

The SQL must contain exactly one statement. SQL that contains no
statement, such as `""`, or more than one statement, is an assertion
violation. With two statements, the first statement is prepared before the
second is found, so an effect of preparing the first one remains. For
example, after `pragma cache_size = 7; select 1` is refused, the cache
size is 7. SQL that contains U+0000, or SQL that is longer than 2^31-2
bytes of UTF-8, is also an assertion violation, and nothing is prepared.

After a statement is finalized, or after its connection is closed, you
cannot use the statement. Every procedure that takes a statement, except
`finalize-statement!` and `statement?`, raises a condition for which
`sqlite-closed?` is true. A second
`finalize-statement!` does nothing. A statement that is used from a thread
that does not own its connection raises a wrong-thread condition.

Prepare, step, reset and finalize can wait in SQLite's busy handler.
During that wait, other threads can collect garbage, but the interrupts of
this thread are delayed.

Copying a value has the same effect. The copy runs byte by byte, with the
interrupts of this thread disabled. A `column-value` or a `bind!` of
64 MiB takes about 2 seconds, and a keyboard interrupt, a timer or an
engine waits for that time. Other threads can collect garbage during the
copy.

### `prepare-statement`

```text
prepare-statement : Database String -> Statement
```

Prepares the SQL on the connection, and returns the statement, which is
ready. The statement belongs to the connection until it is finalized. If
SQLite refuses the SQL, `prepare-statement` raises a condition for which
`sqlite-error?` is true. The condition has the SQL, and the position of
the error when SQLite reports one.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (let ((st (prepare-statement db "select ?1, ?2")))
      (let ((n (parameter-count st)))
        (finalize-statement! st)
        n))))
;; => 2
```

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (guard (e ((assertion-violation? e) 'refused))
      (prepare-statement db "select 1; select 2"))))
;; => refused
```

### `finalize-statement!`

```text
finalize-statement! : Statement -> Void
```

Finalizes the statement, in any state, and frees it. A second finalize
does nothing. When the finalize itself fails, `finalize-statement!` raises
a condition for which `sqlite-error?` is true. For example, an
`insert ... returning` was stepped one time, and its commit is lost.
The statement is still finalized.

### `call-with-statement`

```text
call-with-statement : Database String (Statement -> A ...) -> A ...
```

Prepares the SQL in the same way as `prepare-statement`. The procedure is
the last argument. `call-with-statement` calls the procedure with the
statement, and returns the values that the procedure returns.

The statement is finalized when the procedure returns, when it raises, and
when control leaves it through a continuation. Whatever the
procedure raises reaches the caller unchanged. After a normal return, the
finalize can still raise its own failure, for example a commit
that was lost. In that case, `call-with-statement` returns no values.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (call-with-statement db "select 1, 2"
      (lambda (st)
        (let* ((row (step! st))
               (columns (column-count st))
               (done (step! st)))
          (list row columns done))))))
;; => (#t 2 #f)
```

`call-with-statement` does not work across an engine's preemption. When an
engine runs out of fuel, control leaves the procedure, and the statement
is finalized while the procedure is still using it. That finalize can
fail. For example, the finalize of an `insert ... returning` that was
stepped one time can fail while another connection is reading. Then the
engine is lost: the engine's caller gets Chez's own assertion violation,
"no engine active". If you use engines, call `prepare-statement`, and
finalize the statement yourself.

### `statement?`

```text
statement? : Any -> Boolean
```

Returns whether the value is a statement, finalized or not.

### `statement-sql`

```text
statement-sql : Statement -> String
```

Returns the SQL that the statement was prepared from. Each call returns a
new copy of the string.

### `parameter-count`

```text
parameter-count : Statement -> Natural
```

Returns the largest parameter index of the statement: 2 for
`select ?1, ?2`, and 0 for a statement with no parameters.

### `step!`

```text
step! : Statement -> Boolean
```

Runs the statement to its next row. `step!` returns `#t` when a row is
ready, and `#f` when the statement is done. When SQLite fails, the
statement becomes failed, and `step!` raises a condition for which
`sqlite-error?` is true. The condition has the statement's SQL, and no
position. Inside a transaction, a failed step can end the transaction, as
[`with-transaction`](#with-transaction) describes. Call `in-transaction?`
to find out.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (call-with-statement db "select 1"
      (lambda (st)
        (let* ((first (step! st))
               (second (step! st)))
          (reset! st)
          (list first second (step! st)))))))
;; => (#t #f #t)
```

### `reset!`

```text
reset! : Statement -> Void
```

Rewinds the statement and makes it ready again. The values that are bound
to it are kept. A statement that is done or failed needs a `reset!` before
it can be stepped again. When the reset itself fails, as a finalize can,
`reset!` raises a condition for which `sqlite-error?` is true. The
statement is still ready. A step that failed has already raised its error,
and the reset after it does not raise that error again.

### `column-count`

```text
column-count : Statement -> Natural
```

Returns the number of columns in the statement's rows. The number is 0 for
a statement whose result has no columns, such as a `create table`. The number is
read again at each call. After an `alter table`, on any connection
including this one, a `select *` that was prepared before the change still
returns the old number until its next `step!`. After that step, it returns
the new number.

## Values

A value is an exact integer, a flonum, a string, a bytevector or
`sql-null`. You bind a value to a parameter, and you read a value from a
column.

| You bind | SQLite stores it as |
|---|---|
| an exact integer from -2^63 to 2^63-1 | INTEGER |
| a flonum that is not a NaN, including `+inf.0`, `-inf.0` and `-0.0` | REAL |
| a string | TEXT, as its UTF-8 |
| a bytevector | BLOB, a copy of its bytes |
| `sql-null` | NULL |

Any other object is an assertion violation, and nothing is bound. Examples
are an integer outside 64 bits, `+nan.0`, `#t` and `#f` (write 1 and 0),
`1/2`, and a symbol. The condition reports the kind of the value, and
never the value itself.

A parameter is given as a number, from 1, or as a name. A name includes
its sigil, exactly as the SQL writes it, byte for byte and with the same
case: `":a"`, `"@a"`, `"$a"`. `?5` is at index 5. A name that the SQL uses
twice is one parameter. These are also assertion violations: a number
outside 1 to `parameter-count`, a name that the SQL does not contain, and
a name that contains U+0000.

An empty string is bound as TEXT, and an empty bytevector as BLOB, never
as NULL. All of a string that contains U+0000 is bound, but SQLite does not
define the behaviour of SQL on such a string.

Each procedure needs the statement in a certain state:

- `bind!`, `bind-all!` and `clear-bindings!` need a ready statement:
  before the first `step!`, or after `reset!`.
- `column-value` and `column-bytevector` need a statement that is at a
  row.
- `column-name` works in every state except finalized.

In any other state, the call is an assertion violation, and the state does
not change. A finalized statement raises a condition for which
`sqlite-closed?` is true.

### `bind!`

```text
bind! : Statement (U Positive-Integer String) Value -> Void
```

Binds the value to one parameter, which you give by number or by name.

SQLite can refuse a bind. A string or a bytevector that is longer than
SQLite's length limit raises a condition for which `sqlite-error?` is
true, with the code `toobig`. The condition has the statement's SQL, and
no position. After this refusal, the parameter is NULL, and the statement
stays ready.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (call-with-statement db "select :a, :a, ?3"
      (lambda (st)
        (bind! st ":a" 7)
        (bind! st 3 "hi")
        (step! st)
        (list (parameter-count st)
              (column-value st 0)
              (column-value st 1)
              (column-value st 2))))))
;; => (3 7 7 "hi")
```

### `bind-all!`

```text
bind-all! : Statement Value ... -> Void
```

Binds one value to each parameter, from 1 to `parameter-count`. It takes
exactly that number of values. It checks the number of values and every
value before it binds any value, so when chez-sqlite3 refuses the call,
nothing is bound. If SQLite refuses one of the binds, the values before
that one stay bound.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (call-with-statement db "select ?1, ?2, ?3"
      (lambda (st)
        (bind-all! st 42 (u8-list->bytevector (list 1 2)) sql-null)
        (step! st)
        (list (column-value st 0)
              (column-value st 1)
              (sql-null? (column-value st 2)))))))
;; => (42 #vu8(1 2) #t)
```

### `clear-bindings!`

```text
clear-bindings! : Statement -> Void
```

Makes every parameter NULL again. It needs a ready statement: before the
first `step!`, or after `reset!`.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (call-with-statement db "select ?1"
      (lambda (st)
        (bind! st 1 5)
        (clear-bindings! st)
        (step! st)
        (sql-null? (column-value st 0))))))
;; => #t
```

### `column-value`

```text
column-value : Statement Natural -> Value
```

Reads one column of the row. Columns are numbered from 0. The result is
the value that SQLite stored, and it does not depend on the declared type
of the column:

- INTEGER is an exact integer;
- REAL is a flonum;
- TEXT is a string;
- BLOB is a new bytevector;
- NULL is `sql-null`.

A column that is declared `BOOLEAN` stores 1 and 0, so it reads back as 1
and 0.

A `-0.0` that is stored in a REAL column reads back as `0.0` on a SQLite
below 3.55.0. From SQLite 3.55.0, it reads back as `-0.0`.

TEXT that is not well-formed UTF-8 raises a condition for which
`sqlite-invalid-text?` is true. Use `column-bytevector` to read the bytes
of such text. A UTF-16 database converts its text to UTF-8 first, so this
check matters only for UTF-8 databases.

The column number is checked against the column count at each read. So a
column that another connection dropped is refused after the next `step!`.
A number outside 0 to `column-count` minus 1, or a number that is not an
exact integer, is an assertion violation.

If SQLite runs out of memory during the read, `column-value` raises a
condition for which `sqlite-error?` is true, with the code `nomem`. It
raises that condition one time, and the statement becomes failed: reads
and `step!` are refused until `reset!`. Inside a transaction, that
`reset!`, or a `finalize-statement!`, may roll the transaction back.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (call-with-statement db "select 1, 2.5, 'a', x'ff', null"
      (lambda (st)
        (step! st)
        (list (column-value st 0)
              (column-value st 1)
              (column-value st 2)
              (column-value st 3)
              (sql-null? (column-value st 4)))))))
;; => (1 2.5 "a" #vu8(255) #t)
```

### `column-bytevector`

```text
column-bytevector : Statement Natural -> (U Bytevector SqlNull)
```

Reads a TEXT or BLOB column as bytes, and returns a new bytevector. For a
TEXT column, the result is the UTF-8 bytes, not decoded. So
`column-bytevector` can read text that `column-value` refuses. For NULL,
the result is `sql-null`. A value that is stored as INTEGER or REAL is an
assertion violation, whatever the declared type of its column: read such a
value with `column-value`. `column-bytevector` checks the column number in the
same way as `column-value`. It also does the same as `column-value` when
SQLite runs out of memory.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (call-with-statement db "select cast(x'61ff' as text)"
      (lambda (st)
        (step! st)
        (guard (e ((sqlite-invalid-text? e)
                   (list (sqlite-invalid-text-column e)
                         (sqlite-invalid-text-offset e)
                         (column-bytevector st 0))))
          (column-value st 0))))))
;; => (0 1 #vu8(97 255))
```

### `column-name`

```text
column-name : Statement Natural -> String
```

Returns the name of a column, as SQLite reports it. Columns are numbered
from 0. The name is also decoded strictly: a name that is not well-formed
UTF-8 raises a condition for which `sqlite-invalid-text?` is true. If
SQLite runs out of memory, `column-name` raises a condition for which
`sqlite-error?` is true, with the code `nomem`. The statement's state does
not change.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (call-with-statement db "select 1 as one, 2 as two"
      (lambda (st)
        (list (column-name st 0) (column-name st 1))))))
;; => ("one" "two")
```

### `sql-null`

```text
sql-null : SqlNull
```

SQL's NULL. It is the only value of its kind, so you can compare with
`eq?`. It is not a boolean, not the empty list, and not `#f`.

### `sql-null?`

```text
sql-null? : Any -> Boolean
```

Returns whether the value is `sql-null`.

## The library

These procedures report on the SQLite library that is in use.
[Which SQLite](#which-sqlite) describes how that library is chosen. The
library is loaded one time, by the first procedure that needs it. Every
procedure of chez-sqlite3 needs it, except the predicates and accessors of
the conditions, `sql-null` and `sql-null?`. If no library can be loaded,
the load raises a condition for which `sqlite-library-unavailable?` is
true.

If the code of your program contains the name of one of those procedures,
the load runs when the program starts, even if the procedure is never
called. If the name is only in a form that is evaluated later, the load
runs when that form is evaluated. In both cases, the load runs before any
`guard` in the program or the form is active. So a `guard` around a direct
call cannot catch the condition, and the program stops. To catch it, make
the call through `eval`, inside the `guard`. `eval` needs `(rnrs eval)`:

```scheme
(guard (e ((sqlite-library-unavailable? e) 'no-sqlite))
  (eval '(sqlite-version) (environment '(chez-sqlite3))))
```

#### Which SQLite

chez-sqlite3 chooses one file, by the first of these rules that applies,
and loads it:

- **`CHEZ_SQLITE3_LIBRARY`**, when it is set, must be the absolute path of
  the file. chez-sqlite3 does not search for a file, and if that file
  cannot be used, it tries no other file. On a Mac, the loader can still
  choose a different file (see below). Any value that is not an absolute
  path, including `""`, is refused as `invalid-override`.
- **Otherwise, the first file that is found** in a short list, which
  depends on the system:
  - Linux, when the program uses Guix's C library: `lib/libsqlite3.so.0`
    in `$GUIX_ENVIRONMENT`, `$GUIX_PROFILE`, `~/.guix-home/profile`,
    `~/.guix-profile`, then `/run/current-system/profile`;
  - other Linux: `libsqlite3.so.0` in `/usr/local/lib`, the system's own
    directory such as `/usr/lib/x86_64-linux-gnu`, `/usr/lib64`, then
    `/usr/lib`;
  - a Mac: Apple's `/usr/lib/libsqlite3.dylib`.

  When no file of the list is found, the refusal is `not-found`, and it
  lists every path that was checked.

chez-sqlite3 then checks the file. If a check fails, the file is refused,
and no other file is tried. The checks are:

- the version is at least the version that the [README](../README.org)
  requires;
- the library was built thread-safe;
- the library has every function that chez-sqlite3 needs.

chez-sqlite3 never reads `LD_LIBRARY_PATH` or `DYLD_LIBRARY_PATH` itself.
On Linux, `LD_LIBRARY_PATH` does not change which file an absolute path
loads. On a Mac, `DYLD_LIBRARY_PATH` can change it. The macOS loader can
first search the directories of `DYLD_LIBRARY_PATH` for a file with the
same name, such as `libsqlite3.dylib`, and load that file instead. This
applies to Apple's path and to the path of an override. When that happens,
`sqlite-version` and `sqlite-source-id` describe the file that was loaded,
but `sqlite-library-path` still returns the path that was requested. So on
a Mac, set `DYLD_LIBRARY_PATH` only to directories that you trust, or
leave it unset.

### `sqlite-version`

```text
sqlite-version : -> String
```

Returns the library's version, for example `"3.53.1"`.

### `sqlite-version-number`

```text
sqlite-version-number : -> Natural
```

Returns the version as one number: 3.53.1 is `3053001`.

```scheme run
(> (sqlite-version-number) 3000000)
;; => #t
```

### `sqlite-source-id`

```text
sqlite-source-id : -> String
```

Returns the library's source id: its date and its check-in hash.

### `sqlite-library-path`

```text
sqlite-library-path : -> String
```

Returns the absolute path that was given to the loader. On a Mac,
`DYLD_LIBRARY_PATH` can make the loader load a different file with the
same name. Then `sqlite-library-path` still returns the path that was
requested, and `sqlite-version` and `sqlite-source-id` describe the file
that was loaded ([Which SQLite](#which-sqlite)).

### `sqlite-library-source`

```text
sqlite-library-source : -> Symbol
```

Returns the source of that path:

- `override` for `CHEZ_SQLITE3_LIBRARY`;
- `guix-environment`, `guix-profile`, `guix-home`, `guix-user-profile` or
  `guix-system` for the Guix places of the list;
- `system` for a standard Linux directory;
- `macos-system` for Apple's library.

[Which SQLite](#which-sqlite) describes the list.

### `sqlite-compile-option?`

```text
sqlite-compile-option? : String -> Boolean
```

Returns whether the library was compiled with the option. You can write
the name with or without its `SQLITE_` prefix, in upper case or lower
case. A name
that is not a string, or a name that contains U+0000, is an assertion
violation.

```scheme run
(sqlite-compile-option? "THREADSAFE")
;; => #t
```

Full-text search, FTS5, is also a compile option. SQLite that is built
from source with no options does not include it. So check for FTS5 before
you use it:

```scheme
(if (sqlite-compile-option? "ENABLE_FTS5")
    (execute! db "create virtual table docs using fts5(title, body)")
    (error 'setup "this SQLite has no FTS5"))
```

### `sqlite-compile-options`

```text
sqlite-compile-options : -> (Listof String)
```

Returns every option that the library was compiled with, as SQLite lists
them. Each call returns a new list.

## Conditions

Every condition that chez-sqlite3 raises deliberately is one of eight
kinds, and `chez-sqlite3-error?` is true for each of them. A condition for
which `sqlite-error?` is true can also be one of four more specific kinds:
busy, constraint, read-only or interrupt. Use `chez-sqlite3-error?` to
catch all of them, or the predicate of one kind to catch that kind:

| Predicate | Raised when |
|---|---|
| `sqlite-library-unavailable?` | SQLite could not be loaded: a bad override, not found, failed to load, too old, not thread-safe, or missing a function. |
| `sqlite-error?` | SQLite returned an error code. |
| `sqlite-busy?`, `sqlite-constraint?`, `sqlite-read-only?`, `sqlite-interrupt?` | A more specific kind of `sqlite-error?`: see below. |
| `sqlite-wrong-thread?` | A connection, or a statement of a connection, is used by a thread that did not open the connection. |
| `sqlite-closed?` | A connection, or a statement, is used after it was closed or finalized. |
| `sqlite-transaction-ended?` | The procedure of `with-transaction` returned after its transaction had already ended. |
| `sqlite-invalid-text?` | TEXT, or the name of a column, is not well-formed UTF-8. |
| `sqlite-setting-mismatch?` | While a connection opened, a setting read back with a different value from the requested value. |
| `sqlite-extensions-unavailable?` | An open asked for extension loading, on a library that was built without it. |

A mistake of the caller is not one of these conditions. It is an assertion
violation, the usual `&assertion` condition of Scheme. Examples are:

- a name that is not a string;
- a bad option or setting;
- a value that is not a connection;
- an accessor that is given the wrong kind of condition.

Test for an assertion violation with `assertion-violation?`.

Each accessor takes a condition for which its predicate is true, and
refuses any other value with an assertion violation.

### `chez-sqlite3-error?`

```text
chez-sqlite3-error? : Any -> Boolean
```

Returns whether the value is any condition of chez-sqlite3.

```scheme run
(list (chez-sqlite3-error? 'x)
      (guard (e ((chez-sqlite3-error? e) (sqlite-error? e)))
        (open-database "/no/such/directory/app.db" 'read-only)))
;; => (#f #t)
```

### `sqlite-error?`

```text
sqlite-error? : Any -> Boolean
```

Returns whether the value is the condition for an error code that SQLite
returned.

### `sqlite-error-code`

```text
sqlite-error-code : SqliteError -> (U Symbol Integer)
```

Returns the name of the primary result code. The name is SQLite's C name
without `SQLITE_`, in lower case, with `-` in place of `_`: for example
`cantopen` or `busy`. When the name is unknown, the result is the integer
code.

### `sqlite-error-extended-code`

```text
sqlite-error-extended-code : SqliteError -> (U Symbol Integer)
```

Returns the extended result code, named in the same way. For a code that
has no extension, the extended code is the primary code.

### `sqlite-error-message`

```text
sqlite-error-message : SqliteError -> String
```

Returns SQLite's own text for the error.

### `sqlite-error-sql`

```text
sqlite-error-sql : SqliteError -> (U String #f)
```

Returns the SQL text that the error came from. The result is `#f` when the
error did not come from a statement, for example when it came from an
open.

### `sqlite-error-offset`

```text
sqlite-error-offset : SqliteError -> (U Natural #f)
```

Returns the position in the SQL where SQLite found the error, as a
character index into `sqlite-error-sql`. The result is `#f` when there is
no position.

- A failed prepare has a position, from any procedure that prepares,
  unless SQLite reports none. SQLite reports none for an error at the end
  of the SQL, and for some errors in the middle, such as a missing table.
- A failed step, reset or finalize has no position.
- `execute-script!` is the exception: every SQLite error that it raises
  has a position. The position is the token that SQLite reports, or, when
  SQLite reports none, the start of the statement that failed.

### `sqlite-library-unavailable?`

```text
sqlite-library-unavailable? : Any -> Boolean
```

Returns whether the value is the condition that is raised when SQLite
cannot be loaded. This predicate does not load SQLite, so using it does not
start a load. Use it in a `guard` around an `eval` of the
call that loads, as [The library](#the-library) shows.

### `sqlite-library-unavailable-reason`

```text
sqlite-library-unavailable-reason : SqliteLibraryUnavailable -> Symbol
```

Returns the reason: one of `invalid-override`, `not-found`, `load-failed`,
`below-floor`, `not-threadsafe` or `missing-api`.

### `sqlite-library-unavailable-path`

```text
sqlite-library-unavailable-path : SqliteLibraryUnavailable -> (U String #f)
```

Returns the path of the library that was refused, or `#f` when no path was
chosen.

### `sqlite-library-unavailable-source`

```text
sqlite-library-unavailable-source : SqliteLibraryUnavailable -> (U Symbol #f)
```

Returns the source of the refused path, like `sqlite-library-source`. The
result is `override` for `invalid-override`, and `#f` for `not-found`.

### `sqlite-library-unavailable-detail`

```text
sqlite-library-unavailable-detail : SqliteLibraryUnavailable -> Any
```

Returns more information about the reason. The result depends on the
reason:

- `invalid-override`: the bad value of `CHEZ_SQLITE3_LIBRARY`.
- `load-failed`: usually the loader's message. If the file loaded but
  SQLite then failed, the result is one of two things: the name of the
  function that returned NULL, or the code that `sqlite3_initialize`
  returned instead of OK.
- `below-floor`: the version that was found.
- `not-threadsafe`: `0`, the value that `sqlite3_threadsafe` returned.
- `missing-api`: the name of the missing function.
- `not-found`: `#f`.

### `sqlite-library-unavailable-candidates`

```text
sqlite-library-unavailable-candidates : SqliteLibraryUnavailable -> (Listof String)
```

Returns every path that was checked, in order, for `not-found`.

### `sqlite-wrong-thread?`

```text
sqlite-wrong-thread? : Any -> Boolean
```

Returns whether the value is the condition that is raised when a
connection, or a statement of a connection, is used by a thread that does
not own it.

### `sqlite-wrong-thread-owner`

```text
sqlite-wrong-thread-owner : SqliteWrongThread -> Natural
```

Returns the id of the thread that opened the connection. That thread also
owns the connection's statements.

### `sqlite-wrong-thread-caller`

```text
sqlite-wrong-thread-caller : SqliteWrongThread -> Natural
```

Returns the id of the thread that used the connection or the statement.

### `sqlite-closed?`

```text
sqlite-closed? : Any -> Boolean
```

Returns whether the value is the condition that is raised in two cases: a
connection was used after it was closed, or a statement was used after it
was finalized or after its connection was closed.

### `sqlite-busy?`

```text
sqlite-busy? : Any -> Boolean
```

Returns whether the value is a condition for which `sqlite-error?` is
true, with the primary code `busy` or `locked`. These codes mean that
something blocks the work of the connection: another connection, or a
statement of the same connection. The
`sqlite-error-extended-code` identifies the case, and each case has its
own fix:

| Extended code | What happened | What to do |
|---|---|---|
| `busy-snapshot` | The transaction read. Then another connection committed. Then this transaction tried to write. The data that it read is out of date, so waiting cannot help. | Roll back and run the whole transaction again. Or begin with `'immediate`, which is the default of `with-transaction`. |
| `locked` | A statement of the same connection blocks the work. One example is a `drop table` while a `select` from that table is at a row. | Call `reset!` on that statement, or finalize it, first. |
| `busy` | One of the four cases below. | |

The four cases with the extended code `busy`:

- **Immediately, in a transaction that has read.** The transaction's first
  write found another connection writing. A wait could cause a deadlock,
  so the write does not wait. Roll back and start again, or begin with
  `'immediate`.
- **After the `busy-timeout`.** Another connection held its lock for the
  whole timeout. Try again later, or use a longer timeout. With no
  `busy-timeout`, the condition is raised immediately.
- **A `commit` while another connection is reading,** in the default
  journal mode. Commit again after the reader has finished, or roll back.
  In `wal` mode, a reader never stops a commit.
- **A `commit` while a write of the same connection is not finished.** One
  example is an `insert … returning` that has returned a row. Call
  `reset!` on that statement, or finalize it, and then commit. A `select`
  that is at a row does not stop a `commit`.

These failures leave the transaction open: the two `commit` failures, a
write that fails immediately, and a write that fails as `busy-snapshot`. Roll the transaction back, or let `with-transaction` roll
it back. `in-transaction?` returns whether a transaction is open.

Do not set `busy-timeout` to a longer time than your program can wait.
`interrupt-database!` does not stop a busy wait. A busy wait ends early
only when the other connection releases its lock.

```scheme run
(call-with-database ":memory:"
  (lambda (db)
    (execute! db "create table t (x)")
    (execute! db "insert into t values (1), (2)")
    (let* ((st (prepare-statement db "select x from t"))
           (row (step! st))
           (code (guard (e ((sqlite-busy? e) (sqlite-error-extended-code e)))
                   (execute! db "drop table t"))))
      (finalize-statement! st)
      (list code (query-row db "select count(*) from t")))))
;; => (locked #(2))
```

### `sqlite-constraint?`

```text
sqlite-constraint? : Any -> Boolean
```

Returns whether the value is a condition for which `sqlite-error?` is
true, with the primary code `constraint`. Examples are a unique violation
and a not-null violation.

### `sqlite-read-only?`

```text
sqlite-read-only? : Any -> Boolean
```

Returns whether the value is a condition for which `sqlite-error?` is
true, with the primary code `readonly`. This code means that the database
cannot be written.

### `sqlite-interrupt?`

```text
sqlite-interrupt? : Any -> Boolean
```

Returns whether the value is a condition for which `sqlite-error?` is
true, with the primary code `interrupt`. This code means that
[`interrupt-database!`](#interrupt-database) stopped the statement.

### `sqlite-invalid-text?`

```text
sqlite-invalid-text? : Any -> Boolean
```

Returns whether the value is the condition that is raised when a TEXT
column, or the name of a column, is not well-formed UTF-8.
`chez-sqlite3-error?` is true for this condition, but `sqlite-error?` is
not.

### `sqlite-invalid-text-column`

```text
sqlite-invalid-text-column : SqliteInvalidText -> Natural
```

Returns the column number. Columns are numbered from 0.

### `sqlite-invalid-text-offset`

```text
sqlite-invalid-text-offset : SqliteInvalidText -> Natural
```

Returns the byte offset of the first ill-formed part, in the UTF-8 of the
text.

### `sqlite-setting-mismatch?`

```text
sqlite-setting-mismatch? : Any -> Boolean
```

Returns whether the value is the condition that is raised when a
[setting](#settings) reads back with a different value from the requested
value. `chez-sqlite3-error?` is true for this condition, but
`sqlite-error?` is not: SQLite reported no error, and kept a different
value.

### `sqlite-setting-mismatch-setting`

```text
sqlite-setting-mismatch-setting : SqliteSettingMismatch -> Symbol
```

Returns the name of the setting, for example `journal-mode`.

### `sqlite-setting-mismatch-expected`

```text
sqlite-setting-mismatch-expected : SqliteSettingMismatch -> Any
```

Returns the value that the settings list asked for, in the form that the
list gave it, such as `wal`.

### `sqlite-setting-mismatch-actual`

```text
sqlite-setting-mismatch-actual : SqliteSettingMismatch -> Any
```

Returns the value that was read back. Where the settings list has a word
for the value, the result uses that word: `memory` for the journal of an
in-memory database, and `#t` or `#f` for 1 or 0. Any other value is
returned in the form that SQLite reported. The result is `()` when SQLite
reported no value.

### `sqlite-extensions-unavailable?`

```text
sqlite-extensions-unavailable? : Any -> Boolean
```

Returns whether the value is the condition that is raised when an open
asks for `(enable-load-extension . #t)` on a library that was built
without extension loading, such as Apple's library. Nothing was opened.
`chez-sqlite3-error?` is true for this condition, but `sqlite-error?` is
not. To load extensions on such a system, set `CHEZ_SQLITE3_LIBRARY` to a
different library ([Which SQLite](#which-sqlite)).
