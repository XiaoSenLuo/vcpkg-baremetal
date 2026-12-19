"""Runtime test driver: boots build/<preset>/app.elf under QEMU or Renode
(semihosting console) and asserts the expected output patterns. Presets
without a runner table entry have no runtime tier and exit successfully.

usage: run-test.py -p PRESET [--runner {qemu,renode}] [--timeout SEC]
"""

import argparse
import sys

import common

# Runtime-tier presets: QEMU machine + expected output patterns. The machine is
# a property of the demo, not of the triplet: QEMU uses the machine name
# directly, Renode loads runtime/<machine>.repl (same memory map, same ELF).
# mps2-an386 = Cortex-M4, mps2-an505 = Cortex-M33 (same ZBT/SRAM layout, the
# same defsym memory map in CMakeLists.txt applies to both).
RUNNERS = {
    "m4-default": dict(machine="mps2-an386", patterns=["ALL-PASS"]),
    "m4f-default": dict(machine="mps2-an386", patterns=["ALL-PASS"]),
    "m33-default": dict(machine="mps2-an505", patterns=["ALL-PASS"]),
    "m4-core": dict(machine="mps2-an386", patterns=["ALL-PASS"]),
    "m4-capability": dict(machine="mps2-an386", patterns=["ALL-PASS"]),
    "m4-min-size": dict(machine="mps2-an386", patterns=["ALL-PASS"]),
    "m4-custom-conf": dict(machine="mps2-an386", patterns=["ALL-PASS"]),
    "m4-freertos": dict(machine="mps2-an386", patterns=["ALL-PASS"]),
    "m4-posix": dict(machine="mps2-an386", patterns=["ALL-PASS"]),
}


def run_qemu(machine: str, elf, timeout: int, log_name: str):
    argv = [
        "qemu-system-arm",
        "-machine", machine,
        "-kernel", str(elf),
        "-nographic",
        "-semihosting-config", "enable=on,target=native",
    ]
    return common.run_capture(argv, log_name, timeout)


def run_renode(machine: str, elf, timeout: int, log_name: str):
    platform = common.PORT_DIR / "runtime" / f"{machine}.repl"
    if not platform.exists():
        return True, f"<missing Renode platform: {platform}>"
    common.LOG_DIR.mkdir(parents=True, exist_ok=True)
    resc = common.LOG_DIR / f"{log_name.removesuffix('.log')}.resc"
    script = "\n".join([
        "using sysbus",
        'mach create "demo"',
        f"machine LoadPlatformDescription @{platform}",
        "showAnalyzer cpu.semihosting.console",
        f"sysbus LoadELF @{elf}",
        "start",
        "sleep 5",
        "quit",
    ])
    resc.write_text(script, encoding="utf-8")
    return common.run_capture(["renode", "--plain", "--console", "--disable-xwt", str(resc)],
                              log_name, timeout)


RUNNER_BACKENDS = {
    "qemu": run_qemu,
    "renode": run_renode,
}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("-p", "--preset", required=True)
    parser.add_argument("--runner", choices=sorted(RUNNER_BACKENDS), default="qemu")
    parser.add_argument("--timeout", type=int, default=60)
    args = parser.parse_args()

    elf = common.PORT_DIR / "build" / args.preset / "app.elf"
    if not elf.exists():
        common.write_fail(args.preset, f"elf not found: {elf} (run build-test.py first)")
        common.complete_test_run()

    if args.preset not in RUNNERS:
        print(f"INFO  {args.preset} has no runtime tier")
        sys.exit(0)

    runner = RUNNERS[args.preset]
    timed_out, output = RUNNER_BACKENDS[args.runner](
        runner["machine"], elf, args.timeout, f"run-{args.preset}.log")

    if timed_out:
        common.write_fail(args.preset,
                          f"timed out after {args.timeout}s (see test-logs/run-{args.preset}.log)")
    else:
        missing = [p for p in runner["patterns"] if p not in output]
        present_bad = [p for p in runner.get("absent", []) if p in output]
        if missing or present_bad:
            detail = f"missing: {', '.join(missing)}" if missing else ""
            if present_bad:
                detail += f" unexpected: {', '.join(present_bad)}"
            common.write_fail(args.preset, f"{detail} (see test-logs/run-{args.preset}.log)")
        else:
            common.write_pass(args.preset)
    common.complete_test_run()


if __name__ == "__main__":
    main()
