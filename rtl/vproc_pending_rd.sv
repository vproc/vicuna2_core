// Copyright TU Wien
// Licensed under the Solderpad Hardware License v2.1, see LICENSE.txt for details
// SPDX-License-Identifier: Apache-2.0 WITH SHL-2.1


module vproc_pending_rd #(
        parameter bit                   DONT_CARE_ZERO = 1'b0
    )(
        input  logic                    clk_i,
        input  logic                    sync_rst_ni,

        input  vproc_pkg::op_regs[2:0]  operands_i,
        input logic                     valid_disp_i,

        input logic  [31:0]             regfile_rd_i,     //Bit vector of successful reads at the regfile

        output logic [31:0]             pending_rd_o
    );

    import vproc_pkg::*;

    logic [2:0][31:0] pend_rd; 
    generate
        for (genvar i = 0; i < 3; i++) begin
            for (genvar j = 0; j < 32; j++) begin
                always_comb begin
                    pend_rd[i][j] = 1'b0;
                    if (operands_i[i].vreg & valid_disp_i) begin //if operand is active + dispatch is valid
                        if ((j >= operands_i[i].r.vaddr) & (j < operands_i[i].r.vaddr + (operands_i[i].regs))) begin //set as pending rd if register will be read by this operand
                            pend_rd[i][j] = 1'b1;
                        end
                    end
                end
            end
        end
    endgenerate

    //Save current pending reads in a register
    logic [31:0] pend_rd_d, pend_rd_q;


    always_ff @(posedge clk_i) begin
        if (~sync_rst_ni) begin
            pend_rd_q <= '0;
        end else begin
            pend_rd_q <= pend_rd_d;
        end
    end

    //Set output 
    generate
        for (genvar i = 0; i < 32; i++) begin
            //Set pend_rd_d if a dispatched instruction needs to read a register, or if a pending read is already set which has not ocurred
            assign pend_rd_d[i] = (pend_rd[0][i] | pend_rd[1][i] | pend_rd[2][i]) | (pend_rd_q[i] & !regfile_rd_i[i]);
        end
    endgenerate

    assign pending_rd_o = pend_rd_q;

endmodule
