`timescale 1ns/1ps

module tb_vision_matrix;

    reg                clk;
    reg                rst;
    reg                start;
    reg                mode;
    reg                matrix_size;
    reg                wr_en;
    reg                wr_sel;
    reg  [3:0]         wr_addr;
    reg  signed [15:0] wr_data;
    reg  [3:0]         rd_addr;
    wire signed [31:0] rd_data;
    wire               busy;
    wire               done;

    vision_matrix_top dut (
        .clk         (clk),
        .rst         (rst),
        .start       (start),
        .mode        (mode),
        .matrix_size (matrix_size),
        .wr_en       (wr_en),
        .wr_sel      (wr_sel),
        .wr_addr     (wr_addr),
        .wr_data     (wr_data),
        .rd_addr     (rd_addr),
        .rd_data     (rd_data),
        .busy        (busy),
        .done        (done)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;

    integer pass_cnt = 0;
    integer fail_cnt = 0;

    task automatic write_elem(input sel, input [3:0] addr, input signed [15:0] val);
        begin
            @(posedge clk);
            wr_en   <= 1'b1;
            wr_sel  <= sel;
            wr_addr <= addr;
            wr_data <= val;
            @(posedge clk);
            wr_en   <= 1'b0;
        end
    endtask

    task automatic run_and_check(
        input [127:0] test_name,
        input         t_mode,
        input         t_size,
        input integer N
    );
        integer r, c, k;
        reg signed [15:0] a_mat [0:15];
        reg signed [15:0] b_mat [0:15];
        reg signed [31:0] expected;
        integer errs;
        begin
            mode        = t_mode;
            matrix_size = t_size;
            errs        = 0;

            for (r = 0; r < N; r = r + 1) begin
                for (c = 0; c < N; c = c + 1) begin
                    if (test_name == "ZERO") begin
                        a_mat[r*N+c] = 16'sd0;
                        b_mat[r*N+c] = 16'sd0;
                    end else if (test_name == "IDENTITY") begin
                        a_mat[r*N+c] = (r == c) ? 16'sd1 : 16'sd0;
                        b_mat[r*N+c] = t_mode ? ($signed($random) % 1000) : ($signed($random) % 100);
                    end else begin
                        a_mat[r*N+c] = t_mode ? ($signed($random) % 1000) : ($signed($random) % 100);
                        b_mat[r*N+c] = t_mode ? ($signed($random) % 1000) : ($signed($random) % 100);
                    end
                    write_elem(1'b0, (r*N+c), a_mat[r*N+c]);
                    write_elem(1'b1, (r*N+c), b_mat[r*N+c]);
                end
            end

            @(posedge clk);
            start <= 1'b1;
            @(posedge clk);
            start <= 1'b0;

            wait (done == 1'b1);
            @(posedge clk);

            for (r = 0; r < N; r = r + 1) begin
                for (c = 0; c < N; c = c + 1) begin
                    expected = 32'sd0;
                    for (k = 0; k < N; k = k + 1) begin
                        expected = expected + (a_mat[r*N+k] * b_mat[k*N+c]);
                    end
                    rd_addr = r*N + c;
                    #1;
                    if (rd_data !== expected) begin
                        $display("  [FAIL] %0s (mode=%0d, %0dx%0d) C[%0d][%0d]: got=%0d expected=%0d",
                                 test_name, t_mode, N, N, r, c, rd_data, expected);
                        errs = errs + 1;
                    end
                end
            end

            if (errs == 0) begin
                $display("[PASS] %0s (mode=%s, size=%0dx%0d)",
                         test_name, t_mode ? "INT16" : "INT8", N, N);
                pass_cnt = pass_cnt + 1;
            end else begin
                fail_cnt = fail_cnt + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("reports/vision_matrix.vcd");
        $dumpvars(0, tb_vision_matrix);

        rst         = 1'b1;
        start       = 1'b0;
        mode        = 1'b0;
        matrix_size = 1'b0;
        wr_en       = 1'b0;
        wr_sel      = 1'b0;
        wr_addr     = 4'd0;
        wr_data     = 16'sd0;
        rd_addr     = 4'd0;

        repeat (3) @(posedge clk);
        rst = 1'b0;

        run_and_check("ZERO",     1'b0, 1'b0, 2);
        run_and_check("IDENTITY", 1'b0, 1'b0, 2);
        run_and_check("RANDOM",   1'b0, 1'b0, 2);
        run_and_check("ZERO",     1'b1, 1'b0, 2);
        run_and_check("IDENTITY", 1'b1, 1'b0, 2);
        run_and_check("RANDOM",   1'b1, 1'b0, 2);

        run_and_check("ZERO",     1'b0, 1'b1, 4);
        run_and_check("IDENTITY", 1'b0, 1'b1, 4);
        run_and_check("RANDOM",   1'b0, 1'b1, 4);
        run_and_check("ZERO",     1'b1, 1'b1, 4);
        run_and_check("IDENTITY", 1'b1, 1'b1, 4);
        run_and_check("RANDOM",   1'b1, 1'b1, 4);

        $display("=======================================");
        $display("SUMMARY: %0d PASSED, %0d FAILED", pass_cnt, fail_cnt);
        $display("=======================================");
        $finish;
    end

endmodule
