| test | seed | result | errors | tx_ok | rx_ok | first error |
|---|---|---|---|---|---|---|
| uart_smoke_test | 1 | FAIL | 40 | 0 | 0 | 2215 ns: [SB_TX] exp=b1, got data = b1, parity_err = 1, frame_err = 0 |
| uart_reg_test | 1 | PASS | 0 | 8 | 5 |  |
| uart_tx_test | 1 | PASS | 0 | 18 | 0 |  |
| uart_rx_test | 1 | FAIL | 75 | 0 | 11 | 36555 ns: [SB_RX] exp=55, act=155 |
| uart_rx_err_test | 1 | FAIL | 20 | 0 | 2 | 2085 ns: [RX5] pe=0 fe=0 INT_STAT=12 |
| uart_irq_test | 1 | FAIL | 2 | 8 | 1 | 19935 ns: [SB_TX] exp=5a, got data = 5a, parity_err = 1, frame_err = 0 |
| uart_loopback_test | 1 | PASS | 0 | 0 | 44 |  |
| uart_reset_test | 1 | PASS | 0 | 1 | 2 |  |
| uart_change_test | 1 | FAIL | 5 | 14 | 11 | 27325 ns: [SB_TX] exp=d3, got data = d3, parity_err = 1, frame_err = 0 |
| uart_collision_test | 1 | PASS | 0 | 150 | 60 |  |
| uart_rand_test | 1 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=b, got data = b, parity_err = 1, frame_err = 0 |
| uart_rand_test | 2 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=4c, got data = 4c, parity_err = 1, frame_err = 0 |
| uart_rand_test | 3 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=cf, got data = cf, parity_err = 1, frame_err = 0 |
| uart_rand_test | 4 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=14, got data = 14, parity_err = 1, frame_err = 0 |
| uart_rand_test | 5 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=1a, got data = 1a, parity_err = 1, frame_err = 0 |
| uart_rand_test | 6 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=92, got data = 92, parity_err = 1, frame_err = 0 |
| uart_rand_test | 7 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=dc, got data = dc, parity_err = 1, frame_err = 0 |
| uart_rand_test | 8 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=15, got data = 15, parity_err = 1, frame_err = 0 |
| uart_rand_test | 9 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=66, got data = 66, parity_err = 1, frame_err = 0 |
| uart_rand_test | 10 | FAIL | 640 | 160 | 160 | 5895 ns: [SB_TX] exp=d7, got data = d7, parity_err = 1, frame_err = 0 |
