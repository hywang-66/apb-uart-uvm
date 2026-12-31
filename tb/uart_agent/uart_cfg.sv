class uart_cfg extends uvm_object;
  `uvm_object_utils(uart_cfg)
  int unsigned div        = 1;    // 和 BAUD 的复位值一样
  bit          parity_en  = 0;
  // 还有 parity_odd、stop2
  bit          parity_odd = 0;
  bit          stop2 = 0;
  // new
  function new(string name = "uart_cfg");
    super.new(name);
  endfunction

  // 一位占几个 PCLK
  function int unsigned bit_clks();
    return 16 * (div == 0 ? 1 : div);
  endfunction
endclass