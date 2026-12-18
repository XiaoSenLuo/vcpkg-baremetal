# test/&lt;port&gt; 模板

每个 port 的测试目录从这里复制。结构约定(决策:单根目录 + 测试项目自身 feature,不用多子目录变体):

```
test/<port>/
  vcpkg.json                 # 测试项目 manifest;变体全在 features
  vcpkg-configuration.json   # overlay: ../../ports + ../../triplets/community
  CMakePresets.json          # 单一 arm-none-baremetal triplet + 环境变量选核心
  CMakeLists.txt             # 按 VCPKG_MANIFEST_FEATURES 门控源文件
  main.c                     # 运行层自检 demo(semihosting printf + exit)
  conf/<variant>.cmake       # (可选) ARM_NONE_TRIPLETS_OPTION_FILE 载荷
  runtime/<machine>.repl     # (可选) Renode 平台描述,与 QEMU 机器同名
  common.py                  # 日志/PASS/FAIL/汇总助手;随目录整份复制
  build-test.py  run-test.py
  test-logs/<case>.log       # 不入库
```

- **变体** = 本目录 `vcpkg.json` 里 `test-` 前缀的 feature,按 CMakePreset 通过
  `VCPKG_MANIFEST_FEATURES` 选择;组合变体 = 一个 preset 传多个 feature。
- **核心** = 统一 triplet `arm-none-baremetal` + preset `environment` 里的
  `ARM_NONE_EABI_CPU/FPU/FLOAT_ABI/INSTRUCTION_SET`(计入 ABI hash,binary cache 安全;
  设了 CPU 后 portfile 自动 `--print-multi-directory` 收窄 picolibc multilib)。
- **工具链** = base preset 必须带 `VCPKG_CHAINLOAD_TOOLCHAIN_FILE`(triplet 内的
  `set()` 只作用于 vcpkg 安装进程,不会传到消费者 CMake)。
- **安装树隔离** = 每 preset 独立的 `build/<preset>/vcpkg_installed/`。
- **负向组合** 不进 preset/feature,只作为 `build-test.py` 用例表里的 raw 行。

## 复制后要改什么

1. `vcpkg.json`:`name` 改成 `<port>-test`;root `dependencies` 保留 `picolibc`
   (运行层基座)——**被测 port 本身只出现在 features 里**,避免 root 的默认
   feature 污染 defaults-off 变体。若被测 port 就是 picolibc,root dependencies
   置空,让变体 feature 承载全部依赖。
2. `test-defaults` → `{"name": "<port>"}`;`test-<feature>` →
   `{"name": "<port>", "default-features": false, "features": ["<feature>"]}`。
3. `CMakeLists.txt`:工程名、`find_package(<port> CONFIG REQUIRED)`、
   `unofficial::` 目标、按 `VCPKG_MANIFEST_FEATURES` 门控变体源文件
   (构建层变体:API 冒烟源 + 对象文件形式的 POSIX 桩,不依赖归档扫描顺序)。
4. `CMakePresets.json`:保留 `base`,按需增删核心/变体 preset。
5. `build-test.py` 的 `CASES`:正例行(assert_file/assert_no_file 相对
   `build/<preset>/`)、负例行(triplet + features + expect_text)。
6. `run-test.py` 的 `RUNNERS`:运行层 preset → 机器 + 期望/禁止输出模式。

## 分层

| 层级 | 承载方式 |
|---|---|
| 安装 | configure-only 用例行(无 build) |
| 构建+API | preset + find_package + 链接编译通过 |
| 运行 | `RUNNERS` 表中的 preset,`--runner qemu`(默认)或 `renode` |

## 脚本契约

- `python build-test.py -p <名> | --all [--clean]`:正例 configure+build、断言
  `vcpkg_installed` 产物;负例断言失败文本。`--clean` 先删 `build/<preset>/`。
- `python run-test.py -p <名> [--runner qemu|renode] [--timeout 60]`:QEMU/Renode
  运行 + 输出模式断言(含 absent 禁止模式)。Renode 加载
  `runtime/<machine>.repl`,与 QEMU 用同一 ELF、同一内存映射。
- `common.py`:日志/PASS/FAIL/汇总助手,随目录整份复制,不跨目录引用。
- 全程 manifest mode;不做 classic-mode 安装。

## 板级适配(QEMU mps2-an386)

picolibc.ld 默认 flash=0x10000000 与 QEMU mps2-an386(代码 SRAM 0x0、数据
SRAM 0x20000000、各 4MB)不匹配,用 defsym 覆盖:

```cmake
target_link_options(app PRIVATE
    "-Wl,--defsym=__flash=0x00000000"
    "-Wl,--defsym=__flash_size=0x00400000"
    "-Wl,--defsym=__ram=0x20000000"
    "-Wl,--defsym=__ram_size=0x00400000")
```

## 变体表(每个 port 的 README 保留一节,列全本 port 的变体)

| preset | port features | 核心 | 层级 | 预期 |
|---|---|---|---|---|
| m4-default | 默认 | cortex-m4 soft | 安装+构建+运行 | ALL-PASS |
| m4f-default | 默认 | cortex-m4 hard | 安装+构建+运行 | ALL-PASS |
| wrong-triplet | 默认 | x64-windows | 负例 | supports 校验失败 |

注意:vcpkg 对 manifest 里未知的 feature 只告警不失败,负例必须选 port 级
校验(portfile FATAL_ERROR / vcpkg_check_features 冲突 / 不支持的 triplet)。
