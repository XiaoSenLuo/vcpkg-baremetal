# formatter.ps1 - format all CMake and vcpkg manifest files in this repository:
#   - CMake (CMakeLists.txt, *.cmake, *.cmake.in) with gersemi
#   - JSON manifests (vcpkg*.json: vcpkg.json, vcpkg-configuration.json,
#     vcpkg-<version>.json) with jq
# The tmp/ and test/ directories are skipped (upstream clones, scratch area),
# and so is scripts/st-templates (port-file templates with {{placeholders}}
# that are not valid CMake).
# The vcpkg helper commands (vcpkg_from_github, ...) are made known to gersemi
# through their definitions in <vcpkg-root>\scripts\cmake.
#
# Usage: powershell -ExecutionPolicy Bypass -File formatter.ps1 [-VcpkgRoot <path>]

param(
    # vcpkg installation root whose scripts\cmake\*.cmake files provide the
    # helper-command definitions for gersemi's --definitions
    [string]$VcpkgRoot = $env:VCPKG_ROOT
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command gersemi -ErrorAction SilentlyContinue)) {
    Write-Host "gersemi not found on PATH (pip install gersemi / scoop install gersemi)" -ForegroundColor Red
    exit 1
}
if (-not (Get-Command jq -ErrorAction SilentlyContinue)) {
    Write-Host "jq not found on PATH (scoop install jq)" -ForegroundColor Red
    exit 1
}
if (-not (Get-Command dos2unix -ErrorAction SilentlyContinue)) {
    Write-Host "dos2unix not found on PATH (scoop install dos2unix)" -ForegroundColor Red
    exit 1
}

$vcpkgDefinitions = Join-Path $VcpkgRoot "scripts\cmake"
if (-not (Test-Path $vcpkgDefinitions)) {
    Write-Host "vcpkg definitions not found under '$vcpkgDefinitions' (pass -VcpkgRoot <path> or set VCPKG_ROOT)" -ForegroundColor Red
    exit 1
}

# vcpkg helper-command definitions for gersemi: the core ones live in
# scripts\cmake, the utility-port ones (vcpkg_cmake_*, vcpkg_make_*) in
# their ports' directories; the repository's own vcpkg-cargo functions
# round it off. Missing optional sources are skipped.
#
# gersemi resolves command schemas as (--definitions) > (extensions) >
# (builtins), so vcpkg_check_features.cmake is left out of the definition
# files: its plain cmake_parse_arguments schema would shadow the
# pair-per-line FEATURES formatting from scripts\gersemi-extension.py.
$gersemiExtension = Join-Path $PSScriptRoot "scripts\gersemi-extension.py"
$vcpkgCoreDefinitions = Get-ChildItem $vcpkgDefinitions -Filter *.cmake |
    Where-Object { $_.Name -ne "vcpkg_check_features.cmake" } |
    Select-Object -ExpandProperty FullName

$definitionSources = $vcpkgCoreDefinitions + @(
    (Join-Path $VcpkgRoot "ports\vcpkg-cmake"),
    (Join-Path $VcpkgRoot "ports\vcpkg-cmake-config"),
    (Join-Path $VcpkgRoot "ports\vcpkg-cmake-get-vars"),
    (Join-Path $VcpkgRoot "ports\vcpkg-make"),
    (Join-Path $PSScriptRoot "ports\vcpkg-cargo\vcpkg_cargo.cmake")
) | Where-Object { Test-Path $_ }

$excludeDirs = @("tmp", "test", "st-templates")

$allFiles = Get-ChildItem -Path $PSScriptRoot -Recurse -File |
    Where-Object {
        # skip files below any tmp/ or test/ directory at any depth
        $rel = $_.FullName.Substring($PSScriptRoot.Length).TrimStart("\", "/")
        -not ($rel -split "[\\/]" | Where-Object { $excludeDirs -contains $_ })
    }

$cmakeFiles = @($allFiles | Where-Object {
        $_.Name -eq "CMakeLists.txt" -or
        $_.Name -like "*.cmake" -or
        $_.Name -like "*.cmake.in"
    })
$jsonFiles = @($allFiles | Where-Object { $_.Name -like "vcpkg*.json" })

if (-not $allFiles) {
    Write-Host "no CMake/manifest files found"
    exit 0
}

# --- gersemi: CMake files ---
if ($cmakeFiles.Count -gt 0) {
    $paths = @($cmakeFiles | ForEach-Object { $_.FullName })

    # remember the content so we can report which files actually changed
    # (gersemi rewrites every file it is given)
    $before = @{}
    foreach ($p in $paths) {
        $before[$p] = (Get-FileHash -Path $p -Algorithm MD5).Hash
    }

    # --definitions gives gersemi the vcpkg helper-command definitions so it
    # formats them keyword-aware (cmake_parse_arguments-derived) instead of
    # warning about unknown commands. gersemi requires a `--` separator
    # between --definitions sources and the files to format.
    $ErrorActionPreference = "Continue"
    $gersemiArgs = @(
        # --in-place: write in place; --no-cache: gersemi's default cache
        # marks files as "already formatted" by path and then passes edited
        # files through unchanged, so it must be off for a formatter that
        # runs again after edits
        "--in-place",
        "--no-cache",
        "--line-length",
        "120",
        "--indent",
        "4",
        "--list-expansion",
        "favour-inlining",
        "--extensions",
        $gersemiExtension,
        "--definitions",
        $definitionSources,
        "--",
        $paths
    )
    & gersemi @gersemiArgs | Out-Null
    $gersemiExit = $LASTEXITCODE
    $ErrorActionPreference = "Stop"
    if ($gersemiExit -ne 0) {
        Write-Host "gersemi failed with exit code $gersemiExit" -ForegroundColor Red
        exit 1
    }

    $changed = foreach ($p in $paths) {
        if ($before[$p] -ne (Get-FileHash -Path $p -Algorithm MD5).Hash) { $p }
    }

    Write-Host "gersemi: $($paths.Count) CMake files formatted, $($changed.Count) changed"
    $changed | ForEach-Object { Write-Host "  changed: $_" }
}

# --- jq: vcpkg manifest JSON files ---
if ($jsonFiles.Count -gt 0) {
    # jq keeps the key order (the manifests are hand-ordered in vcpkg's
    # canonical order) and writes 2-space-indented UTF-8. jq has no in-place
    # mode, so each file goes through a temp file; the redirection runs via
    # cmd so PowerShell does not re-encode jq's UTF-8 output.
    $jsonChanged = 0
    foreach ($jf in $jsonFiles) {
        $before = (Get-FileHash -Path $jf.FullName -Algorithm MD5).Hash
        $tmp = "$($jf.FullName).jq-tmp"
        $ErrorActionPreference = "Continue"
        cmd /c "jq . ""$($jf.FullName)"" > ""$tmp"""
        $jqExit = $LASTEXITCODE
        $ErrorActionPreference = "Stop"
        if ($jqExit -ne 0 -or -not (Test-Path $tmp)) {
            Write-Host "jq failed on $($jf.FullName)" -ForegroundColor Red
            if (Test-Path $tmp) { Remove-Item $tmp -Force }
            exit 1
        }
        # this Windows jq build emits CRLF; the repository normalizes all text
        # files to LF (.gitattributes)
        dos2unix -q $tmp
        $after = (Get-FileHash -Path $tmp -Algorithm MD5).Hash
        if ($after -ne $before) {
            $jsonChanged++
            Write-Host "  changed: $($jf.FullName)"
        }
        Move-Item -Path $tmp -Destination $jf.FullName -Force
    }
    Write-Host "jq: $($jsonFiles.Count) JSON manifests formatted, $jsonChanged changed"
}
