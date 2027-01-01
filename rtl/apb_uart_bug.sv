// ============================================================
// 阶段 3 项目 DUT（注入 bug 版）：带 APB 寄存器接口的 UART
//
// *** 不要往下读！*** 整个文件复制进 design.sv 就行，读了就等于看了答案。
//
// 参数 BUG：0 = 和 apb_uart.sv 行为一样；1～8 = 各藏了一个 bug。
// 3.4 的回归在 BUG = 0 上全部通过以后，3.5 再用它检验你的环境。
//
// 规格见 3.1_设计规格.md。写参考模型、checker 的时候只看规格，不要照着 RTL 写。
//
// 这个文件里有 4 个模块，全部用同一个时钟 PCLK：
//   uart_sync_fifo   同步 FIFO，收和发各用一个
//   uart_tx          发送：字节 → 串行
//   uart_rx          接收：串行 → 字节
//   apb_uart         顶层：APB、寄存器、中断，把上面三个连起来
//
// 命名习惯：
//   xxx_q            一帧开始时锁存下来的配置，这一帧里不再变
//   apb_wr / apb_rd  这一拍完成了一次有效的 APB 写 / 读
// ============================================================
 
 
// ============================================================
// 同步 FIFO
//   rdata 是组合输出：不用等 pop，直接就能看到最早的那个数
//   clr   清空，优先级比 push 和 pop 高
// ============================================================
module uart_sync_fifo #(
  parameter int WIDTH = 8,
  parameter int DEPTH = 8,             // 2、4、8、16
  parameter bit OVERWRITE = 0
) (
  input  logic             clk,
  input  logic             rst_n,
  input  logic             clr,
 
  input  logic             push,
  input  logic [WIDTH-1:0] wdata,
  output logic             full,
 
  input  logic             pop,
  output logic [WIDTH-1:0] rdata,
  output logic             empty,
 
  output logic [4:0]       level       // 现在有几个数
);
  localparam int AW = $clog2(DEPTH);
 
  logic [WIDTH-1:0] mem [DEPTH];
  logic [AW-1:0]    wptr;
  logic [AW-1:0]    rptr;
  logic             do_push;
  logic             do_pop;
 
  assign full    = (level == DEPTH);
  assign empty   = (level == 0);
  assign do_push = push && (!full || OVERWRITE);
  assign do_pop  = pop  && !empty;     // 空了，读被忽略
  assign rdata   = mem[rptr];
 
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      wptr  <= 0;
      rptr  <= 0;
      level <= 0;
    end
    else if (clr) begin
      wptr  <= 0;
      rptr  <= 0;
      level <= 0;
    end
    else begin
      if (do_push) wptr <= wptr + 1'b1;
      if (do_pop)  rptr <= rptr + 1'b1;
 
      if (do_push && !full && !do_pop) level <= level + 1'b1;
      if (do_pop && !(do_push && !full)) level <= level - 1'b1;
    end
  end
 
  // 存储单元不需要复位，单独写
  always_ff @(posedge clk) begin
    if (do_push && !clr) mem[wptr] <= wdata;
  end
endmodule
 
 
// ============================================================
// 发送：从 FIFO 取一个字节，按 起始位 → 数据 → 校验 → 停止位 发出去
// ============================================================
module uart_tx #(
  parameter int BUG = 0
) (
  input  logic        clk,
  input  logic        rst_n,
 
  // 配置
  input  logic        en,
  input  logic        parity_en,
  input  logic        parity_odd,
  input  logic        stop2,
  input  logic [19:0] bit_len,         // 一位有几个 PCLK
 
  input  logic        abort,
 
  // 发送 FIFO
  input  logic        fifo_empty,
  input  logic [7:0]  fifo_data,
  output logic        fifo_pop,
 
  output logic        busy,
  output logic        txd
);
  typedef enum logic [2:0] {T_IDLE, T_START, T_DATA, T_PARITY, T_STOP} state_t;
 
  state_t      state;
  logic [19:0] cnt;                    // 当前这一位已经过了几个 PCLK
  logic [2:0]  bit_idx;                // 正在发第几个数据位
  logic        stop_idx;               // 正在发第几个停止位（0 或 1）
 
  // 一帧开始时锁存的数据和配置
  logic [7:0]  data_q;
  logic [19:0] bit_len_q;
  logic        parity_en_q;
  logic        parity_odd_q;
  logic        stop2_q;
 
  logic        bit_end;                // 当前这一位的最后一拍
  logic        last_stop;              // 正在发最后一个停止位
  logic        frame_end;              // 整帧的最后一拍
  logic        can_start;              // 发送端有空，可以开始新的一帧
  logic        start;                  // 这一拍开始新的一帧
 
  logic [19:0] cur_len;
  assign cur_len   = (BUG == 5) ? bit_len : bit_len_q;
  assign bit_end   = (cnt >= cur_len - 1'b1);
  assign last_stop = (state == T_STOP) && (stop_idx == stop2_q);
  assign frame_end = last_stop && bit_end;
  assign can_start = (state == T_IDLE) || frame_end;   // 上一帧刚发完，可以马上接下一帧
  assign start     = en && !fifo_empty && can_start;
  assign fifo_pop  = start;
 
  // ---------- 状态机 ----------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state        <= T_IDLE;
      cnt          <= 0;
      bit_idx      <= 0;
      stop_idx     <= 0;
      data_q       <= 0;
      bit_len_q    <= 16;
      parity_en_q  <= 0;
      parity_odd_q <= 0;
      stop2_q      <= 0;
    end
 
    else if (abort) begin
      state <= T_IDLE;
      cnt   <= 0;
    end
 
    // 1. 开始新的一帧：锁存数据和配置
    else if (start) begin
      state        <= T_START;
      cnt          <= 0;
      bit_idx      <= 0;
      stop_idx     <= 0;
      data_q       <= fifo_data;
      bit_len_q    <= bit_len;
      parity_en_q  <= parity_en;
      parity_odd_q <= parity_odd;
      stop2_q      <= stop2;
    end
 
    // 2. 空闲，没有数据要发：什么都不做
    else if (state == T_IDLE) begin
    end
 
    // 3. 当前这一位还没发完：继续数
    else if (!bit_end) begin
      cnt <= cnt + 1'b1;
    end
 
    // 4. 当前这一位发完了：决定下一位发什么
    else begin
      cnt <= 0;
      case (state)
        T_START: begin
          state <= T_DATA;
        end
 
        T_DATA: begin
          bit_idx <= bit_idx + 1'b1;
          if (bit_idx == 7) begin
            if (parity_en_q) state <= T_PARITY;
            else             state <= T_STOP;
          end
        end
 
        T_PARITY: begin
          state <= T_STOP;
        end
 
        T_STOP: begin
          if (last_stop) state    <= T_IDLE;
          else           stop_idx <= 1;
        end
 
        default: state <= T_IDLE;
      endcase
    end
  end
 
  // ---------- 串行输出 ----------
  // 用寄存器输出，避免毛刺，所以 txd 比 state 晚一拍
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      txd <= 1;
    end
    else begin
      case (state)
        T_START:  txd <= 0;
        T_DATA:   txd <= data_q[bit_idx];
        T_PARITY: txd <= (^data_q) ^ parity_odd_q;
        default:  txd <= 1;            // 空闲和停止位
      endcase
    end
  end
 
  // ---------- busy ----------
  // txd 晚一拍，所以 busy 也多保持一拍，正好盖住最后一个停止位
  logic active_q;
 
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) active_q <= 0;
    else        active_q <= (state != T_IDLE);
  end
 
  assign busy = (state != T_IDLE) || active_q;
endmodule
 
 
// ============================================================
// 接收：找到起始位，然后在每一位的正中间采样一次
//   收完一帧，done 拉高一拍，data / perr / ferr 同时有效
// ============================================================
module uart_rx #(
  parameter int BUG = 0
) (
  input  logic        clk,
  input  logic        rst_n,
 
  // 配置
  input  logic        en,
  input  logic        parity_en,
  input  logic        parity_odd,
  input  logic [19:0] bit_len,         // 一位有几个 PCLK
 
  input  logic        rxd,
 
  output logic        done,
  output logic [7:0]  data,
  output logic        perr,            // 校验错
  output logic        ferr             // 停止位错
);
  typedef enum logic [2:0] {R_IDLE, R_START, R_DATA, R_PARITY, R_STOP} state_t;
 
  state_t      state;
  logic [19:0] cnt;                    // 离上一次采样过了几个 PCLK
  logic [2:0]  bit_idx;                // 正在收第几个数据位
 
  // 检测到起始位时锁存的配置
  logic [19:0] bit_len_q;
  logic        parity_en_q;
  logic        parity_odd_q;
 
  // ---------- 同步 rxd，找下降沿 ----------
  logic rxd_meta;                      // 第 1 级同步，可能是亚稳态，不能直接用
  logic rxd_sync;                      // 第 2 级同步，下面都用这个
  logic rxd_prev;                      // rxd_sync 的上一拍
  logic falling;
 
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      rxd_meta <= 1;
      rxd_sync <= 1;
      rxd_prev <= 1;
    end
    else begin
      rxd_meta <= rxd;
      rxd_sync <= rxd_meta;
      rxd_prev <= rxd_sync;
    end
  end
 
  assign falling = rxd_prev && !rxd_sync;
 
  // ---------- 什么时候采样 ----------
  // 起始位只等半位，走到它的正中间；之后每次等一整位，所以一直落在正中间
  logic [19:0] wait_len;
  logic        sample;
 
  assign wait_len = (state == R_START) ? (bit_len_q / 2) : bit_len_q;
  assign sample   = (cnt == wait_len - 1'b1);
 
  // ---------- 状态机 ----------
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state        <= R_IDLE;
      cnt          <= 0;
      bit_idx      <= 0;
      bit_len_q    <= 16;
      parity_en_q  <= 0;
      parity_odd_q <= 0;
      data         <= 0;
      perr         <= 0;
      ferr         <= 0;
      done         <= 0;
    end
    else begin
      done <= 0;                       // 默认是 0，只在收完的那一拍变 1
 
      // 1. 接收关掉了：正在收的这一帧直接丢掉
      if (!en) begin
        state <= R_IDLE;
        cnt   <= 0;
      end
 
      // 2. 空闲：等下降沿，来了就锁存配置
      else if (state == R_IDLE) begin
        if (falling) begin
          state        <= R_START;
          cnt          <= 0;
          bit_idx      <= 0;
          perr         <= 0;
          bit_len_q    <= bit_len;
          parity_en_q  <= parity_en;
          parity_odd_q <= parity_odd;
        end
      end
 
      // 3. 还没到采样点：继续数
      else if (!sample) begin
        cnt <= cnt + 1'b1;
      end
 
      // 4. 到了采样点：看 rxd_sync 是什么
      else begin
        cnt <= 0;
        case (state)
          R_START: begin
            if (rxd_sync && (BUG != 6)) state <= R_IDLE;
            else                        state <= R_DATA;
          end
 
          R_DATA: begin
            data[bit_idx] <= rxd_sync;         // LSB 先到
            bit_idx       <= bit_idx + 1'b1;
            if (bit_idx == 7) begin
              if (parity_en_q) state <= R_PARITY;
              else             state <= R_STOP;
            end
          end
 
          R_PARITY: begin
            perr  <= (rxd_sync != ((^data) ^ parity_odd_q));
            state <= R_STOP;
          end
 
          R_STOP: begin
            ferr  <= !rxd_sync;
            done  <= 1;
            state <= R_IDLE;
          end
 
          default: state <= R_IDLE;
        endcase
      end
    end
  end
endmodule
 
 
// ============================================================
// 顶层
//   1. APB 译码    2. 配置寄存器    3. 发送    4. 接收
//   5. 环回        6. 中断          7. 读数据
// ============================================================
module apb_uart #(
  parameter int FIFO_DEPTH = 8,        // 2、4、8、16
  parameter int BUG        = 0         // 0 = 正确；1～8 = 各有一个 bug
) (
  input  logic        PCLK,
  input  logic        PRESETn,
 
  // APB3 从机
  input  logic        PSEL,
  input  logic        PENABLE,
  input  logic        PWRITE,
  input  logic [7:0]  PADDR,
  input  logic [31:0] PWDATA,
  output logic [31:0] PRDATA,
  output logic        PREADY,
  output logic        PSLVERR,
 
  // 串口
  input  logic        rxd,
  output logic        txd,
 
  // 中断
  output logic        irq
);
  // 寄存器地址
  localparam logic [7:0] ADDR_CTRL     = 8'h00;
  localparam logic [7:0] ADDR_BAUD     = 8'h04;
  localparam logic [7:0] ADDR_STATUS   = 8'h08;
  localparam logic [7:0] ADDR_TXDATA   = 8'h0C;
  localparam logic [7:0] ADDR_RXDATA   = 8'h10;
  localparam logic [7:0] ADDR_INT_STAT = 8'h14;
  localparam logic [7:0] ADDR_INT_EN   = 8'h18;
 
  // ----------------------------------------------------------
  // 1. APB 译码
  // ----------------------------------------------------------
  logic access;                        // access 拍。PREADY 恒为 1，所以这一拍就完成
  logic addr_err;                      // 地址超出范围，或者没有 4 字节对齐
  logic apb_wr;
  logic apb_rd;
 
  assign access   = PSEL && PENABLE;
  assign addr_err = (PADDR > ADDR_INT_EN) || (PADDR[1:0] != 0);
  assign apb_wr   = access &&  PWRITE && !addr_err;
  assign apb_rd   = access && !PWRITE && !addr_err;
 
  assign PREADY   = 1;
  assign PSLVERR  = access && addr_err;
 
  // ----------------------------------------------------------
  // 2. 配置寄存器：CTRL、BAUD、INT_EN
  // ----------------------------------------------------------
  logic        tx_en;
  logic        rx_en;
  logic        parity_en;
  logic        parity_odd;
  logic        stop2;
  logic        loopback;
  logic [15:0] baud_div;
  logic [5:0]  int_en;
 
  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      tx_en      <= 0;
      rx_en      <= 0;
      parity_en  <= 0;
      parity_odd <= 0;
      stop2      <= 0;
      loopback   <= 0;
      baud_div   <= 1;
      int_en     <= 0;
    end
    else if (apb_wr) begin
      case (PADDR)
        ADDR_CTRL: begin
          tx_en      <= PWDATA[0];
          rx_en      <= PWDATA[1];
          parity_en  <= PWDATA[2];
          parity_odd <= PWDATA[3];
          stop2      <= PWDATA[4];
          loopback   <= PWDATA[5];
        end
        ADDR_BAUD:   baud_div <= PWDATA[15:0];
        ADDR_INT_EN: int_en   <= (BUG == 7) ? {int_en[5], PWDATA[4:0]} : PWDATA[5:0];
        default: ;                     // 其他寄存器不在这里处理
      endcase
    end
  end
 
  // CTRL 的两个清除位不用存，写 1 的那一拍直接清 FIFO
  logic tx_clr;
  logic rx_clr;
 
  assign tx_clr = apb_wr && (PADDR == ADDR_CTRL) && PWDATA[8];
  assign rx_clr = apb_wr && (PADDR == ADDR_CTRL) && PWDATA[9];
 
  // 一位的长度 = 16 * DIV 个 PCLK；DIV = 0 按 1 处理
  logic [19:0] bit_len;
 
  always_comb begin
    if (baud_div == 0) bit_len = 16;
    else               bit_len = {baud_div, 4'b0000};
  end
 
  // ----------------------------------------------------------
  // 3. 发送：写 TXDATA → 发送 FIFO → uart_tx → tx_line
  // ----------------------------------------------------------
  logic       tx_push;                 // CPU 写 TXDATA
  logic       tx_pop;                  // uart_tx 取走一个
  logic [7:0] tx_head;                 // FIFO 里最早的数
  logic       tx_full;
  logic       tx_empty;
  logic [4:0] tx_level;
  logic       tx_busy;
  logic       tx_line;
 
  assign tx_push = apb_wr && (PADDR == ADDR_TXDATA);
 
  uart_sync_fifo #(.WIDTH(8), .DEPTH(FIFO_DEPTH)) u_tx_fifo (
    .clk   (PCLK),
    .rst_n (PRESETn),
    .clr   (tx_clr),
    .push  (tx_push),
    .wdata (PWDATA[7:0]),
    .full  (tx_full),
    .pop   (tx_pop),
    .rdata (tx_head),
    .empty (tx_empty),
    .level (tx_level)
  );
 
  uart_tx #(.BUG(BUG)) u_tx (
    .clk        (PCLK),
    .rst_n      (PRESETn),
    .en         (tx_en),
    .parity_en  (parity_en),
    .parity_odd (parity_odd ^ (BUG == 4)),
    .stop2      (stop2 && (BUG != 2)),
    .bit_len    (bit_len),
    .abort      (tx_clr && (BUG == 8)),
    .fifo_empty (tx_empty),
    .fifo_data  (tx_head),
    .fifo_pop   (tx_pop),
    .busy       (tx_busy),
    .txd        (tx_line)
  );
 
  // ----------------------------------------------------------
  // 4. 接收：rx_line → uart_rx → 接收 FIFO → 读 RXDATA
  //    FIFO 里每个数 10 位：{停止位错, 校验错, 数据}
  // ----------------------------------------------------------
  logic       rx_line;
  logic       rx_done;                 // uart_rx 收完一帧
  logic [7:0] rx_byte;
  logic       rx_perr;
  logic       rx_ferr;
  logic       rx_push;                 // 这一帧真的进了 FIFO
  logic       rx_drop;                 // FIFO 满了，这一帧被丢掉
  logic       rx_pop;                  // CPU 读 RXDATA
  logic [9:0] rx_head;                 // FIFO 里最早的数
  logic       rx_full;
  logic       rx_empty;
  logic [4:0] rx_level;
 
  // 正好碰上清空 FIFO 的那一帧，既不算进了 FIFO，也不算溢出
  assign rx_push = rx_done && !rx_clr && !rx_full;
  assign rx_drop = rx_done && !rx_clr &&  rx_full;
  logic rx_wr;
  assign rx_wr   = (BUG == 3) ? (rx_done && !rx_clr) : rx_push;
 
  assign rx_pop  = apb_rd && (PADDR == ADDR_RXDATA);
 
  uart_rx #(.BUG(BUG)) u_rx (
    .clk        (PCLK),
    .rst_n      (PRESETn),
    .en         (rx_en),
    .parity_en  (parity_en),
    .parity_odd (parity_odd ^ (BUG == 4)),
    .bit_len    (bit_len),
    .rxd        (rx_line),
    .done       (rx_done),
    .data       (rx_byte),
    .perr       (rx_perr),
    .ferr       (rx_ferr)
  );
 
  uart_sync_fifo #(.WIDTH(10), .DEPTH(FIFO_DEPTH), .OVERWRITE(BUG == 3)) u_rx_fifo (
    .clk   (PCLK),
    .rst_n (PRESETn),
    .clr   (rx_clr),
    .push  (rx_wr),
    .wdata ({rx_ferr, rx_perr, rx_byte}),
    .full  (rx_full),
    .pop   (rx_pop),
    .rdata (rx_head),
    .empty (rx_empty),
    .level (rx_level)
  );
 
  // ----------------------------------------------------------
  // 5. 环回：发送端在内部接到接收端，txd 引脚保持 1
  // ----------------------------------------------------------
  assign rx_line = loopback ? tx_line : rxd;
  assign txd     = loopback ? 1'b1    : tx_line;
 
  // ----------------------------------------------------------
  // 6. 中断
  // ----------------------------------------------------------
  logic [5:0] int_stat;
  logic [5:0] int_set;                 // 这一拍哪些事件发生了
  logic [5:0] int_clr;                 // 这一拍软件要清哪些位
 
  assign int_set[0] = tx_pop && (tx_level == 1) && !tx_push;   // tx_empty：最后一个被取走
  assign int_set[1] = rx_push;                                 // rx_avail：收到一个字节
  assign int_set[2] = tx_push && tx_full;                      // tx_ovf：满了还写
  assign int_set[3] = rx_drop;                                 // rx_ovf：满了还收
  assign int_set[4] = rx_push && rx_perr;                      // parity_err
  assign int_set[5] = rx_push && rx_ferr;                      // frame_err
 
  always_comb begin
    int_clr = 0;
    if (apb_wr && (PADDR == ADDR_INT_STAT)) int_clr = PWDATA[5:0];
  end
 
  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) int_stat <= 0;
    else          int_stat <= (BUG == 1) ? ((int_stat | int_set) & ~int_clr)
                                    : ((int_stat & ~int_clr) | int_set);
  end
 
  assign irq = |(int_stat & int_en);
 
  // ----------------------------------------------------------
  // 7. 读数据。没有列出来的位和地址都读回 0
  // ----------------------------------------------------------
  always_comb begin
    PRDATA = 0;
    if (apb_rd) begin
      case (PADDR)
        ADDR_CTRL: begin
          PRDATA[0] = tx_en;
          PRDATA[1] = rx_en;
          PRDATA[2] = parity_en;
          PRDATA[3] = parity_odd;
          PRDATA[4] = stop2;
          PRDATA[5] = loopback;
        end
        ADDR_BAUD: begin
          PRDATA[15:0] = baud_div;
        end
        ADDR_STATUS: begin
          PRDATA[0]     = tx_empty;
          PRDATA[1]     = tx_full;
          PRDATA[2]     = rx_empty;
          PRDATA[3]     = rx_full;
          PRDATA[4]     = tx_busy;
          PRDATA[12:8]  = tx_level;
          PRDATA[20:16] = rx_level;
        end
        ADDR_RXDATA: begin
          if (!rx_empty) PRDATA[9:0] = rx_head;
        end
        ADDR_INT_STAT: begin
          PRDATA[5:0] = int_stat;
        end
        ADDR_INT_EN: begin
          PRDATA[5:0] = int_en;
        end
        default: ;                     // TXDATA 只能写，读回 0
      endcase
    end
  end
endmodule
 