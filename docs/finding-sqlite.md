# Finding SQLite

chez-sqlite3 loads SQLite's library, `libsqlite3`, one time: the first
time your program needs it. This page explains which file chez-sqlite3
chooses, why it can refuse a file, and how to choose a file yourself.
[Which SQLite](reference.md#which-sqlite), in the reference, is a shorter
description.

## Set the path yourself

Set `CHEZ_SQLITE3_LIBRARY` to the library's absolute path:

```sh
export CHEZ_SQLITE3_LIBRARY=/opt/sqlite/lib/libsqlite3.so.0
```

chez-sqlite3 loads that file, and does not search for one. If that file
cannot be used, chez-sqlite3 tries no other file. On a Mac,
[`DYLD_LIBRARY_PATH`](#dyld_library_path-on-a-mac) can still replace the
file. chez-sqlite3 refuses a relative path, a file name with no directory,
and `""`.

## Or let chez-sqlite3 search

When `CHEZ_SQLITE3_LIBRARY` is not set, chez-sqlite3 uses the first file
that exists in a short list. The list depends on the system:

| System | Where chez-sqlite3 searches, in order | Source |
|---|---|---|
| Linux, when Chez uses Guix's C library, as the Chez from Guix does | `lib/libsqlite3.so.0` in `$GUIX_ENVIRONMENT`, `$GUIX_PROFILE`, `~/.guix-home/profile`, `~/.guix-profile`, then `/run/current-system/profile` | `guix-environment`, `guix-profile`, `guix-home`, `guix-user-profile`, `guix-system` |
| Other Linux | `libsqlite3.so.0` in `/usr/local/lib`, `/usr/lib/x86_64-linux-gnu` (`/usr/lib/aarch64-linux-gnu` on arm64), `/usr/lib64`, then `/usr/lib` | `system` |
| A Mac | Apple's `/usr/lib/libsqlite3.dylib` | `macos-system` |
| Any other system | nothing | |

The Source column shows the value that `sqlite-library-source` returns.
`sqlite-library-source` returns `override` for `CHEZ_SQLITE3_LIBRARY`. The
[quick start](quickstart.md#which-sqlite-did-it-load) shows how to print
the source of the path.

Apple's library is not a file on disk, because macOS keeps the library in
its shared cache. So `ls` does not show the file, but the library loads.

## When a library is refused

chez-sqlite3 refuses to load a library in three cases: no file can be
chosen, the chosen file fails to load, or the chosen file fails a check.
After a refusal, chez-sqlite3 tries no other file. A refusal raises a
condition for which `sqlite-library-unavailable?` is true.
`sqlite-library-unavailable-reason` returns one of these reasons:

| Reason | Why |
|---|---|
| `invalid-override` | `CHEZ_SQLITE3_LIBRARY` is set, but its value is not an absolute path. |
| `not-found` | No file in the list exists. `sqlite-library-unavailable-candidates` returns every path that was checked. |
| `load-failed` | The system's loader could not load the file, for example because the override's path is not an existing file. Or the file loaded, but the library failed when it started. |
| `below-floor` | The library is older than [README.org's Requirements](../README.org) allows. |
| `not-threadsafe` | The library was built for use by one thread only, with `THREADSAFE=0`. |
| `missing-api` | The library does not have a function that chez-sqlite3 needs. |

The message of each refusal tells you what to do.
[`sqlite-library-unavailable-detail`](reference.md#sqlite-library-unavailable-detail)
and the entries next to it return the details. The details are the path,
the source of the path, and more that depends on the reason, such as the
loader's message or the version that was found.

There are two ways to fix a refusal:

- Set `CHEZ_SQLITE3_LIBRARY` to a SQLite library that passes the checks.
- Leave `CHEZ_SQLITE3_LIBRARY` unset, and install a SQLite library in a
  directory that comes earlier in the list than the refused file, for
  example `/usr/local/lib` on Linux outside Guix.

## Who needs the override

The override is `CHEZ_SQLITE3_LIBRARY`.

- **Guix:** you do not need the override when SQLite is in the profile or
  in the `guix shell`.
- **Ubuntu 24.04:** you do not need the override when the `libsqlite3-0`
  package is installed. chez-sqlite3 finds Ubuntu's library.
- **macOS:** on macOS 26, you do not need the override for Apple's
  library.
  - On an older macOS, Apple's library may be older than
    [README.org's Requirements](../README.org) allows. chez-sqlite3 then
    refuses it, with the reason `below-floor`. Set the override to
    Homebrew's library.
  - Every other library needs the override, including Homebrew's library.
    On an arm64 Mac, Homebrew's library is
    `/opt/homebrew/opt/sqlite/lib/libsqlite3.dylib`.
  - Apple's library cannot load extensions, so a program that loads
    extensions needs the override too.
- **A library that is not in the list** needs the override. Examples are a
  library from Nix, a library under `/opt`, and your own build installed
  outside the directories of the list.
- **A system whose SQLite is too old** needs the override, or a newer
  library earlier in the list. chez-sqlite3 finds the old library, then
  refuses it, with the reason `below-floor`.
- **Any other system,** where the tests have not been run, needs the
  override. There is no list for such a system, so the override is the
  only way to choose a library.

## `DYLD_LIBRARY_PATH` on a Mac

chez-sqlite3 never reads `LD_LIBRARY_PATH` or `DYLD_LIBRARY_PATH`. On
Linux, `LD_LIBRARY_PATH` does not change which file an absolute path
loads. On a Mac, `DYLD_LIBRARY_PATH` can change it. The macOS loader first
searches the directories of `DYLD_LIBRARY_PATH` for a file with the same
name, and loads that file if it finds one. This is true for the paths of
Apple's library, an override and an extension.

When that happens, `sqlite-library-path` still returns the path that was
requested, but `sqlite-version` and `sqlite-source-id` describe the file
that was loaded. So on a Mac, set `DYLD_LIBRARY_PATH` only to directories
that you trust, or leave it unset
([Which SQLite](reference.md#which-sqlite)).
