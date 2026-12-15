#!/usr/bin/env python3
"""Generate cmsis-st-<series> and st-hal-<series> ports for every STM32 series
ST ships as mirrored GitHub repositories (cmsis_device_<series> /
stm32<series>xx_hal_driver).

For each series: resolve the repository spelling (ST is migrating underscore
to hyphen names), pick the highest vX.Y.Z tag, download the tarball once
(SHA512 + parsing), extract the ordered device-macro ladder from
Include/stm32<series>xx.h, scan the startup templates, then render the port
files from scripts/st-templates. Existing port directories are never
overwritten. Resolved metadata is written to tmp/st-series/generated.json for
the verification scripts.

Pure stdlib; run from the repository root:
    python -I scripts/generate-st-ports.py [--series f0,c0,...] [--dry-run]
"""

import argparse
import hashlib
import json
import re
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
from pathlib import Path

ORG = "STMicroelectronics"
REPO_ROOT = Path(__file__).resolve().parent.parent
TEMPLATE_DIR = REPO_ROOT / "scripts" / "st-templates"
CACHE_DIR = Path(tempfile.gettempdir()) / "st-ports-cache"
SIDECAR = REPO_ROOT / "tmp" / "st-series" / "generated.json"

# per-series spec: cpu/fpu/abi are the family-typical defaults baked into the
# cmsis CMakeLists (overridable through CMSIS_ST_CPU/FPU/FLOAT_ABI); the
# triplets' toolchain stays the authoritative flag source. dual cores pick
# the core through CMSIS_ST_CPU instead.
class Series:
    def __init__(self, x, cpu, fpu, abi, dual=False, startup_suffix=""):
        self.x = x
        self.cpu = cpu
        self.fpu = fpu
        self.abi = abi
        self.dual = dual
        # WB ships every startup file as startup_<device>_cm4.s (the repo is
        # written from the Cortex-M4 application-core perspective — even the
        # M0+-only WB1x devices, whose startup is generic Thumb code)
        self.startup_suffix = startup_suffix
        self.cmsis_repos = [f"cmsis_device_{x}", f"cmsis-device-{x}"]
        self.hal_repos = [f"stm32{x}xx_hal_driver", f"stm32{x}xx-hal-driver"]


SPEC = [
    Series("f0", "cortex-m0", "auto", "soft"),
    Series("f2", "cortex-m3", "auto", "soft"),
    Series("f3", "cortex-m4", "fpv4-sp-d16", "hard"),
    Series("f7", "cortex-m7", "fpv5-sp-d16", "hard"),
    Series("l0", "cortex-m0plus", "auto", "soft"),
    Series("l1", "cortex-m3", "auto", "soft"),
    Series("l4", "cortex-m4", "fpv4-sp-d16", "hard"),
    Series("l5", "cortex-m33", "fpv5-sp-d16", "hard"),
    Series("c0", "cortex-m0plus", "auto", "soft"),
    Series("h5", "cortex-m33", "fpv5-sp-d16", "hard"),
    Series("u0", "cortex-m0plus", "auto", "soft"),
    Series("u5", "cortex-m33", "fpv5-sp-d16", "hard"),
    Series("wb", "cortex-m4", "fpv4-sp-d16", "hard", startup_suffix="_cm4"),
    # the WL's Cortex-M4 application core carries no FPU (__FPU_PRESENT = 0 in
    # the device headers — hard-float code trips core_cm4.h's #error)
    Series("wl", "cortex-m4", "auto", "soft", dual=True),
]


def run_git(args):
    result = subprocess.run(["git"] + args, capture_output=True, text=True, timeout=120)
    if result.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} failed: {result.stderr.strip()}")
    return result.stdout


def resolve_repo(candidates):
    for repo in candidates:
        try:
            refs = run_git(["ls-remote", f"https://github.com/{ORG}/{repo}.git"])
        except (RuntimeError, subprocess.TimeoutExpired):
            continue
        if refs.strip():
            return repo, refs
    raise RuntimeError(f"none of the repository spellings resolved: {candidates}")


def latest_tag(refs):
    tags = {}
    for line in refs.splitlines():
        sha, _, ref = line.partition("\t")
        match = re.match(r"^refs/tags/(v\d+(?:\.\d+)+)(\^{})?$", ref)
        if not match:
            continue
        tag, peeled = match.group(1), match.group(2) is not None
        version = tuple(int(part) for part in tag[1:].split("."))
        entry = tags.setdefault(tag, {"version": version, "commit": sha})
        if peeled:
            entry["commit"] = sha
    if not tags:
        raise RuntimeError("no vX.Y.Z tags found")
    tag = max(tags, key=lambda t: tags[t]["version"])
    return tag, tags[tag]["commit"]


def head_branch(repo):
    out = run_git(["ls-remote", "--symref", f"https://github.com/{ORG}/{repo}.git", "HEAD"])
    match = re.search(r"ref: refs/heads/(\S+)", out)
    return match.group(1) if match else "master"


def fetch_tarball(repo, commit):
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    cache = CACHE_DIR / f"{repo}-{commit[:12]}.tar.gz"
    if not cache.exists():
        url = f"https://github.com/{ORG}/{repo}/archive/{commit}.tar.gz"
        with urllib.request.urlopen(url, timeout=120) as response, open(cache, "wb") as out:
            out.write(response.read())
    data = cache.read_bytes()
    return hashlib.sha512(data).hexdigest(), data


def tar_members(data):
    """member paths with the leading '<repo>-<sha>/' component stripped; the
    TarFile stays open on its in-memory buffer for later reads"""
    import io

    tar = tarfile.open(fileobj=io.BytesIO(data), mode="r:gz")
    members = {}
    for member in tar.getmembers():
        if not member.isfile():
            continue
        stripped = member.name.split("/", 1)[1] if "/" in member.name else member.name
        members[stripped] = member
    return tar, members


def read_member(tar, path):
    handle = tar.extractfile(path)
    return handle.read().decode("utf-8", errors="replace") if handle else ""


def parse_ladder(text, series):
    pattern = re.compile(rf"defined\s*\(\s*(STM32{series.upper()}[0-9A-Za-z]+)\s*\)")
    macros, seen = [], set()
    for match in pattern.finditer(text):
        macro = match.group(1)
        if macro not in seen:
            seen.add(macro)
            macros.append(macro)
    return macros


def scan_startups(members, macros):
    """map each macro to the cores its upstream startup file covers, and
    resolve ladder macros without a dedicated startup file: first to the
    same-number sibling with an 'xx' suffix (the legacy STM32F048x6 macro
    reuses startup_stm32f048xx.s — ST appends such macros at the ladder's
    end, so 'nearest lower' would be wrong), then to the nearest lower
    macro that has a file"""
    stems = {Path(p).stem for p in members if re.search(r"(^|/)startup_stm32.*\.s$", p)}
    plain = {m for m in macros if f"startup_{m.lower()}" in stems}
    cm4 = {m for m in macros if f"startup_{m.lower()}_cm4" in stems}
    m0plus = {m for m in macros if f"startup_{m.lower()}_cm0plus" in stems}
    have = plain | cm4 | m0plus
    aliases = {}
    for index, macro in enumerate(macros):
        if macro in have:
            continue
        number = re.match(r"^(STM32[A-Z]+\d+)", macro).group(1)
        siblings = [m for m in macros if m.startswith(number) and m in have]
        for lower in sorted(siblings, key=len, reverse=True) + list(reversed(macros[:index])):
            if lower in have:
                aliases[macro] = lower
                break
        else:
            raise RuntimeError(f"{macro} has no startup file and no macro to reuse")
    return plain, cm4, m0plus, aliases


def find_license(members):
    for name in ("LICENSE.md", "License.md"):
        if name in members:
            return name
    raise RuntimeError("no LICENSE.md / License.md at the repository root")


def example_macro(macros):
    for macro in reversed(macros):
        if macro.endswith("xx"):
            return macro
    return macros[-1]


def render(template, values):
    text = template
    for key, value in values.items():
        text = text.replace("{{" + key + "}}", value)
    leftover = re.search(r"\{\{\w+\}\}", text)
    if leftover:
        raise RuntimeError(f"unresolved placeholder {leftover.group(0)}")
    return text


def block(lines):
    return "".join(line + "\n" for line in lines)


def cmake_list(names):
    return "".join(f"    {name}\n" for name in names)


def core_block_cmsis(spec):
    if spec.dual:
        return block([
            "# core selection for the library build, passed explicitly as CMSIS_ST_CPU —",
            "# ARM_NONE_EABI_CPU is never read in the project directly, and every",
            "# core-compatibility check (Cortex-M4 application core vs Cortex-M0+ radio",
            "# core) lives in the CMakeLists. FPU/ABI flags stay with the triplet's",
            "# toolchain, which injects them into every port build.",
            'if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")',
            '    if(NOT "${ARM_NONE_EABI_CPU}" MATCHES "^cortex-m(4|0plus)$")',
            "        message(",
            "            FATAL_ERROR",
            '            "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\\n"',
            '            "Please configure the target to cortex-m4, or cortex-m0plus for the radio core of the dual-core devices."',
            "        )",
            "    endif()",
            '    list(APPEND ST_CMSIS_OPTIONS "-DCMSIS_ST_CPU=${ARM_NONE_EABI_CPU}")',
            "endif()",
        ])
    return block([
        "# core validation (ARM_NONE_EABI_* are cache variables defined by",
        "# arm-none-eabi-config.cmake, which the triplet includes)",
        'if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")',
        f'    if(NOT "${{ARM_NONE_EABI_CPU}}" STREQUAL "{spec.cpu}")',
        '        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\\n" '
        f'"Please configure the target to {spec.cpu}.")',
        "    endif()",
        "endif()",
    ])


def core_block_hal(spec):
    if spec.dual:
        comment = [
            "# core validation only — the triplet's toolchain injects the ARM_NONE_EABI_*",
            "# flags into every port build. The HAL/LL drivers target the Cortex-M4",
            "# application core; the Cortex-M0+ radio core does not use them.",
        ]
        check = 'cortex-m4'
        message = "Please configure the target to cortex-m4."
    else:
        comment = [
            "# core validation only — the triplet's toolchain injects the ARM_NONE_EABI_*",
            "# flags into every port build (ARM_NONE_EABI_* are cache variables defined",
            "# by arm-none-eabi-config.cmake, which the triplet includes)",
        ]
        check = spec.cpu
        message = f"Please configure the target to {spec.cpu}."
    return block(comment + [
        'if(DEFINED ARM_NONE_EABI_CPU AND NOT "ARM_NONE_EABI_CPU" STREQUAL "")',
        f'    if(NOT "${{ARM_NONE_EABI_CPU}}" STREQUAL "{check}")',
        '        message(FATAL_ERROR "ARM_NONE_EABI_CPU is ${ARM_NONE_EABI_CPU}.\\n" '
        f'"{message}")',
        "    endif()",
        "endif()",
    ])


def write_port(port_dir, files, dry_run):
    if (port_dir / "vcpkg.json").exists():
        print(f"  SKIP {port_dir.name} (already exists, never overwritten)")
        return False
    if not dry_run:
        if port_dir.exists():
            if any(port_dir.iterdir()):
                raise RuntimeError(
                    f"{port_dir} exists without vcpkg.json but is not empty — refusing to touch it"
                )
            port_dir.rmdir()
        port_dir.mkdir(parents=True)
        for name, content in files.items():
            (port_dir / name).write_text(content, encoding="utf-8", newline="\n")
    print(f"  {'WOULD WRITE' if dry_run else 'WROTE'} {port_dir.name} ({len(files)} files)")
    return True


def generate_cmsis_port(spec, meta, dry_run):
    x, xu = spec.x, spec.x.upper()
    tar, members = meta["cmsis_tar"]
    macros = meta["macros"]
    system_file = f"Source/Templates/system_stm32{x}xx.c"
    if system_file not in members:
        raise RuntimeError(f"{system_file} missing from the tarball")
    has_ld = any(p.endswith(".ld") and p.startswith("Source/Templates/") for p in members)

    feature_table = "".join(f"        {m.lower()} {m}\n" for m in macros)
    aliases = meta["startup_aliases"]
    if aliases:
        alias_lines = [
            "# ladder macros without a dedicated startup file reuse the nearest lower",
            "# device's startup (same memory map, ST convention)"
        ]
        for macro in sorted(aliases):
            alias_lines += [
                f'if(_st_startup_device STREQUAL "{macro.lower()}")',
                f'    set(_st_startup_device "{aliases[macro].lower()}")',
                "endif()",
            ]
        alias_block_text = block(alias_lines) + "\n"
    else:
        alias_block_text = ""
    example = example_macro(macros)
    values = {
        "X": x,
        "XU": xu,
        "CMSIS_REPO": meta["cmsis_repo"],
        "VERSION": meta["version"],
        "CPU": spec.cpu,
        "FPU": spec.fpu,
        "ABI": spec.abi,
        "REF": meta["cmsis_commit"],
        "REF_COMMENT": f"v{meta['version']}",
        "SHA512": meta["cmsis_sha512"],
        "HEAD_REF": meta["cmsis_head"],
        "LICENSE_FILE": meta["cmsis_license"],
        "FEATURE_TABLE": feature_table,
        "MACRO_CASE_EXAMPLE": ", ".join(macros[:2]),
        "EXAMPLE_FEATURE": example.lower(),
        "EXAMPLE_MACRO": example,
        "CORE_BLOCK": core_block_cmsis(spec),
        "DUAL_OPTIONS_NOTE": ", plus the core selection (see below)" if spec.dual else "",
        "SERIES_LIST": cmake_list(macros),
        "STARTUP_ALIASES": alias_block_text,
        "STARTUP_SUFFIX": spec.startup_suffix,
        "SYSTEM_FILE": system_file,
        "LD_PATTERN": ' PATTERN "*.ld"' if has_ld else "",
        "CM4_LIST": cmake_list(meta["cm4_devices"]) if spec.dual else "",
        "M0PLUS_LIST": cmake_list(meta["m0plus_devices"]) if spec.dual else "",
        "PLAIN_LIST": cmake_list(sorted(meta["plain_startups"])) if spec.dual else "",
        "CONFIG_DUAL_NOTE": " and its core compile definition" if spec.dual else "",
        "USAGE_DUAL_NOTE": (
            "\nFor the dual-core devices pick the core through the triplet's\n"
            "ARM_NONE_EABI_CPU (cortex-m4 application core, cortex-m0plus radio\n"
            "core); the startup file of the selected core is compiled."
            if spec.dual
            else ""
        ),
    }
    templates = {
        "portfile.cmake": ("cmsis/portfile.cmake.in", None),
        "CMakeLists.txt": (
            "cmsis/CMakeLists.dual.txt.in" if spec.dual else "cmsis/CMakeLists.single.txt.in",
            None,
        ),
        f"cmsis-st-{x}Config.cmake.in": ("cmsis/Config.cmake.in", None),
        "usage": ("cmsis/usage.in", None),
    }
    files = {}
    for out_name, (template_name, _) in templates.items():
        files[out_name] = render((TEMPLATE_DIR / template_name).read_text(encoding="utf-8"), values)

    features = {m.lower(): {"description": f"{m} devices"} for m in macros}
    features["startup"] = {
        "description": f"Compile the highest selected series' startup file into the single "
        f"static library (unofficial::st::cmsis::{x})"
        + (
            "; each core of the dual-core devices has its own startup file, selected through CMSIS_ST_CPU"
            if spec.dual
            else ""
        )
    }
    features["system"] = {
        "description": f"Compile system_stm32{x}xx.c into the single static library "
        f"(unofficial::st::cmsis::{x})"
    }
    manifest = {
        "name": f"cmsis-st-{x}",
        "version": meta["version"],
        "description": f"ST STM32{xu} Series CMSIS Device: device headers, system and startup templates",
        "homepage": f"https://github.com/{ORG}/{meta['cmsis_repo']}",
        "license": "Apache-2.0",
        "supports": "arm",
        "dependencies": [
            "cmsis-6",
            {"name": "vcpkg-cmake", "host": True},
            {"name": "vcpkg-cmake-config", "host": True},
        ],
        "features": {key: features[key] for key in sorted(features)},
    }
    files["vcpkg.json"] = json.dumps(manifest, indent=2, ensure_ascii=False) + "\n"
    return write_port(REPO_ROOT / "ports" / f"cmsis-st-{x}", files, dry_run)


def generate_hal_port(spec, meta, dry_run):
    x, xu = spec.x, spec.x.upper()
    tar, members = meta["hal_tar"]
    conf = f"Inc/stm32{x}xx_hal_conf_template.h"
    if conf not in members:
        raise RuntimeError(f"{conf} missing from the tarball")
    ll_count = meta["ll_count"]
    example = example_macro(meta["macros"])
    values = {
        "X": x,
        "XU": xu,
        "HAL_REPO": meta["hal_repo"],
        "VERSION": meta["hal_version"],
        "REF": meta["hal_commit"],
        "REF_COMMENT": f"v{meta['hal_version']}",
        "SHA512": meta["hal_sha512"],
        "HEAD_REF": meta["hal_head"],
        "LICENSE_FILE": meta["hal_license"],
        "EXAMPLE_FEATURE": example.lower(),
        "EXAMPLE_MACRO": example,
        "CORE_BLOCK": core_block_hal(spec),
        "POLICY_COMMENT": (
            f" — STM32{xu} allows exactly ONE series feature there\n"
            "# (mixed selections can lack peripherals)."
        ),
        "POLICY_USAGE": "select exactly ONE series feature (mixed selections can lack peripherals).",
        "LL_NOTE": (
            f" This series has no LL drivers upstream; unofficial::st::ll::{x} is an empty "
            "placeholder target for uniformity."
            if ll_count == 0
            else ""
        ),
    }
    files = {
        "portfile.cmake": render((TEMPLATE_DIR / "hal/portfile.cmake.in").read_text(encoding="utf-8"), values),
        "CMakeLists.txt": render((TEMPLATE_DIR / "hal/CMakeLists.txt.in").read_text(encoding="utf-8"), values),
        f"st-hal-{x}Config.cmake.in": render((TEMPLATE_DIR / "hal/Config.cmake.in").read_text(encoding="utf-8"), values),
        "usage": render((TEMPLATE_DIR / "hal/usage.in").read_text(encoding="utf-8"), values),
    }
    manifest = {
        "name": f"st-hal-{x}",
        "version": meta["hal_version"],
        "description": f"ST STM32{xu} Series HAL Drivers: peripheral abstraction layer sources and headers",
        "homepage": f"https://github.com/{ORG}/{meta['hal_repo']}",
        "license": "Apache-2.0",
        "supports": "arm",
        "dependencies": [
            f"cmsis-st-{x}",
            {"name": "vcpkg-cmake", "host": True},
            {"name": "vcpkg-cmake-config", "host": True},
        ],
        "features": {"assert": {"description": "Enable full assert"}},
    }
    files["vcpkg.json"] = json.dumps(manifest, indent=2, ensure_ascii=False) + "\n"
    return write_port(REPO_ROOT / "ports" / f"st-hal-{x}", files, dry_run)


def resolve_series(spec):
    print(f"[{spec.x}] resolving repositories ...")
    cmsis_repo, cmsis_refs = resolve_repo(spec.cmsis_repos)
    hal_repo, hal_refs = resolve_repo(spec.hal_repos)
    cmsis_tag, cmsis_commit = latest_tag(cmsis_refs)
    hal_tag, hal_commit = latest_tag(hal_refs)
    print(f"  cmsis {cmsis_repo} {cmsis_tag} / hal {hal_repo} {hal_tag}")

    cmsis_sha, cmsis_data = fetch_tarball(cmsis_repo, cmsis_commit)
    hal_sha, hal_data = fetch_tarball(hal_repo, hal_commit)
    cmsis_tar, cmsis_members = tar_members(cmsis_data)
    hal_tar, hal_members = tar_members(hal_data)

    header = f"Include/stm32{spec.x}xx.h"
    if header not in cmsis_members:
        raise RuntimeError(f"{header} missing from the tarball")
    macros = parse_ladder(read_member(cmsis_tar, cmsis_members[header]), spec.x)
    if not macros:
        raise RuntimeError("no device macros parsed from the ladder")
    plain, cm4, m0plus, aliases = scan_startups(cmsis_members, macros)
    if spec.dual:
        m0plus_only = m0plus - cm4 - plain
        cm4_devices = sorted((cm4 | plain) - m0plus_only)
        m0plus_devices = sorted(m0plus)
        dual_macros = sorted(cm4 & m0plus)
        print(f"  {len(macros)} macros: {len(cm4_devices)} cm4-capable, "
              f"{len(m0plus_only)} m0plus-only, {len(dual_macros)} dual-core")
        if aliases:
            raise RuntimeError(f"dual-core startup aliases not supported yet: {aliases}")
    else:
        print(f"  {len(macros)} macros" + (f", startup aliases: {aliases}" if aliases else ""))

    meta = {
        "cmsis_repo": cmsis_repo, "cmsis_commit": cmsis_commit, "cmsis_sha512": cmsis_sha,
        "cmsis_head": head_branch(cmsis_repo), "cmsis_license": find_license(cmsis_members),
        "hal_repo": hal_repo, "hal_commit": hal_commit, "hal_sha512": hal_sha,
        "hal_head": head_branch(hal_repo), "hal_license": find_license(hal_members),
        "macros": macros, "cm4_devices": sorted(cm4 | plain),
        "m0plus_devices": sorted(m0plus), "plain_startups": sorted(plain),
        "startup_aliases": aliases,
        "ll_count": sum(1 for p in hal_members if re.match(rf"Src/stm32{spec.x}xx_ll_.*\.c$", p)),
    }
    # both ports must carry the same upstream version for the manifest? No —
    # cmsis and hal release independently; keep each version with its repo.
    meta["version"] = cmsis_tag[1:]
    meta["hal_version"] = hal_tag[1:]
    meta["cmsis_tar"] = (cmsis_tar, cmsis_members)
    meta["hal_tar"] = (hal_tar, hal_members)
    return meta


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--series", help="comma-separated series filter (f0,c0,...)")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    selected = SPEC
    if args.series:
        wanted = {s.strip() for s in args.series.split(",") if s.strip()}
        unknown = wanted - {s.x for s in SPEC}
        if unknown:
            sys.exit(f"unknown series: {sorted(unknown)}")
        selected = [s for s in SPEC if s.x in wanted]

    sidecar = {}
    for spec in selected:
        meta = resolve_series(spec)
        generate_cmsis_port(spec, meta, args.dry_run)
        generate_hal_port(spec, meta, args.dry_run)
        sidecar[spec.x] = {
            "cpu": spec.cpu, "fpu": spec.fpu, "abi": spec.abi, "dual": spec.dual,
            "startup_suffix": spec.startup_suffix,
            "cmsis_repo": meta["cmsis_repo"], "cmsis_version": meta["version"],
            "hal_repo": meta["hal_repo"], "hal_version": meta["hal_version"],
            "macros": meta["macros"], "example_feature": example_macro(meta["macros"]).lower(),
            "cm4_devices": meta["cm4_devices"], "m0plus_devices": meta["m0plus_devices"],
            "plain_startups": meta["plain_startups"], "ll_count": meta["ll_count"],
        }

    if not args.dry_run:
        SIDECAR.parent.mkdir(parents=True, exist_ok=True)
        SIDECAR.write_text(json.dumps(sidecar, indent=2) + "\n", encoding="utf-8")
        print(f"metadata written to {SIDECAR}")
    print("done")


if __name__ == "__main__":
    main()
