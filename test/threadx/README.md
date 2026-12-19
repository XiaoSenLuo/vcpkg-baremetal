# test/threadx

从 test/template 复制;遵守 [test/template/README.md](../template/README.md)
的结构约定(单根目录 + `test-` 前缀 manifest feature + preset 环境变量选核心)。

## 集成契约(本端口特有)

- **消费侧低层初始化**:`_tx_initialize_low_level` 是芯片/项目强相关的文件,
  port 不提供([ports/threadx/usage](../../ports/threadx/usage))。本目录的
  `tx_initialize_low_level.S` 适配 picolibc 运行时:向量表来自 picocrt 的
  weak `arm_systick_isr`/`arm_pendsv_isr` 槽位,定义同名强符号即接管;
  所有 Cortex-M GNU 端口从 `tx_thread_schedule.S` 导出 `PendSV_Handler`
  (M0/M4/M7 另有 `__tx_PendSVHandler` 别名,M33 仅前者),故 PendSV 统一
  跳 `PendSV_Handler`;首个空闲 RAM 用 picolibc.ld 的 `end` 符号。
  DWT/系统优先级段以架构宏守卫(ARMv6-M 无这些寄存器)。
- **项目配置闭环(ARM_NONE_TRIPLETS_OPTION_FILE)**:preset 环境变量指向
  `conf/*.cmake`(triplet include 之,经 VCPKG_ENV_PASSTHROUGH 计入 ABI
  hash),文件里 `set()` 的 `THREADX_CUSTOM_CONF_FILE` /
  `FREERTOS_CUSTOM_CONF_FILE` 被 portfile 读取:
  - `conf/threadx-conf.cmake` → `tx_custom.h` → 装到 `include/tx_custom.h`,
    生成进 `tx_user.h`(m4-custom-conf 用例断言该文件存在);
  - `conf/freertos-conf.cmake` → `FreeRTOSConfig.h` → 兼容层按它构建并装到
    `include/freertos-threadx/FreeRTOSConfig.h`,demo 直接包含安装树那份。

## 变体表

| preset | port features | 核心 | 层级 | 预期 |
|---|---|---|---|---|
| m0p-default | 默认 | cortex-m0plus soft | 安装+构建 | PASS |
| m4-default | 默认 | cortex-m4 soft | 安装+构建+运行 | ALL-PASS |
| m4f-default | 默认 | cortex-m4 hard | 安装+构建+运行 | ALL-PASS |
| m7-default | 默认 | cortex-m7 soft | 安装+构建 | PASS |
| m33-default | 默认 + single-mode-secure | cortex-m33 soft | 安装+构建+运行 | ALL-PASS |
| m4-core | 默认全关(7 项裁减) | cortex-m4 soft | 安装+构建+运行 | ALL-PASS |
| m4-capability | defaults-off + error-checking/notify-callbacks/preemption-threshold/redundant-clearing | cortex-m4 soft | 安装+构建+运行 | ALL-PASS |
| m4-min-size | optimize-min-size 集(含 timer-process-in-isr) | cortex-m4 soft | 安装+构建+运行 | ALL-PASS |
| m4-misra | misra(tx_misra.c) | cortex-m4 soft | 安装+构建 | PASS |
| m4-freertos | freertos-compatibility + 项目 FreeRTOSConfig | cortex-m4 soft | 安装+构建+运行 | ALL-PASS |
| m4-custom-conf | 默认 + 项目 tx_custom.h(栈检查) | cortex-m4 soft | 安装+构建+运行 | ALL-PASS |
| m4-posix | posix-compatibility | cortex-m4 soft | 安装+构建+运行 | ALL-PASS |
| wrong-triplet | — | x64-windows | 负例 | supports 校验失败 |
| no-gnut-port | — | cortex-m35p(合法 GCC,无 ThreadX 端口) | 负例 | portfile FATAL_ERROR |
| smp-on-m4 | smp | cortex-m4 | 负例 | ports_smp/cortex_m4_smp 不存在 |

**ARMv8-M(M33)额外注意**:上游 Cortex-M33 GNU 端口默认按 TrustZone
双世界编译——`tx_thread_stack_build.S` 在未定义 `TX_SINGLE_MODE_SECURE/
TX_SINGLE_MODE_NON_SECURE` 时给初始帧播种的 EXC_RETURN 是"返回非安全
PSP"(0xFFFFFFBC),单世界 secure 引导用它首派发即死。m33-default 变体
带 `single-mode-secure` feature(TX_SINGLE_MODE_SECURE,初始 LR=
0xFFFFFFFD)解决;板级映射走 flash@0x10000000 + ram@0x28000000(QEMU
mps2-an505 的 mtree 实测:0x20000000 并非 4MB SRAM,0x30000000 只是 32KB
窗口的别名)。

## 运行层

`main.c` 改编自上游 `samples/demo_threadx.c`(8 线程:queue/semaphore/
mutex/event-flags/byte-pool/block-pool):有界运行 5 周期后由 thread 0
终止其余线程,逐项校验计数并打印 PASS/FAIL,末行 ALL-PASS,semihosting
exit 退出 QEMU。`freertos_demo.c`/`posix_demo.c` 同法改编自上游兼容层
自带 demo(posix 层无 join/cancel,用轮询汇总)。QEMU 机器:mps2-an386
(M4)/ mps2-an505(M33),同一组 defsym 内存映射。

**链接要点**(CMakeLists 注释同步):`-Wl,-u,__interrupt_vector` 必须有
——picolibc 的向量表是 libc.a 里的弱定义成员(picolibc.ld 把它 KEEP 在
flash 首部,槽位弱绑 `arm_*_isr`),不强制拉入时 QEMU 会合成仅供复位的
假向量,第一次 PendSV 即 hardfault。byte pool 需留内部对齐余量,分配
失败的结果指针为 NULL 会让 block pool 从地址 0 踩内存(已在 demo 中
放大池并把每次 allocate 纳入校验)。

```text
python build-test.py --all --clean
python run-test.py -p m4-default      # RUNNERS 表内 8 个 preset
```
