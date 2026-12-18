// ============================================================================
// Module Name: mem_wrapper
// Description: Memory Wrapper for 128x8 FIFO Storage
//              Directly instantiates the course foundry SRAM macro (ram_256x16A)
//              with a clean single-port (1RW) interface for Stage 5 MBIST
//              and Stage 7 Genus Synthesis.
// Compliance:  Capstone Stage 4 (Memory Integration) & Rule 2 (>= 2 Memories)
// ============================================================================

`timescale 1ns/1ps

module mem_wrapper (
    input  wire        clk,
    input  wire        en,
    input  wire        we,
    input  wire [6:0]  addr,
    input  wire [7:0]  din,
    output wire [7:0]  dout
    , input wire BIST_SETUP, input wire mcp_bounding_to_en, 
    input wire scan_to_en, input wire memory_bypass_to_en, 
    input wire MEM0_BIST_COLLAR_SI, output wire BIST_SO, output wire BIST_GO, 
    input wire BIST_COLLAR_DIAG_EN, input wire ltest_to_en, 
    input wire BIST_WRITEENABLE, input wire BIST_SELECT, input wire BIST_CMP, 
    input wire INCLUDE_MEM_RESULTS_REG, input wire [3:0] BIST_COL_ADD, 
    input wire [3:0] BIST_ROW_ADD, input wire BIST_COLLAR_EN0, 
    input wire BIST_RUN_TO_COLLAR0, input wire BIST_ASYNC_RESET, 
    input wire to_interfaces_tck, input wire BIST_TESTDATA_SELECT_TO_COLLAR, 
    input wire BIST_ON_TO_COLLAR, input wire [1:0] BIST_WRITE_DATA, 
    input wire [1:0] BIST_EXPECT_DATA, input wire CHKBCI_PHASE, 
    input wire BIST_SHIFT_COLLAR, input wire BIST_COLLAR_SETUP, 
    input wire BIST_CLEAR_DEFAULT, input wire BIST_CLEAR, 
    input wire BIST_COLLAR_HOLD, input wire FREEZE_STOP_ERROR, 
    input wire ERROR_CNT_ZERO, input wire MBISTPG_RESET_REG_SETUP2);

    // ------------------------------------------------------------------------
    // Hardware Foundry SRAM Macro (ram_256x16A)
    // Configured as 128x8 by tying MSB of address A to 0 and padding D to 16-bit
    // ------------------------------------------------------------------------
    wire [15:0] ram_q;
    
    wire [7:0] u_sram_macro_interface_inst_A;
    wire WEN, CEN;
    wire [15:0] u_sram_macro_interface_inst_D, u_sram_macro_Q;
    wire        ram_cen  = !en;
    wire        ram_wen  = !we;
    wire [7:0]  ram_addr = {1'b0, addr};
    wire [15:0] ram_din  = {8'h00, din};

    ram_256x16A u_sram_macro (
        .CLK (clk),
        .CEN (CEN),
        .WEN (WEN),
        .A   (u_sram_macro_interface_inst_A),
        .D   (u_sram_macro_interface_inst_D),
        .Q   (u_sram_macro_Q)
    );

    assign dout = ram_q[7:0];


  uart_spi_bridge_rtl1_tessent_mbist_c1_interface_m1 u_sram_macro_interface_inst(
      .WEN_IN(ram_wen), .CEN_IN(ram_cen), .A_IN(ram_addr[7:0]), .D_IN(ram_din[15:0]), 
      .Q_IN(u_sram_macro_Q), .TCK(to_interfaces_tck), .BIST_CMP(BIST_CMP), .INCLUDE_MEM_RESULTS_REG(INCLUDE_MEM_RESULTS_REG), 
      .BIST_WRITEENABLE(BIST_WRITEENABLE), .BIST_SELECT(BIST_SELECT), .BIST_COL_ADD(BIST_COL_ADD[3:0]), 
      .BIST_ROW_ADD(BIST_ROW_ADD[3:0]), .BIST_WRITE_DATA(BIST_WRITE_DATA[1:0]), 
      .CHKBCI_PHASE(CHKBCI_PHASE), .BIST_TESTDATA_SELECT_TO_COLLAR(BIST_TESTDATA_SELECT_TO_COLLAR), 
      .MEM_BYPASS_EN(memory_bypass_to_en), .SCAN_SHIFT_EN(scan_to_en), .MCP_BOUNDING_EN(mcp_bounding_to_en), 
      .BIST_ON(BIST_ON_TO_COLLAR), .BIST_RUN(BIST_RUN_TO_COLLAR0), .BIST_ASYNC_RESETN(BIST_ASYNC_RESET), 
      .BIST_CLK(clk), .BIST_SHIFT_COLLAR(BIST_SHIFT_COLLAR), .BIST_EXPECT_DATA(BIST_EXPECT_DATA[1:0]), 
      .BIST_SI(MEM0_BIST_COLLAR_SI), .BIST_COLLAR_SETUP(BIST_COLLAR_SETUP), .BIST_COLLAR_HOLD(BIST_COLLAR_HOLD), 
      .BIST_DIAG_EN(BIST_COLLAR_DIAG_EN), .BIST_CLEAR_DEFAULT(BIST_CLEAR_DEFAULT), 
      .BIST_CLEAR(BIST_CLEAR), .BIST_SETUP0(BIST_SETUP), .LV_TM(ltest_to_en), .FREEZE_STOP_ERROR(FREEZE_STOP_ERROR), 
      .BIST_COLLAR_EN(BIST_COLLAR_EN0), .RESET_REG_SETUP2(MBISTPG_RESET_REG_SETUP2), 
      .ERROR_CNT_ZERO(ERROR_CNT_ZERO), .WEN(WEN), .CEN(CEN), .A(u_sram_macro_interface_inst_A), 
      .D(u_sram_macro_interface_inst_D), .Q(ram_q[15:0]), .SCAN_OBS_FLOPS(), .BIST_SO(BIST_SO), 
      .BIST_GO(BIST_GO)
  );
endmodule