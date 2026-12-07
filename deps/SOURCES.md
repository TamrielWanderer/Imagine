# Bundled dependency sources

The original `comphack` GitHub organization no longer exists, so every
dependency the build needs is now stored in this repository. Nothing is
downloaded at build time.

## Former submodules (now plain folders)

| Path | Recovered from | Commit |
|---|---|---|
| `libcomp/` | github.com/milkymilkyway/libcomp | d045b94ebe88346988229010926f91c2e85db8d5 |
| `datastore/` | github.com/milkymilkyway/datastore | bb5f86eb700648abe6cfb4bdaa68ebb8fe6de525 |
| `deps/sqrat/` | github.com/milkymilkyway/sqrat | 0ce32046da39942a1eb38d5ccbec2df5ca239834 |
| `deps/cpp-optparse/` | github.com/weisslj/cpp-optparse | 2ec0b7aca9a692ff93017ed44ca9d13a8e7d4d00 |
| `coveralls-cmake/` | github.com/JoakimSoderberg/coveralls-cmake | 0feb9aafe02aafea347836835dcbadd91524c468 |

Each commit is the exact one the original submodule pointer referenced.

## External libraries (`deps/*.zip`)

Extracted from the official COMP_hack Ubuntu source package
`comphack_4.12.2.tar.xz` (Launchpad PPA `ppa:compomega/comphack`,
SHA-256 `643ea6376d33c9b3481e545071f96e8c8afcb4a6fc8c0e9e0d62ca9473d46119`,
matching its signed `.dsc`). Every zip's SHA-1 matches the `URL_HASH` in the
corresponding `cmake/deps/*.cmake`, so they are byte-identical to the
archives the build used to download.

GSL, JsonBox, asio, googletest, mariadb, physfs, squirrel3, tinyxml2,
ttvfs. (`openssl.zip` from that package, OpenSSL 1.0.1t, was removed on
2026-11-30, see below.)

## Security updates (2026-11-30)

Three of the original archives were long out of support and were replaced
or retired. The replacements are unmodified upstream sources.

| Library | Was | Now | Source |
|---|---|---|---|
| zlib | 1.2.8 (2013, comp_hack fork) | **1.4** (2026-11-04) | github.com/madler/zlib tag `v1.4` (99623ef7), `git archive` of the whole tree |
| civetweb | 1.8 (2016, comp_hack fork) | **master snapshot, 1.17 in development** (2026-04-19) | github.com/civetweb/civetweb commit 3309a6cac05335aa4371a0c3750b42fbe05d3cb4, `git archive` without `src/third_party` |
| OpenSSL | 1.0.1t (2016, comp_hack CMake port), built by default | **system OpenSSL, 3.0 or newer** (3.5 LTS recommended) | not bundled; `cmake/deps/openssl.cmake` |

SHA-256:

```
56a6cb7a0c2d9c504e20b66e32deabe26da73f9a50356c40668ec3db78999dc4  zlib.zip
f4c876cea2cae069d838f3ef3ffaba3eb224edcb7eb74232b34a9bbe6d70cf18  civetweb.zip
```

Notes:

* **civetweb** uses a master snapshot because the latest release, 1.16
  (2023), still has CVE-2025-55763 (heap overflow in the URI parser) and
  CVE-2025-9648; both are fixed on master. The commit after the snapshot
  does not compile. The build turns off everything the lobby does not use:
  CGI, Lua, Duktape, websockets, HTTP/2 and civetweb's own static file
  handler. The CVEs published in 2026 for civetweb are in the HTTP/2 code,
  which is not compiled in.
* **OpenSSL** is not bundled any more, so it cannot go stale in this
  repository. On Linux use the distribution's package; on Windows install
  the current LTS series (3.5.x, supported until April 2030). CMake refuses
  anything older than 3.0 and warns on Windows below 3.5, because 3.0 to
  3.4 are out of upstream support.
* The prebuilt `binaries*` folders of the old COMP_hack releases contain the
  old versions of these three libraries; the build stops if one is present.

**Not bundled:** `mbedtls.zip`. It is only used with the non-default
`-DUSE_MBED_TLS=ON` option, and no surviving copy was found.

## Cleanup (2026-11-30)

Removed because nothing in the main build, the scripts or the docs used them:

* `deps/openssl.zip` (OpenSSL 1.0.1t source).
* The standalone libcomp build: `libcomp/standalone.cmake`, `libcomp/cmake/`,
  `libcomp/ci/`, `libcomp/coveralls-cmake/` and `libcomp/deps/` (copies of
  sqlite3 and sqrat; the build uses the ones in `deps/`). libcomp is only
  built from the repository root now.
* `.idea/` (one developer's IDE settings).
* Web root: the unreferenced jQuery 3.2.1 copies, and the parts of jsSHA and
  jQuery UI that no page loads (tests, minified duplicates, demo page).

## Web root libraries (2026-11-30)

`contrib/webroot/accountmanager` used jQuery 1.12.4, jQuery UI 1.12.1 and
jsSHA 2.3.1 (all 2016). Replaced with the files published on npm:

| Library | Now | Files kept |
|---|---|---|
| jQuery | 4.1.0 | `dist/jquery.min.js` |
| jQuery UI | 1.14.2, trontastic theme | `dist/jquery-ui.min.js`, `dist/themes/trontastic/jquery-ui.min.css` and `images/` |
| jsSHA | 3.3.3 | `dist/sha512.js` (also used by `portal/`) |

## SQLite and MariaDB Connector/C (2026-12-01)

| Library | Was | Now | Source |
|---|---|---|---|
| SQLite (`deps/sqlite3/`) | 3.31.1 (2020) | **3.54.1** (2026-10-16) | github.com/sqlite/sqlite tag `version-3.54.1`; amalgamation made with `configure && make sqlite3.c`. The SHA3-256 of `sqlite3.c` (`e2b869d3003b33c942b7dd7063604fbc53553e1b66609570df39b9b7b558ee81`) matches the one published on sqlite.org for this release |
| MariaDB Connector/C (`deps/mariadb.zip`) | 3.0.6 (2019, comp_hack fork) | **3.4.11** (2026-09-22) | github.com/mariadb-corporation/mariadb-connector-c tag `v3.4.11` (be67a4fc), `git archive` of the whole tree |

```
2a66aea8349ec50a6e25b3728c67f636283f96cc67f76ca6b690194dc6cccf67  mariadb.zip
```

Notes on the connector:

* Built as a static library with all password plugins compiled in
  (native, ed25519, caching_sha2, sha256, parsec, dialog, clear), OpenSSL
  for TLS on every platform, the project's zlib, no tests/tools/curl.
* One patch (`cmake/patches/mariadb.cmake`): with MSVC the connector
  always switched to the static C runtime; it now follows
  `USE_STATIC_RUNTIME` like the old fork did.
* On Windows it needs `crypt32` and `bcrypt`, added to libcomp's link list.
* **Behaviour change handled in code:** 3.4 verifies the server certificate
  by default and refuses servers without TLS, which would break every
  existing local database setup. `DatabaseMariaDB` now sets this
  explicitly from two new `MariaDBConfig` options: `RequireTLS` (default
  false: unencrypted allowed, meant for a database on the same machine; a
  warning is logged when the host is not local) and `TLSCACertificate`
  (CA file used to verify the server). For loopback addresses the
  connector itself only checks the certificate chain when a CA file is
  given.
