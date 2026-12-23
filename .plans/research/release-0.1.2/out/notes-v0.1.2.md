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
