# APB UART 的 UVM 验证环境

用 UVM 1.2 搭建的验证环境，验证一个带 APB 寄存器接口的 UART。包括验证计划、两个 agent、RAL、scoreboard、断言、功能覆盖率、11 个 test 和回归脚本。

| 项目 | 结果 |
|---|---|
| 回归 | 11 个 test，共 20 次（10 个定向测试各 1 次，随机测试 10 个种子），全部通过 |
| 功能覆盖率 | 100% |
| 代码覆盖率（DUT 顶层） | 语句、分支、条件都是 100% |
| 注入的 bug | 8 个，全部抓到并定位，见 [bug_log.md](doc/bug_log.md) |

工具：Vivado 2025.2（xsim），UVM 1.2

## 环境结构

```mermaid
flowchart LR
  subgraph TEST["test（11 个）"]
    VSEQ["virtual sequence"]
  end
  subgraph ENV["uart_env"]
    VSQR["virtual sequencer"]
    RAL["RAL 寄存器模型"]
    subgraph APB["apb_agent"]
      ADRV["driver"]
      AMON["monitor"]
    end
    subgraph UART["uart_agent"]
      UDRV["driver"]
      TMON["txd monitor"]
      RMON["rxd monitor"]
    end
    SCB["scoreboard"]
    COV["功能覆盖率"]
  end
  DUT["DUT: apb_uart"]
  CHK["断言 uart_sva<br>覆盖点 uart_cov"]

  VSEQ --> VSQR
  VSQR --> RAL
  VSQR --> UDRV
  RAL --> ADRV
  ADRV -->|APB| DUT
  UDRV -->|rxd| DUT
  DUT -->|APB| AMON
  DUT -->|txd| TMON
  UDRV -.->|rxd| RMON
  AMON --> SCB
  TMON --> SCB
  RMON --> SCB
  AMON -->|更新| RAL
  TMON --> COV
  RMON --> COV
  CHK -.->|bind| DUT
```

- **发送方向**：scoreboard 记下写进 `TXDATA` 的字节，和 `txd` 上解码出来的帧比较。
- **接收方向**：scoreboard 记下 `rxd` 上的帧，和从 `RXDATA` 读出来的值比较，包括错误标志。
- **断言**：9 条，检查 APB 协议、发送时序、中断和同一拍的冲突。

## DUT 功能

- APB 从机，7 个寄存器
- 收发各一个 8 级 FIFO
- 可配置波特率、奇偶校验、1 或 2 个停止位
- 6 个中断，写 1 清零
- 支持环回

完整规格见 [spec.md](doc/spec.md)，验证计划见 [vplan.md](doc/vplan.md)，计划里的编号和规格一一对应。

## 怎么运行

放在没有空格的路径下，打开 Vivado，在 Tcl Console 里运行。

**建工程，跑冒烟测试**
```tcl
source {你的路径/run/create_project.tcl}
launch_simulation
run all
```

**跑某一个 test**
```tcl
close_sim -quiet
set_property -name {xsim.simulate.xsim.more_options} -value {-testplusarg UVM_TESTNAME=uart_tx_test} -objects [get_filesets sim_1]
launch_simulation
run all
```

**跑回归**，结果在 `run/regress_result.md`，同时生成功能覆盖率报告
```tcl
source {你的路径/run/regress.tcl}
```

**看代码覆盖率**
```tcl
source {你的路径/run/code_cov.tcl}
```

**用带 bug 的 DUT 跑回归**，编号 0 到 8，0 是没有 bug
```tcl
source {你的路径/run/bug_run.tcl}
bug_run 3
```

## 目录

| 目录 | 内容 |
|---|---|
| `doc/` | 规格、验证计划、bug 记录 |
| `rtl/` | `apb_uart.sv` 正确的 DUT，`apb_uart_bug.sv` 带 8 个 bug 的版本 |
| `tb/` | UVM 环境：两个 agent、env、RAL、sequence、test、断言、覆盖率 |
| `run/` | 建工程、回归、覆盖率的脚本 |

## 覆盖率

- **功能覆盖率 100%**：帧格式 24 种组合（校验 × 停止位 × 波特率），FIFO 每一级，每个地址的读写，每个中断，以及 5 种同一拍的冲突。
- **代码覆盖率**：DUT 没跑到的只有状态机的 `default`（`state` 只会是定义过的值），以及 FIFO 里清空和写入同一拍（顶层的逻辑保证不会发生）。
- 翻转覆盖率没有采用，因为多次仿真的翻转数据没有合并成功。

## 抓到的 bug

8 个里，随机测试只抓到 2 个，另外 6 个要靠定向测试，比如：

- **中断丢失**：置 1 和清零在同一拍时，清零赢了。用每轮推后 1 拍的扫描测试抓到，随机测试 10 个种子都没发现。
- **发送中途变速**：发到一半改波特率，当前帧立刻变速。

完整的表见 [bug_log.md](doc/bug_log.md)。

## 收获

- **随机测试和定向测试都需要。** 随机测试覆盖大量的数据和格式组合，定向测试针对边界和特殊情况。这次 8 个 bug 里，有 6 个只有定向测试能抓到。
- **覆盖率 100% 不等于测全了。** 它只说明我写下来的测试项都测到了，不说明我写的测试项包含了所有情况。比如大分频没有写进覆盖点，是后来检查时才发现没测过。
- **不能用 DUT 自己的信号检查 DUT。** DUT 的信号本身可能就是错的，拿它算出来的期望值也会跟着错，看起来就像通过了。期望值要按规格独立计算。

## 如果再做一次会改什么

- **让随机测试在发送中途也改配置。** 现在它每次都等发完才改，所以“发到一半改波特率”的 bug 只有定向测试能抓到。
- **`irq` 的断言不用 DUT 内部的 `int_en`。** 改成在断言模块里按 APB 写操作自己记一份，这样 `INT_EN` 某一位写不进去时，断言也能发现。
- **测其他 FIFO 深度。** 现在只测了 8。要测 2、4、16，测试里“装满”“溢出”用的个数、scoreboard 和覆盖点里写死的 8，都要改成跟着参数变。

## 来源说明

- 规格、DUT 和 `run/` 里的脚本是用 AI 工具准备的，bug 是人为注入的。
- 验证计划和 `tb/` 里的 UVM 环境是我写的，过程中用 AI 工具做讲解和检查。
- 没有使用任何公司的代码或资料。
