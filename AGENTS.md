# vcpkg repository instructions

## Port patches

- Create or refresh patch files with `git diff --output=<patch-file> ...`, not shell output redirection. This preserves exact line endings, including CRLF bytes in patch hunks.

See also [patching](docs\produce-package\patching-example.md)

## Exported targets

- Ports whose CMakeLists.txt is written by this overlay (upstream has no CMake packaging) MUST name their exported targets inside the `unofficial::` namespace (vcpkg convention for non-upstream exports). Hard rule. export examples:
  - cmsis-6 → `unofficial::cmsis-6::core`
  - cmsis-st-f4 → `unofficial::st::cmsis::f4`
  - cmsis-st-g0 → `unofficial::st::cmsis::g0`
  - st-hal-f4 → `unofficial::st::hal::f4`
  - st-hal-g0 → `unofficial::st::hal::g0`
  - picolibc → `unofficial::picolibc`
  - cmock → `unofficial::cmock::cmock`
- When upstream itself ships a proper CMake package (its own Config/Targets export), keep the upstream namespace unchanged.
- Intentional deviation from the official rule ("Add CMake exports in an unofficial- namespace", docs/concepts/maintainer-guide.md): the official docs additionally prefix the config name (`find_package(unofficial-<port>)`), but this overlay keeps plain port names (`find_package(cmsis-6)`, `vcpkg_cmake_config_fixup(PACKAGE_NAME <port>)`). The `unofficial::` target namespace already isolates collisions; a config rename would churn every consumer for no practical risk. Do not "fix" this without asking.

## Host tools installed by other ports

- Reference a tool installed by a tool port (e.g. `vcpkg-tool-ruby`) by its canonical fixed path, the same contract official ports use for glib's or protobuf's tools: `${CURRENT_HOST_INSTALLED_DIR}/tools/<name>/<tool>${VCPKG_HOST_EXECUTABLE_SUFFIX}`. Hard rule: no globbing for it.
- Version selection is the dependency resolver's job (one version per installed tree), never the filesystem's: tool ports MUST NOT version their `tools/` directory names, and consumers MUST NOT glob `tools/<name>-*`.
- Launcher scripts that are not exes do not take `VCPKG_HOST_EXECUTABLE_SUFFIX` (RubyInstaller ships `gem.cmd`, not `gem.exe`).
- Consumer-side package configs locate such tools with `find_program()` hints over `${VCPKG_INSTALLED_DIR}/*/tools/<name>/bin`, overridable through an explicit variable.

## Formatting

- After a port is written and passes its tests, run `formatter.ps1` once to format the new files.

---

## General vcpkg rules (digest of `docs/`)

Condensed from `docs/concepts/maintainer-guide.md`, `docs/concepts/*`, `docs/reference/*`, and `docs/produce-package/*`. When this digest and those files disagree, the docs are authoritative.

### Port anatomy

- A port is a directory containing **both** `vcpkg.json` and `portfile.cmake` (`CONTROL` files are obsolete). Patches, `usage`, and port-config scripts live in the same directory.
- This repository is consumed as an **overlay** (`--overlay-ports=`); overlay ports bypass the registry version database entirely. A port only needs the version machinery below when published in a git registry:
  - `versions/<first-letter>-/<port>.json`: a `versions` array, **newest first**, each entry `{ <version field>, "port-version": <int>, "git-tree": "<sha>" }` (or `"path"` for filesystem registries).
  - a matching `versions/baseline.json` `default` entry: `{"default": {"<port>": {"baseline": "<version>", "port-version": <int>}}}`.
  - Generate with `vcpkg x-add-version <port>` (custom registry: `--x-builtin-ports-root=./ports --x-builtin-registry-versions-dir=./versions`; `--all` for every port; `--overwrite-version` to refresh during review) rather than hand-editing.
- Version history is immutable: never edit an existing entry — publish a new `port-version` instead. Removing a port deletes its ports dir and baseline entry but keeps its versions file.
- `port-version` bump rules: packaging-only change (portfile/vcpkg.json/patches) → +1; new upstream version → reset to 0. One bump per PR.
- Curated-registry process rules: one port per PR; no cosmetic-only changes; every port must build on at least one official triplet.

### Port types

| type | what it is | rules |
|---|---|---|
| standard | builds a library from source | the default |
| meta | no build; groups/constrains other ports | e.g. `boost` |
| helper/script | `vcpkg-<name>`; exports CMake functions for other portfiles | `set(VCPKG_POLICY_CMAKE_HELPER_PORT enabled)`; install scripts plus `vcpkg-port-config.cmake` to `share/${PORT}/`; `include_guard(GLOBAL)` at the top of script files; `version-date` recommended |
| tool | installs executables used at build time | written like a standard port, built for `TARGET_TRIPLET`; consumers depend with `"host": true` and read tools from `${CURRENT_HOST_INSTALLED_DIR}/tools/<name>` (see "Host tools" above) |

- Helper ports are consumed as `{"name": ..., "host": true}` dependencies. Helper → helper dependencies must **not** be `host`, and the dependent helper's `vcpkg-port-config.cmake` must `include()` its dependency's `vcpkg-port-config.cmake` so functions propagate transitively.

### vcpkg.json (manifest)

- Strict JSON: no comments, no trailing commas. Run `vcpkg format-manifest --all` before committing.
- `name`: lowercase ASCII letters/digits/hyphens, no leading/trailing hyphen; must unambiguously identify the upstream component (add an `<owner>-` or suite prefix when the bare name is generic).
- Exactly one version field, chosen to match upstream's scheme and kept across updates: `version` (dotted numeric only), `version-semver` (strict SemVer), `version-date` (`YYYY-MM-DD[.n]`, live-at-head projects), `version-string` (anything else; `#` forbidden inside).
- Required: `name`, one version field, `description`. Recommended: `homepage`, `license` (SPDX expression), `supports` (platform expression).
- Dependency object fields: `name`; `host: true` for anything that must run at build time (tools, code generators, helper ports); `default-features: false` — expected on nearly every inter-port dependency, pulling in only what is explicitly needed; `features` (optionally `platform`-gated); `platform`; `version>=` only for documented incompatibilities (`#n` suffix = minimum port-version).
- Features are additive and non-exclusive. Never use a feature to choose between mutually exclusive backends — pick one and let overlays handle the rest.
- Never use a feature as a parameter-passing mechanism. The triplet carries build configuration; a feature carries optional functionality and the dependencies that functionality needs.
- `default-features` provides baseline functionality only; features adding new API stay off by default. Disabling a *transitive* dependency's defaults requires making it a **direct** dependency with `"default-features": false` (classic mode: `[core]`).
- Platform expressions: operators `!`, `&`/`and`, `|`/`,` (the word `or` is invalid, `and` is valid); identifiers include `x86 x64 arm32 arm64 arm64ec wasm32`, `windows mingw uwp linux android osx ios`, and `static` `staticcrt` `native` (`native` = `VCPKG_CROSSCOMPILING` false).

### portfile.cmake authoring flow

Skeleton (CMake project):

```cmake
vcpkg_from_github(
    OUT_SOURCE_PATH SOURCE_PATH
    REPO <owner>/<repo>
    REF <tag-or-commit>            # never a branch
    SHA512 <128 lowercase hex>     # fill with 0, rebuild, copy from the error message
    HEAD_REF <default-branch>
    PATCHES <fix>.patch            # optional
)
vcpkg_check_features(OUT_FEATURE_OPTIONS FEATURE_OPTIONS
    FEATURES <feature> <CMAKE_OPTION> ...
)
vcpkg_cmake_configure(SOURCE_PATH "${SOURCE_PATH}" OPTIONS ${FEATURE_OPTIONS})
vcpkg_cmake_install()
vcpkg_cmake_config_fixup(PACKAGE_NAME "<pkg>")   # only when find_package name != port name
file(REMOVE_RECURSE "${CURRENT_PACKAGES_DIR}/debug/include" "${CURRENT_PACKAGES_DIR}/debug/share")
vcpkg_copy_tools(TOOL_NAMES <tool> AUTO_CLEAN)   # only if the port ships executables
vcpkg_copy_pdbs()
vcpkg_install_copyright(FILE_LIST "${SOURCE_PATH}/LICENSE")
```

Phase rules:

- Source acquisition must go through `vcpkg_from_github/git/gitlab/bitbucket/sourceforge` or `vcpkg_download_distfile` + `vcpkg_extract_source_archive(<out-var> ARCHIVE ...)` — they provide caching, SHA512 verification, and `PATCHES`. For distfiles, name the out-var `ARCHIVE` by convention.
- `REF` and `SHA512` are paired and mandatory; `REF` is a tag or commit, never a branch. All hex strings are lowercase everywhere (`SHA512`, `REF`, `git-tree`).
- Downloading an upstream-merged patch beats carrying a patch file: only from URLs pinned to a full commit ID (never a PR/MR diff URL — content can change); GitHub/GitLab commit-patch URLs additionally need `?full_index=1`.
- Guard optional dependencies with `-DCMAKE_DISABLE_FIND_PACKAGE_<Pkg>=ON` / `-DCMAKE_REQUIRE_FIND_PACKAGE_<Pkg>=ON` (or `vcpkg_check_features` `INVERTED_FEATURES`) so disabled features cannot auto-detect a dependency.
- Turn off `BUILD_TESTS` / `WITH_TESTS` / examples / docs — never built by default.
- Static/shared selection belongs to the triplet (`VCPKG_LIBRARY_LINKAGE`); `vcpkg_cmake_configure` passes `BUILD_SHARED_LIBS` automatically. Map other option names with `string(COMPARE EQUAL "${VCPKG_LIBRARY_LINKAGE}" "static" <var>)`. Never add `CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS`; a library that cannot produce a DLL gets `vcpkg_check_linkage(ONLY_STATIC_LIBRARY)`.
- Keep portfiles short and declarative; delete `vcpkg create` boilerplate comments. Options the project never reads trigger a warning — list them in `MAYBE_UNUSED_VARIABLES` **with a comment** saying when they take effect (an option that never takes effect in any configuration is a bug, e.g. a typo).
- Ship `.pc` files → call `vcpkg_fixup_pkgconfig()`.
- CMake style per `docs/concepts/cmake-style-guide.md`: prefer functions over macros; parse arguments with `cmake_parse_arguments(PARSE_ARGV ...)`; never reference `${ARGV}`/`${ARGN}`; quote every argument containing a `${...}` expansion; internal symbols take `z_vcpkg_`/`Z_VCPKG_` prefixes; public functions never remove parameters.

Build-system families (extra flags go in `OPTIONS`, `OPTIONS_RELEASE`, `OPTIONS_DEBUG`; common arguments — prefix, libdir, shared/static, toolchain — are injected automatically):

| build system | functions | required host dep |
|---|---|---|
| CMake | `vcpkg_cmake_configure`, `vcpkg_cmake_install`, `vcpkg_cmake_build`; export fixup: `vcpkg_cmake_config_fixup` | `vcpkg-cmake` (fixup: `vcpkg-cmake-config`) |
| Meson | `vcpkg_configure_meson`, `vcpkg_install_meson` | — |
| Make/Autotools | `vcpkg_make_configure`, `vcpkg_make_install` | `vcpkg-make` |
| MSBuild | `vcpkg_msbuild_install` | `vcpkg-msbuild` |
| NMake | `vcpkg_install_nmake` | — |
| QMake | `vcpkg_qmake_configure` / `vcpkg_qmake_build` / `vcpkg_qmake_install` | `vcpkg-qmake` |
| GN | `vcpkg_gn_configure`, `vcpkg_gn_install` | `vcpkg-gn` |

- Projects that write into the source tree during configure need `DISABLE_PARALLEL_CONFIGURE` (CMake) or `COPY_SOURCE` (make).
- Use `ADD_BIN_TO_PATH` (`vcpkg_cmake_install`, `vcpkg_install_meson`) when the build executes just-built binaries (code generators).
- Other helpers (see `docs/reference/portfile-function/`): `vcpkg_add_to_path`, `vcpkg_host_path_list`, `vcpkg_list`, `vcpkg_replace_string`, `vcpkg_backup/restore_env_variables`, `vcpkg_execute_required_process(_repeat)`, `vcpkg_execute_build_process`, `vcpkg_acquire_msys`, `vcpkg_find_acquire_program`, `vcpkg_find_fortran`, `vcpkg_cmake_get_vars`.

### Deprecated helpers — always use the replacement

| deprecated | replacement |
|---|---|
| `vcpkg_fail_port_install` | `"supports"` field in vcpkg.json |
| `vcpkg_apply_patches` | `PATCHES` of the acquire/extract function |
| `vcpkg_extract_source_archive_ex` | `vcpkg_extract_source_archive(... ARCHIVE ...)` |
| `vcpkg_configure_cmake` / `vcpkg_build_cmake` / `vcpkg_install_cmake` | `vcpkg_cmake_configure` / `vcpkg_cmake_build` / `vcpkg_cmake_install` |
| `vcpkg_fixup_cmake_targets` | `vcpkg_cmake_config_fixup` |
| `vcpkg_configure_make` / `vcpkg_build_make` / `vcpkg_install_make` | `vcpkg_make_configure` / `vcpkg_make_install` |
| `vcpkg_build_msbuild` / `vcpkg_install_msbuild` / `vcpkg_clean_msbuild` | `vcpkg_msbuild_install` |
| `vcpkg_configure_gn` / `vcpkg_install_gn` | `vcpkg_gn_configure` / `vcpkg_gn_install` |
| `vcpkg_copy_tool_dependencies` | `vcpkg_copy_tools` |

Naming convention: verb-final `vcpkg_<subject>_<verb>` is current; verb-first `vcpkg_<verb>_<subject>` is legacy.

### Portfile variables and script mode

- Provided automatically: `PORT`, `VERSION` (excludes port-version), `TARGET_TRIPLET` / `HOST_TRIPLET`, `CURRENT_PACKAGES_DIR`, `CURRENT_BUILDTREES_DIR`, `CURRENT_INSTALLED_DIR`, `CURRENT_HOST_INSTALLED_DIR`, `VCPKG_LIBRARY_LINKAGE`, `VCPKG_CRT_LINKAGE`.
- Target/host tests: `VCPKG_TARGET_IS_<SYS>` / `VCPKG_HOST_IS_<SYS>`, `VCPKG_CROSSCOMPILING` (when set, never assume built artifacts can be executed).
- Suffix/prefix helpers: `VCPKG_TARGET_EXECUTABLE_SUFFIX`, `VCPKG_HOST_EXECUTABLE_SUFFIX`, `VCPKG_TARGET_{STATIC,SHARED,IMPORT}_LIBRARY_{PREFIX,SUFFIX}`.
- Portfiles run in script mode: `CMAKE_CXX_COMPILER`, `CMAKE_SYSTEM_NAME` etc. are undefined. Test the build host with `CMAKE_HOST_WIN32` and the target via `VCPKG_CMAKE_SYSTEM_NAME`. The portfile process is separate from the project build process.

### Install tree layout

- Release: `include/`, `lib/`, `bin/`. Debug mirrors under `debug/` — but `debug/include` and `debug/share` are forbidden (delete them). Release-only triplets (`VCPKG_BUILD_TYPE=release`) skip debug entirely.
- Executables never live in `bin/` — `vcpkg_copy_tools` moves them to `tools/<port>/`. Runtime tools ship release+debug; build-time tools ship release only.
- `lib/manual-link/` (+ debug): link inputs that must not auto-link (crt0, `main`-defining test runners).
- pkg-config: config-dependent `.pc` in `lib/pkgconfig` (+ debug mirror), config-independent in `share/pkgconfig`; never both for the same file.
- `plugins/<group>/`: runtime-loaded shared libraries.
- `share/<port>/`: `copyright` (mandatory), `usage`, `vcpkg-port-config.cmake` (helper ports).
- No two ports may install the same file path; overly generic header names (`time.h`, `err.h`, ...) must sit in `include/<port>/`.
- Post-build validation enforces all of the above, plus: no exes in `bin`, no DLLs in static builds, no embedded absolute paths (they break binary caching), etc.

### VCPKG_POLICY_* escape hatches

`set(VCPKG_POLICY_<NAME> enabled)` waives exactly one post-build check. Relevant here: `EMPTY_PACKAGE` (meta/helper ports), `EMPTY_INCLUDE_FOLDER` (tool ports), `CMAKE_HELPER_PORT`, `ALLOW_RESTRICTED_HEADERS` (libc replacements, e.g. picolibc), `SKIP_ARCHITECTURE_CHECK` (bare-metal targets), `MISMATCHED_NUMBER_OF_BINARIES` (release-only ports), `SKIP_PKGCONFIG_CHECK`, `SKIP_USAGE_INSTALL_CHECK`. Prefer fixing the layout over enabling a policy.

### Patch policy

- Patches exist for compiler/library/platform compatibility only — never to add features (send those upstream).
- Prefer an upstream option over a patch whenever possible: `-D<cache-variable>=`, MSBuild `/p:` overrides.
- Minimal diffs: never reformat upstream code; disable code with `AND FALSE` / `if(0)` wrappers instead of deleting it; updating an outdated port beats patching it.
- Upstream-relevant patches require notifying upstream and waiting 30 days, except high-confidence cases (already-accepted backports, missing `#include`, disabling tests/examples).
- Creating patch files: see "Port patches" above and `docs/produce-package/patching-example.md`.

### Behavioral hard rules

- No path-dependent behavior: never probe the installed tree for other ports; the only legitimate way to detect a port is declaring a dependency on it (`install a; install b; remove a` must produce the same result as `install b`).
- No vendored dependencies in the user link domain — devendor into real ports (sole exception: fully isolated, e.g. statically linked inside a host-only tool with no leaked symbols).
- No prebuilt-binary ports, except host-only tools, fully link-isolated libraries, or pure data/firmware packages.
- Keep upstream binary names; never rename a DLL after build (breaks its import lib). `foo-config.cmake` renames must be patched in the build system, not `file(RENAME)`d afterward.
- CMake exports we add ourselves use `unofficial-`/`unofficial::` names — see "Exported targets" above.

### usage files

- vcpkg auto-generates usage; inspect with `vcpkg print-usage <port>:<triplet>` (add `--generated` when a custom `usage` exists).
- Generated usage correct → `file(TOUCH "${CURRENT_PACKAGES_DIR}/share/${PORT}/usage-accurate")` to acknowledge and silence the warning.
- Otherwise install a `usage` file from the port dir: `"<port> provides CMake targets:\n\n    find_package(...)..."` — minimal integration steps only, no code dumps.

### Triplets

- The triplet owns build configuration: `VCPKG_TARGET_ARCHITECTURE`, `VCPKG_CRT_LINKAGE`, `VCPKG_LIBRARY_LINKAGE`, `VCPKG_BUILD_TYPE` (`release` = release-only), `VCPKG_CMAKE_SYSTEM_NAME`, `VCPKG_CHAINLOAD_TOOLCHAIN_FILE` (custom toolchains should include the stock one from `scripts/toolchains/` so variables keep flowing), `VCPKG_ENV_PASSTHROUGH`, plus the flags/options variable families.
- Per-port customization inside a triplet is legal: `if(PORT MATCHES ...)` (PORT is already set at triplet load time).
- Community triplets (`triplets/community/`) are not CI-guaranteed. Triplet names: lowercase letters, digits, hyphens.

### Verification workflow

- Verify from a clean state: `vcpkg remove <port>:<triplet>` then a fresh `vcpkg install` — the log must show "Applying patch ..." for every patch and no validation errors.
- Iterate against post-build validation errors; they are the checklist.
- Every feature combination must install: if `[a]` and `[b]` install, so must `[a,b]`.
- Develop patches under `--editable`, then re-verify a normal (non-editable) build.
