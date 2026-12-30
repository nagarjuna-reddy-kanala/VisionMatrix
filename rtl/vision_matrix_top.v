//======================================================================
// Module: vision_matrix_top
// Description: Top-level VisionMatrix multi-precision accelerator.
//              Supports 2x2 and 4x4 signed INT8 / INT16 matrices.
//======================================================================
module vision_matrix_top (
    input  wire                clk,
    input  wire                rst,
    input  wire                start,
    input  wire                mode,        // 0: INT8, 1: INT16
    input  wire                matrix_size, // 0: 2x2,  1: 4x4
    input  wire                wr_en,
    input  wire                wr_sel,      // 0: Matrix A, 1: Matrix B
    input  wire [3:0]          wr_addr,
    input  wire signed [15:0]  wr_data,
    input  wire [3:0]          rd_addr,
    output wire signed [31:0]  rd_data,
    output reg                 busy,
    output reg                 done
);

    reg signed [15:0] mem_a [0:15];
    reg signed [15:0] mem_b [0:15];
    reg signed [31:0] mem_c [0:15];

    integer i;

    localparam S_IDLE    = 2'd0;
    localparam S_COMPUTE = 2'd1;
    localparam S_STORE   = 2'd2;
    localparam S_DONE    = 2'd3;

    reg [1:0] state;
    reg [1:0] tile_cnt;
    reg [1:0] k_cnt;

    wire [1:0] max_k    = matrix_size ? 2'd3 : 2'd1;
    wire [1:0] max_tile = matrix_size ? 2'd3 : 2'd0;

    wire [1:0] row_base = matrix_size ? {tile_cnt[1], 1'b0} : 2'd0;
    wire [1:0] col_base = matrix_size ? {tile_cnt[0], 1'b0} : 2'd0;

    wire [3:0] addr_a0 = matrix_size ? ({row_base, 2'b00} + {2'b00, k_cnt})
                                     : {2'b00, 1'b0, k_cnt[0]};
    wire [3:0] addr_a1 = matrix_size ? ({row_base + 2'd1, 2'b00} + {2'b00, k_cnt})
                                     : {2'b00, 1'b1, k_cnt[0]};

    wire [3:0] addr_b0 = matrix_size ? ({k_cnt, 2'b00} + {2'b00, col_base})
                                     : {2'b00, k_cnt[0], 1'b0};
    wire [3:0] addr_b1 = matrix_size ? ({k_cnt, 2'b00} + {2'b00, col_base + 2'd1})
                                     : {2'b00, k_cnt[0], 1'b1};

    wire signed [15:0] a0 = mem_a[addr_a0];
    wire signed [15:0] a1 = mem_a[addr_a1];
    wire signed [15:0] b0 = mem_b[addr_b0];
    wire signed [15:0] b1 = mem_b[addr_b1];

    wire mac_en    = (state == S_COMPUTE);
    wire clear_acc = (state == S_COMPUTE) && (k_cnt == 2'd0);

    wire signed [31:0] c00, c01, c10, c11;

    mac_array_2x2 u_mac_array (
        .clk       (clk),
        .rst       (rst),
        .en        (mac_en),
        .clear_acc (clear_acc),
        .mode      (mode),
        .a0        (a0),
        .a1        (a1),
        .b0        (b0),
        .b1        (b1),
        .c00       (c00),
        .c01       (c01),
        .c10       (c10),
        .c11       (c11)
    );

    wire [3:0] addr_c00 = matrix_size ? ({row_base, 2'b00} + {2'b00, col_base})        : 4'd0;
    wire [3:0] addr_c01 = matrix_size ? ({row_base, 2'b00} + {2'b00, col_base + 2'd1}) : 4'd1;
    wire [3:0] addr_c10 = matrix_size ? ({row_base + 2'd1, 2'b00} + {2'b00, col_base})        : 4'd2;
    wire [3:0] addr_c11 = matrix_size ? ({row_base + 2'd1, 2'b00} + {2'b00, col_base + 2'd1}) : 4'd3;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 16; i = i + 1) begin
                mem_a[i] <= 16'sd0;
                mem_b[i] <= 16'sd0;
            end
        end else if (wr_en && !busy) begin
            if (!wr_sel)
                mem_a[wr_addr] <= wr_data;
            else
                mem_b[wr_addr] <= wr_data;
        end
    end

    assign rd_data = mem_c[rd_addr];

    always @(posedge clk) begin
        if (rst) begin
            state    <= S_IDLE;
            tile_cnt <= 2'd0;
            k_cnt    <= 2'd0;
            busy     <= 1'b0;
            done     <= 1'b0;
            for (i = 0; i < 16; i = i + 1)
                mem_c[i] <= 32'sd0;
        end else begin
            case (state)
                S_IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        busy     <= 1'b1;
                        tile_cnt <= 2'd0;
                        k_cnt    <= 2'd0;
                        state    <= S_COMPUTE;
                    end else begin
                        busy <= 1'b0;
                    end
                end

                S_COMPUTE: begin
                    if (k_cnt == max_k) begin
                        state <= S_STORE;
                    end else begin
                        k_cnt <= k_cnt + 2'd1;
                    end
                end

                S_STORE: begin
                    mem_c[addr_c00] <= c00;
                    mem_c[addr_c01] <= c01;
                    mem_c[addr_c10] <= c10;
                    mem_c[addr_c11] <= c11;

                    if (tile_cnt == max_tile) begin
                        state <= S_DONE;
                    end else begin
                        tile_cnt <= tile_cnt + 2'd1;
                        k_cnt    <= 2'd0;
                        state    <= S_COMPUTE;
                    end
                end

                S_DONE: begin
                    busy  <= 1'b0;
                    done  <= 1'b1;
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

endmodule
