| test | seed | result | errors | tx_ok | rx_ok | first error |
|---|---|---|---|---|---|---|
| uart_smoke_test | 1 | PASS | 0 | 20 | 20 |  |
| uart_reg_test | 1 | FAIL | 1 | 8 | 5 | 645 ns: [REG] INT_EN: write=ffffffff read=1f exp=3f |
| uart_tx_test | 1 | PASS | 0 | 18 | 0 |  |
| uart_rx_test | 1 | PASS | 0 | 0 | 83 |  |
| uart_rx_err_test | 1 | PASS | 0 | 0 | 14 |  |
| uart_irq_test | 1 | FAIL | 1 | 9 | 1 | 42736 ns: [IRQ] bit5 on: irq=0 exp=1 |
| uart_loopback_test | 1 | PASS | 0 | 0 | 44 |  |
| uart_reset_test | 1 | PASS | 0 | 1 | 2 |  |
| uart_change_test | 1 | PASS | 0 | 16 | 13 |  |
| uart_collision_test | 1 | PASS | 0 | 150 | 60 |  |
| uart_rand_test | 1 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 2 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 3 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 4 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 5 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 6 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 7 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 8 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 9 | PASS | 0 | 480 | 480 |  |
| uart_rand_test | 10 | PASS | 0 | 480 | 480 |  |
