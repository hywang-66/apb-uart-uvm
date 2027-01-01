| test | seed | result | errors | tx_ok | rx_ok | first error |
|---|---|---|---|---|---|---|
| uart_smoke_test | 1 | PASS | 0 | 20 | 20 |  |
| uart_reg_test | 1 | PASS | 0 | 8 | 5 |  |
| uart_tx_test | 1 | PASS | 0 | 18 | 0 |  |
| uart_rx_test | 1 | FAIL | 79 | 0 | 6 | 16445 ns: [SB_RX] exp=a4, act=1c |
| uart_rx_err_test | 1 | FAIL | 2 | 0 | 12 | 33155 ns: [SB_RX] exp=10, act=1ee |
| uart_irq_test | 1 | PASS | 0 | 9 | 1 |  |
| uart_loopback_test | 1 | PASS | 0 | 0 | 44 |  |
| uart_reset_test | 1 | PASS | 0 | 1 | 2 |  |
| uart_change_test | 1 | PASS | 0 | 16 | 13 |  |
| uart_collision_test | 1 | FAIL | 15 | 150 | 45 | 610695 ns: [SB_RX] exp=20, act=ee |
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
