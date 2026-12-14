# vcpkg-overlay

[English](README_EN.md) | 中文

面向**裸机 / 交叉 ARM 开发**的 [vcpkg](https://github.com/microsoft/vcpkg) overlay:35 个 ports(CMSIS 设备层、ST HAL、RTOS、USB 协议栈、C 库、测试框架等)、arm-none-eabi 工具链与 triplets、每端口 QEMU 端到端测试。以 `--overlay-ports` / `--overlay-triplets` 直接消费,无需修改 vcpkg 本体。

## Ports

### 裸机运行时与中间件

| Port | 版本 | 说明 |
| --- | --- | --- |
| [picolibc](ports/picolibc) | 1.8.12 | 嵌入式 C 库(multilib,specs 文件 + `unofficial::picolibc` 目标) |
| [freertos](ports/freertos) | 11.3.3 | FreeRTOS 内核(端口按 CPU/FPU/ABI 查表推导,heap-1..5 可选) |
| [threadx](ports/threadx) | 6.5.2 | Eclipse ThreadX(`TX_*` 构建选项逐个映射为 feature) |
| [tinyusb](ports/tinyusb) | 0.21.0 | USB 设备/主机/Type-C 协议栈(stm32f1/f4/g0/g4/h7,RTOS 可选) |
| [lwip](ports/lwip) | 2.2.1 | 轻量级 TCP/IP 协议栈 |
| [littlefs](ports/littlefs) | 2.11.3 | 掉电安全的微控制器文件系统 |
| [stc](ports/stc) | 5.0 | 类型安全的 C11 容器/字符串/正则库(上游 meson 构建) |

### CMSIS 与 ST HAL(五系列对称)

| Port | 版本 | 说明 |
| --- | --- | --- |
| [cmsis-6](ports/cmsis-6) | 6.4.0 | CMSIS-Core 6 核心头文件 + GIC 中断控制器库 |
| [cmsis-st-f1](ports/cmsis-st-f1) / [f4](ports/cmsis-st-f4) / [g0](ports/cmsis-st-g0) / [g4](ports/cmsis-st-g4) / [h7](ports/cmsis-st-h7) | 4.3.5 / 2.6.12 / 1.4.5 / 1.2.6 / 1.10.8 | ST 设备头 + system/startup 模板(series feature 选择型号宏) |
| [st-hal-f1](ports/st-hal-f1) / [f4](ports/st-hal-f4) / [g0](ports/st-hal-g0) / [g4](ports/st-hal-g4) / [h7](ports/st-hal-h7) | 1.1.10 / 1.8.6 / 1.4.7 / 1.2.7 / 1.11.7 | HAL + LL 双静态库(`unofficial::st::hal::*` / `unofficial::st::ll::*`,conf 与宏经 triplet 闭环) |

### 测试与构建工具

| Port | 版本 | 说明 |
| --- | --- | --- |
| [unity](ports/unity) / [cmock](ports/cmock) / [cexception](ports/cexception) | 2.7.0 / 2.7.0 / 1.3.4 | ThrowTheSwitch 测试三件套 |
| [ceedling](ports/ceedling) + [vcpkg-tool-ceedling](ports/vcpkg-tool-ceedling) | 1.2.3 | C 测试构建系统(依赖 [vcpkg-tool-ruby](ports/vcpkg-tool-ruby) 3.4.13) |
| [vcpkg-tool-rust](ports/vcpkg-tool-rust) / [vcpkg-cargo](ports/vcpkg-cargo) | 1.98.1 / 2026-11-03 | Rust 工具链与 cargo 构建辅助 |
| [bootgen](ports/bootgen) | 2025.2 | AMD/Xilinx 启动镜像生成工具(host) |

### 通用库

| Port | 版本 | 说明 |
| --- | --- | --- |
| [ck](ports/ck) | 0.7.2 | C99 并发原语 / 无锁数据结构 |
| [poco](ports/poco) / [cppcommon](ports/cppcommon) / [cppserver](ports/cppserver) | 1.15.3 / 1.0.6.0 | POCO 基础库及配套 |
| [slint](ports/slint) | 1.18.1 | 声明式 GUI 运行时(C++) |
| [zenoh-c](ports/zenoh-c) / [zenoh-cpp](ports/zenoh-cpp) | 1.10.2 | Eclipse Zenoh C / C++ API |
| [corrosion](ports/corrosion) | 0.6.1 | Rust 与 CMake 集成 |

## Triplets 与工具链

| Triplet | 用途 |
| --- | --- |
| `arm-none-baremetal` | arm-none-eabi 裸机;核配置经环境变量注入(见下) |
| `arm-none-baremetal-m0p` / `-m4` / `-m4f` | 自带核配置与 picolibc multilib 收窄的固定核变体 |
| `arm-amd-linux` / `arm-amd-linux-dynamic` | AMD 目标 Linux 交叉(`toolchains/amd-linux.cmake`,支持 Yocto sysroot) |

核配置链:环境变量 → `toolchains/arm-none-eabi-config.cmake`(cache 变量,参与 ABI hash)→ 链式工具链 `toolchains/arm-none-eabi-gcc.cmake`(统一 `-mcpu/-mfpu/-mfloat-abi`,含 Meson 交叉片段)。`ARM_NONE_TRIPLETS_OPTION_FILE` 可注入按端口定制的 tracked 变量(如 `ST_HAL_CUSTOM_CONF_FILE`、`TINYUSB_CUSTOM_CONF_FILE`、`FREERTOS_CUSTOM_CONF_FILE`)。

## 快速开始

前置:vcpkg 与 `arm-none-eabi-gcc` 在 PATH。

```powershell
# 经典模式:环境变量选定核,overlay 直接消费
$env:VCPKG_ROOT = "E:\vcpkg"
$env:ARM_NONE_EABI_CPU = "cortex-m4"; $env:ARM_NONE_EABI_FPU = "fpv4-sp-d16"; $env:ARM_NONE_EABI_FLOAT_ABI = "hard"
$env:ARM_NONE_TRIPLETS_OPTION_FILE = "<repo>/toolchains/empty.cmake"
vcpkg install "tinyusb[stm32f4]" --triplet arm-none-baremetal `
    --overlay-ports <repo>/ports --overlay-triplets <repo>/triplets/community
```

manifest 模式:工程内放 `vcpkg-configuration.json` 指向本仓库,依赖照常声明:

```json
{
  "overlay-ports": ["<repo>/ports"],
  "overlay-triplets": ["<repo>/triplets/community"]
}
```

消费导出目标(示例):`unofficial::tinyusb`、`unofficial::picolibc`、`unofficial::st::hal::f4`、`unofficial::freertos::kernel`、`unofficial::azrtos::threadx`。

## 测试

每个端口在 `tmp/<port>/` 下有单一脚本端到端测试(manifest 安装 → 构建 → QEMU 运行或 ELF 符号分析),例如:

```powershell
pwsh -File tmp/tinyusb/build_test.ps1        # 10 组 feature 矩阵 + 符号断言
pwsh -File tmp/tinyusb/run_test.ps1          # QEMU mps2-an386 引导 + map 校验
pwsh -File tmp/picolibc/sample/run-test.ps1  # picolibc 链接 + QEMU 运行
```

## 部署到 vcpkg 根(可选)

不使用 overlay 参数时,可用三个等价脚本把 `ports/ toolchains/ triplets/` 合并部署进 vcpkg 根(`--restore` 完整还原,冲突文件先备份为 `*.origin`):

```sh
./deploy-overlay.sh  --vcpkg-root <path> [--restore]   # Linux / macOS
deploy-overlay.bat   --vcpkg-root <path> [--restore]   # Windows cmd
pwsh deploy-overlay.ps1 --vcpkg-root <path> [--restore]
```

## 开发

- 端口规范与仓库约定见 [AGENTS.md](AGENTS.md)( unofficial:: 命名、patch 纪律、usage/Config 模式等)。
- 提交前格式化:`pwsh formatter.ps1 -VcpkgRoot <vcpkg-root> [dirs...]`(gersemi + jq)。
- Meson 端口在 Windows 主机交叉裸机目标时的 prefix 处理约定见 [AGENTS.md](AGENTS.md) 与各 portfile 注释。

## 许可证

[MIT](LICENSE)
