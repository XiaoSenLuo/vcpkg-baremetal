"""Install/build test driver. Positive rows go through CMakePresets (which
carry VCPKG_MANIFEST_FEATURES and the ARM_NONE_EABI_* core selection);
negative rows invoke cmake directly with a feature/triplet combination that
must fail, and assert the failure text from the log.

usage: build-test.py [-p PRESET | --all] [--clean]
"""

import argparse
import os
import shutil

import common

VCPKG_ROOT = os.environ.get("VCPKG_ROOT")
VCPKG_TOOLCHAIN = os.path.join(VCPKG_ROOT, "scripts", "buildsystems", "vcpkg.cmake") if VCPKG_ROOT else None

# Case table:
#   Preset rows : name, preset, expect "ok", optional assert_file/assert_no_file
#                 relative to build/<preset>/
#   Raw rows    : no preset; triplet + features + env drive a direct cmake
#                 invocation; expect "fail" + expect_text
CASES = [
    dict(name="m0p-default", preset="m0p-default", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libthreadx.a"),
    dict(name="m4-default", preset="m4-default", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/include/tx_api.h",
         assert_no_file="vcpkg_installed/arm-none-baremetal/lib/libfreertos-threadx.a"),
    dict(name="m4f-default", preset="m4f-default", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libthreadx.a"),
    dict(name="m7-default", preset="m7-default", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libthreadx.a"),
    dict(name="m33-default", preset="m33-default", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libthreadx.a"),
    dict(name="m4-core", preset="m4-core", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libthreadx.a"),
    dict(name="m4-capability", preset="m4-capability", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libthreadx.a"),
    dict(name="m4-min-size", preset="m4-min-size", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libthreadx.a"),
    dict(name="m4-misra", preset="m4-misra", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libthreadx.a"),
    dict(name="m4-freertos", preset="m4-freertos", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libfreertos-threadx.a",
         assert_no_file="vcpkg_installed/arm-none-baremetal/include/freertos-threadx/config_template"),
    # custom conf loop: tx_custom.h only appears in include/ when the
    # ARM_NONE_TRIPLETS_OPTION_FILE payload reaches the portfile
    dict(name="m4-custom-conf", preset="m4-custom-conf", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/include/tx_custom.h"),
    dict(name="m4-posix", preset="m4-posix", expect="ok",
         assert_file="vcpkg_installed/arm-none-baremetal/lib/libposix-threadx.a"),
    dict(name="wrong-triplet", expect="fail", triplet="x64-windows",
         features="test-defaults", expect_text="only supported on 'arm'"),
    dict(name="no-gnut-port", expect="fail", triplet="arm-none-baremetal",
         features="test-defaults",
         env={"ARM_NONE_EABI_CPU": "cortex-m35p", "ARM_NONE_EABI_FPU": "auto",
              "ARM_NONE_EABI_FLOAT_ABI": "soft"},
         expect_text="has no ThreadX gnu port"),
    dict(name="smp-on-m4", expect="fail", triplet="arm-none-baremetal",
         features="test-smp",
         env={"ARM_NONE_EABI_CPU": "cortex-m4", "ARM_NONE_EABI_FPU": "auto",
              "ARM_NONE_EABI_FLOAT_ABI": "soft", "ARM_NONE_EABI_INSTRUCTION_SET": "thumb"},
         expect_text="port directory 'ports_smp/cortex_m4_smp' does not exist"),
]


def run_preset_case(case: dict, clean: bool) -> None:
    if clean:
        shutil.rmtree(common.PORT_DIR / "build" / case["preset"], ignore_errors=True)
    code = common.run_logged(["cmake", "--preset", case["preset"]], f"{case['name']}.log")
    if code == 0:
        code = common.run_logged(["cmake", "--build", "--preset", case["preset"]], f"{case['name']}.log")
    if code != 0:
        common.write_fail(case["name"], f"exit={code} (see test-logs/{case['name']}.log)")
        return
    build_root = common.PORT_DIR / "build" / case["preset"]
    assert_file = case.get("assert_file")
    assert_no_file = case.get("assert_no_file")
    if assert_file and not (build_root / assert_file).exists():
        common.write_fail(case["name"], f"missing {assert_file}")
    elif assert_no_file and (build_root / assert_no_file).exists():
        common.write_fail(case["name"], f"unexpected {assert_no_file}")
    else:
        common.write_pass(case["name"])


def run_raw_case(case: dict, clean: bool) -> None:
    if VCPKG_TOOLCHAIN is None:
        common.write_fail(case["name"], "VCPKG_ROOT is not set")
        return
    build_dir = common.PORT_DIR / "build" / case["name"]
    if clean:
        shutil.rmtree(build_dir, ignore_errors=True)
    env = os.environ.copy()
    env.update({str(k): str(v) for k, v in case.get("env", {}).items()})
    argv = [
        "cmake",
        "-S", str(common.PORT_DIR),
        "-B", str(build_dir),
        "-G", "Ninja",
        f"-DCMAKE_TOOLCHAIN_FILE={VCPKG_TOOLCHAIN}",
        "-DCMAKE_BUILD_TYPE=Release",
        f"-DVCPKG_TARGET_TRIPLET={case['triplet']}",
        f"-DVCPKG_MANIFEST_FEATURES={case['features']}",
    ]
    if case["triplet"] == "arm-none-baremetal":
        argv.append("-DVCPKG_CHAINLOAD_TOOLCHAIN_FILE="
                    + str(common.PORT_DIR / ".." / ".." / "toolchains" / "arm-none-eabi-gcc.cmake"))
    code = common.run_logged(argv, f"{case['name']}.log", env=env)
    if code not in (0, None) and common.log_contains(f"{case['name']}.log", case["expect_text"]):
        common.write_pass(case["name"])
    else:
        common.write_fail(case["name"],
                          f"exit={code}, expect={case['expect']} (see test-logs/{case['name']}.log)")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-p", "--preset", help="run the case matching this preset or case name")
    parser.add_argument("--all", action="store_true", help="run every case in the table")
    parser.add_argument("--clean", action="store_true", help="remove build/<preset>/ first")
    args = parser.parse_args()

    if args.preset:
        selected = [c for c in CASES if c.get("preset") == args.preset or c["name"] == args.preset]
        if not selected:
            parser.error(f"no case for preset '{args.preset}'")
    elif args.all:
        selected = CASES
    else:
        parser.error("specify -p <name> or --all")

    for case in selected:
        if "preset" in case:
            run_preset_case(case, args.clean)
        else:
            run_raw_case(case, args.clean)
    common.complete_test_run()


if __name__ == "__main__":
    main()
