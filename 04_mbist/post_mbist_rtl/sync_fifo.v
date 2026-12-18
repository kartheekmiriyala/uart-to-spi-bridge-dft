// ============================================================================
// Module Name: sync_fifo
// Description: Synchronous First-Word Fall-Through (FWFT) FIFO Buffer
//              Integrated with course single-port SRAM macro (ram_256x16A).
//              Features a 2-stage output staging/skid buffer to resolve
//              1-cycle synchronous SRAM read latency and single-port collisions.
// Compliance:  Capstone Rule 2 (>= 2 memory instances genuinely used by design)
// ============================================================================

`timescale 1ns/1ps

module sync_fifo #(
    parameter integer DATA_WIDTH = 8,
    parameter integer ADDR_WIDTH = 7 // Depth = 2^7 = 128 entries
)(
    input  wire                  clk,     // Master clock
    input  wire                  rst_n,   // Asynchronous active-low reset
    input  wire                  wr_en,   // Write enable
    input  wire [DATA_WIDTH-1:0] din,     // Data input
    output wire                  full,    // FIFO full flag
    input  wire                  rd_en,   // Read enable
    output wire [DATA_WIDTH-1:0] dout,    // Data output (head of FIFO)
    output wire                  empty,   // FIFO empty flag
    output wire [ADDR_WIDTH:0]   count    // Number of elements currently in FIFO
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

    localparam integer DEPTH = (1 << ADDR_WIDTH);

    // ------------------------------------------------------------------------
    // SRAM Address Pointers and Internal Count
    // ------------------------------------------------------------------------
    reg [ADDR_WIDTH-1:0] wr_ptr;
    reg [ADDR_WIDTH-1:0] rd_ptr;
    reg [ADDR_WIDTH:0]   sram_count;

    // ------------------------------------------------------------------------
    // 2-Entry Output Staging Buffer (Resolves 1-cycle latency & 1RW arbitration)
    // ------------------------------------------------------------------------
    reg [DATA_WIDTH-1:0] out_reg;
    reg                  out_valid;
    reg [DATA_WIDTH-1:0] skid_reg;
    reg                  skid_valid;
    reg                  sram_read_pending;

    // Total elements across output buffer + in-flight read + SRAM
    wire [ADDR_WIDTH:0] total_count = sram_count +
                                      (sram_read_pending ? 1'b1 : 1'b0) +
                                      (out_valid ? 1'b1 : 1'b0) +
                                      (skid_valid ? 1'b1 : 1'b0);

    assign empty = (total_count == {(ADDR_WIDTH+1){1'b0}});
    assign full  = (total_count >= DEPTH);
    assign count = total_count;
    assign dout  = out_reg;

    // External push / pop qualification
    wire push = wr_en && !full;
    wire pop  = rd_en && !empty;

    // ------------------------------------------------------------------------
    // SRAM Port Control
    // ------------------------------------------------------------------------
    // Push writes to SRAM when output buffer cannot absorb directly
    wire push_to_sram = push && (out_valid && (skid_valid || (sram_count != 0) || sram_read_pending));

    // Refill read from SRAM when skid has room and SRAM holds data (writes take priority)
    wire sram_read_req = (sram_count != 0) &&
                         !sram_read_pending &&
                         (!skid_valid || pop) &&
                         !push_to_sram;

    wire                  sram_en   = push_to_sram || sram_read_req;
    wire                  sram_we   = push_to_sram;
    wire [ADDR_WIDTH-1:0] sram_addr = push_to_sram ? wr_ptr : rd_ptr;
    wire [DATA_WIDTH-1:0] sram_din  = din;
    wire [DATA_WIDTH-1:0] sram_dout;

    // ------------------------------------------------------------------------
    // Memory Wrapper Instance (Binds to course ram_256x16A)
    // ------------------------------------------------------------------------
    mem_wrapper u_mem (
        .clk  (clk),
        .en   (sram_en),
        .we   (sram_we),
        .addr (sram_addr),
        .din  (sram_din),
        .dout (sram_dout), .BIST_SETUP(BIST_SETUP), .mcp_bounding_to_en(mcp_bounding_to_en), 
                       .scan_to_en(scan_to_en), .memory_bypass_to_en(memory_bypass_to_en), 
                       .MEM0_BIST_COLLAR_SI(MEM0_BIST_COLLAR_SI), .BIST_SO(BIST_SO), 
                       .BIST_GO(BIST_GO), .BIST_COLLAR_DIAG_EN(BIST_COLLAR_DIAG_EN), 
                       .ltest_to_en(ltest_to_en), .BIST_WRITEENABLE(BIST_WRITEENABLE), 
                       .BIST_SELECT(BIST_SELECT), .BIST_CMP(BIST_CMP), 
                       .INCLUDE_MEM_RESULTS_REG(INCLUDE_MEM_RESULTS_REG), 
                       .BIST_COL_ADD(BIST_COL_ADD[3:0]), .BIST_ROW_ADD(BIST_ROW_ADD[3:0]), 
                       .BIST_COLLAR_EN0(BIST_COLLAR_EN0), 
                       .BIST_RUN_TO_COLLAR0(BIST_RUN_TO_COLLAR0), 
                       .BIST_ASYNC_RESET(BIST_ASYNC_RESET), 
                       .to_interfaces_tck(to_interfaces_tck), 
                       .BIST_TESTDATA_SELECT_TO_COLLAR(BIST_TESTDATA_SELECT_TO_COLLAR), 
                       .BIST_ON_TO_COLLAR(BIST_ON_TO_COLLAR), 
                       .BIST_WRITE_DATA(BIST_WRITE_DATA[1:0]), 
                       .BIST_EXPECT_DATA(BIST_EXPECT_DATA[1:0]), 
                       .CHKBCI_PHASE(CHKBCI_PHASE), .BIST_SHIFT_COLLAR(BIST_SHIFT_COLLAR), 
                       .BIST_COLLAR_SETUP(BIST_COLLAR_SETUP), 
                       .BIST_CLEAR_DEFAULT(BIST_CLEAR_DEFAULT), .BIST_CLEAR(BIST_CLEAR), 
                       .BIST_COLLAR_HOLD(BIST_COLLAR_HOLD), 
                       .FREEZE_STOP_ERROR(FREEZE_STOP_ERROR), .ERROR_CNT_ZERO(ERROR_CNT_ZERO), 
                       .MBISTPG_RESET_REG_SETUP2(MBISTPG_RESET_REG_SETUP2)
    );

    // ------------------------------------------------------------------------
    // FIFO Control and Pipeline Management
    // ------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr            <= {ADDR_WIDTH{1'b0}};
            rd_ptr            <= {ADDR_WIDTH{1'b0}};
            sram_count        <= {(ADDR_WIDTH+1){1'b0}};
            out_reg           <= {DATA_WIDTH{1'b0}};
            out_valid         <= 1'b0;
            skid_reg          <= {DATA_WIDTH{1'b0}};
            skid_valid        <= 1'b0;
            sram_read_pending <= 1'b0;
        end else begin
            // 1. SRAM pointer & count tracking
            if (push_to_sram) begin
                wr_ptr     <= wr_ptr + 1'b1;
                sram_count <= sram_count + 1'b1;
            end

            if (sram_read_req) begin
                rd_ptr            <= rd_ptr + 1'b1;
                sram_count        <= sram_count - 1'b1;
                sram_read_pending <= 1'b1;
            end else if (sram_read_pending) begin
                sram_read_pending <= 1'b0;
            end

            // 2. Output and Skid Buffer Updating
            case ({push && !push_to_sram, pop, sram_read_pending})

                // --- No push-to-buffer, No pop, Read arriving ---
                3'b001: begin
                    if (!out_valid) begin
                        out_reg   <= sram_dout;
                        out_valid <= 1'b1;
                    end else begin
                        skid_reg   <= sram_dout;
                        skid_valid <= 1'b1;
                    end
                end

                // --- No push-to-buffer, Pop, No read arriving ---
                3'b010: begin
                    if (skid_valid) begin
                        out_reg    <= skid_reg;
                        skid_valid <= 1'b0;
                    end else begin
                        out_valid  <= 1'b0;
                    end
                end

                // --- No push-to-buffer, Pop, Read arriving ---
                3'b011: begin
                    if (skid_valid) begin
                        out_reg  <= skid_reg;
                        skid_reg <= sram_dout;
                    end else begin
                        out_reg <= sram_dout;
                    end
                end

                // --- Push-to-buffer, No pop, No read arriving ---
                3'b100: begin
                    if (!out_valid) begin
                        out_reg   <= din;
                        out_valid <= 1'b1;
                    end else begin
                        skid_reg   <= din;
                        skid_valid <= 1'b1;
                    end
                end

                // --- Push-to-buffer, No pop, Read arriving ---
                3'b101: begin
                    if (!out_valid) begin
                        out_reg    <= sram_dout;
                        out_valid  <= 1'b1;
                        skid_reg   <= din;
                        skid_valid <= 1'b1;
                    end else begin
                        skid_reg   <= sram_dout;
                        skid_valid <= 1'b1;
                    end
                end

                // --- Push-to-buffer, Pop, No read arriving ---
                3'b110: begin
                    if (skid_valid) begin
                        out_reg  <= skid_reg;
                        skid_reg <= din;
                    end else begin
                        out_reg <= din;
                    end
                end

                // --- Push-to-buffer, Pop, Read arriving ---
                3'b111: begin
                    if (skid_valid) begin
                        out_reg    <= skid_reg;
                        skid_reg   <= sram_dout;
                    end else begin
                        out_reg    <= sram_dout;
                        skid_reg   <= din;
                        skid_valid <= 1'b1;
                    end
                end

                default: begin
                    // Idle (3'b000)
                end
            endcase
        end
    end

endmodule