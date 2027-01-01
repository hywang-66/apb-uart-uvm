| 编号 | 哪个 test 抓到 | 哪个检查报的 | 第一条报错和时间 | 违反哪条规格 | 根因 |
|---|---|---|---|---|---|
| 1 | uart_collision_test | irq 计数检查（test_set_clr） | 25725 ns，i=14: irq 丢了 | INT-3：置 1 优先 | 先置 1 再清零，同一拍时清零赢了，中断丢失 |
| 2 | uart_smoke_test、uart_change_test、uart_rand_test（10 个种子） | scoreboard（SB_TX） | smoke 2215 ns，exp=b1, got data=b1, frame_err=1 | CTRL.stop2：1 表示 2 个停止位 | 顶层没有把 stop2 传给发送模块，只发 1 个停止位，下一帧提前开始 |
| 3 | uart_rx_test、uart_rx_err_test、uart_collision_test | scoreboard（SB_RX） | rx_err 33155 ns，exp=10, act=1ee | RX-8：满了丢新字节，原来的数不变 | 写 FIFO 的条件少了 !rx_full，满了还写，覆盖最早的数据 |
| 4 | smoke、rx、rx_err、irq、change、rand（10 个种子） | scoreboard（SB_TX、SB_RX）和 INT_STAT 检查 | smoke 2215 ns，exp=b1, got data=b1, parity_err=1 | FRM-2：偶校验时 1 的总数是偶数，奇校验时是奇数 | parity_odd 接反了，奇偶校验互换；收发同时反，所以环回测试发现不了 |
| 5 | uart_change_test（TX-7 baud） | scoreboard（SB_TX） | 15445 ns，exp=d2, got data=32 | TX-7：发到一半改波特率，当前帧用旧的，下一帧用新的 | 位长没有锁存，直接用了寄存器的值，改完立刻变速 |
| 6 | uart_rx_test（test_glitch） | STATUS 检查 | 18795 ns，RX-2 glitch: read=10001 exp=5 | RX-2：半位后再看一次，已经回到 1 就当作毛刺 | 起始位没有再次确认，毛刺被当成一帧，多收一个 0xFF |
| 7 | uart_reg_test、uart_irq_test | 寄存器读回检查、irq 引脚检查 | reg 645 ns，INT_EN: write=ffffffff read=1f exp=3f | INT_EN 第 5 位可读写；INT-4 | INT_EN 第 5 位写不进去，frame_err 中断永远打不开 |
| 8 | uart_change_test（TX-8）、uart_collision_test | STATUS 检查、scoreboard（SB_TX） | change 9055 ns，TX-8 clr: read=5 exp=15 | TX-8：写 tx_clr 时，当前帧继续发完，只清空 FIFO | tx_clr 多接到了发送模块，把正在发的帧也中断了 |




