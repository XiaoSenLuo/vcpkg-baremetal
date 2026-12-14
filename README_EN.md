# vcpkg-overlay

English | [中文](README.md)

A [vcpkg](https://github.com/microsoft/vcpkg) overlay for **bare-metal / cross ARM development**: 35 ports (CMSIS device layers, ST HAL, RTOSes, a USB stack, C libraries, test frameworks), arm-none-eabi toolchains and triplets, and a QEMU end-to-end test per port. Consumed directly through `--overlay-ports` / `--overlay-triplets` — no changes to the vcpkg installation itself.

## Ports

### Bare-metal runtimes and middleware

| Port | Version | Notes |
| --- | --- | --- |
| [picolibc](ports/picolibc) | 1.8.12 | Embedded C library (multilib, specs file + `unofficial::picolibc` target) |
| [freertos](ports/freertos) | 11.3.3 | FreeRTOS kernel (port selected by lookup over CPU/FPU/ABI, heap-1..5 optional) |
| [threadx](ports/threadx) | 6.5.2 | Eclipse ThreadX (every `TX_*` build option mapped to a feature) |
| [tinyusb](ports/tinyusb) | 0.21.0 | USB device/host/Type-C stack (stm32f1/f4/g0/g4/h7, optional RTOS) |
| [lwip](ports/lwip) | 2.2.1 | Lightweight TCP/IP stack |
| [littlefs](ports/littlefs) | 2.11.3 | Fail-safe filesystem for microcontrollers |
| [stc](ports/stc) | 5.0 | Type-safe C11 container/string/regex library (upstream meson build) |

### CMSIS and ST HAL (five symmetric series)

| Port | Version | Notes |
| --- | --- | --- |
| [cmsis-6](ports/cmsis-6) | 6.4.0 | CMSIS-Core 6 headers + GIC interrupt controller library |
| [cmsis-st-f1](ports/cmsis-st-f1) / [f4](ports/cmsis-st-f4) / [g0](ports/cmsis-st-g0) / [g4](ports/cmsis-st-g4) / [h7](ports/cmsis-st-h7) | 4.3.5 / 2.6.12 / 1.4.5 / 1.2.6 / 1.10.8 | ST device headers + system/startup templates (series features select the device macro) |
| [st-hal-f1](ports/st-hal-f1) / [f4](ports/st-hal-f4) / [g0](ports/st-hal-g0) / [g4](ports/st-hal-g4) / [h7](ports/st-hal-h7) | 1.1.10 / 1.8.6 / 1.4.7 / 1.2.7 / 1.11.7 | HAL + LL as two static libraries (`unofficial::st::hal::*` / `unofficial::st::ll::*`, conf file and macros closed-loop through the triplet) |

### Testing and build tooling

| Port | Version | Notes |
| --- | --- | --- |
| [unity](ports/unity) / [cmock](ports/cmock) / [cexception](ports/cexception) | 2.7.0 / 2.7.0 / 1.3.4 | The ThrowTheSwitch test triad |
| [ceedling](ports/ceedling) + [vcpkg-tool-ceedling](ports/vcpkg-tool-ceedling) | 1.2.3 | Test-centered build system for C (depends on [vcpkg-tool-ruby](ports/vcpkg-tool-ruby) 3.4.13) |
| [vcpkg-tool-rust](ports/vcpkg-tool-rust) / [vcpkg-cargo](ports/vcpkg-cargo) | 1.98.1 / 2026-11-03 | Rust toolchain and cargo build helpers |
| [bootgen](ports/bootgen) | 2025.2 | AMD/Xilinx boot image generator (host tool) |

### General-purpose libraries

| Port | Version | Notes |
| --- | --- | --- |
| [ck](ports/ck) | 0.7.2 | C99 concurrency primitives / lock-free data structures |
| [poco](ports/poco) / [cppcommon](ports/cppcommon) / [cppserver](ports/cppserver) | 1.15.3 / 1.0.6.0 | POCO foundations and companions |
| [slint](ports/slint) | 1.18.1 | Declarative GUI runtime (C++) |
| [zenoh-c](ports/zenoh-c) / [zenoh-cpp](ports/zenoh-cpp) | 1.10.2 | Eclipse Zenoh C / C++ APIs |
| [corrosion](ports/corrosion) | 0.6.1 | Rust and CMake integration |

## Triplets and toolchains

| Triplet | Purpose |
| --- | --- |
| `arm-none-baremetal` | arm-none-eabi bare metal; core configuration injected via environment (see below) |
| `arm-none-baremetal-m0p` / `-m4` / `-m4f` | Fixed-core variants with built-in core config and picolibc multilib narrowing |
| `arm-amd-linux` / `arm-amd-linux-dynamic` | Cross to AMD-target Linux (`toolchains/amd-linux.cmake`, Yocto sysroot supported) |

Core configuration chain: environment variables → `toolchains/arm-none-eabi-config.cmake` (cache variables, part of the ABI hash) → chainloaded toolchain `toolchains/arm-none-eabi-gcc.cmake` (applies `-mcpu/-mfpu/-mfloat-abi` uniformly, ships a meson cross fragment). `ARM_NONE_TRIPLETS_OPTION_FILE` injects tracked per-port variables (e.g. `ST_HAL_CUSTOM_CONF_FILE`, `TINYUSB_CUSTOM_CONF_FILE`, `FREERTOS_CUSTOM_CONF_FILE`).

## Quick start

Prerequisites: vcpkg and `arm-none-eabi-gcc` on PATH.

```powershell
# classic mode: pick the core through the environment, consume the overlay
$env:VCPKG_ROOT = "E:\vcpkg"
$env:ARM_NONE_EABI_CPU = "cortex-m4"; $env:ARM_NONE_EABI_FPU = "fpv4-sp-d16"; $env:ARM_NONE_EABI_FLOAT_ABI = "hard"
$env:ARM_NONE_TRIPLETS_OPTION_FILE = "<repo>/toolchains/empty.cmake"
vcpkg install "tinyusb[stm32f4]" --triplet arm-none-baremetal `
    --overlay-ports <repo>/ports --overlay-triplets <repo>/triplets/community
```

Manifest mode: drop a `vcpkg-configuration.json` next to the project pointing at this repository and declare dependencies as usual:

```json
{
  "overlay-ports": ["<repo>/ports"],
  "overlay-triplets": ["<repo>/triplets/community"]
}
```

Consumed exported targets (examples): `unofficial::tinyusb`, `unofficial::picolibc`, `unofficial::st::hal::f4`, `unofficial::freertos::kernel`, `unofficial::azrtos::threadx`.

## Testing

Every port has a single-script end-to-end test under `tmp/<port>/` (manifest install → build → run under QEMU or ELF symbol analysis), for example:

```powershell
pwsh -File tmp/tinyusb/build_test.ps1        # 10-variant feature matrix + symbol assertions
pwsh -File tmp/tinyusb/run_test.ps1          # QEMU mps2-an386 boot + link-map checks
pwsh -File tmp/picolibc/sample/run-test.ps1  # picolibc link + QEMU run
```

## Deploying into a vcpkg root (optional)

When not using the overlay arguments, three equivalent scripts merge `ports/ toolchains/ triplets/` into a vcpkg root (`--restore` undoes everything; conflicting files are backed up as `*.origin` first):

```sh
./deploy-overlay.sh  --vcpkg-root <path> [--restore]   # Linux / macOS
deploy-overlay.bat   --vcpkg-root <path> [--restore]   # Windows cmd
pwsh deploy-overlay.ps1 --vcpkg-root <path> [--restore]
```

## Development

- Port conventions and repository rules live in [AGENTS.md](AGENTS.md) (the `unofficial::` namespace, patch discipline, usage/Config patterns, ...).
- Format before committing: `pwsh formatter.ps1 -VcpkgRoot <vcpkg-root> [dirs...]` (gersemi + jq).
- How meson ports handle the install prefix when cross-building bare-metal targets from a Windows host is documented in [AGENTS.md](AGENTS.md) and the portfile comments.

## License

[MIT](LICENSE)
