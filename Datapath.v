`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Penn State
// Engineer: Imad Shaikh
// 
// Create Date: [Date]
// Design Name: Lab 4
// Module Name: datapath
// Project Name: Lab 4 - Execution and Memory Access
// Target Devices: XC7Z010-CLG400-1
// Description: Implementation of IF, ID, EXE, and MEM stages of a 5-stage pipelined CPU
// 
// Instructions to implement:
//  lw $2, 00($1)
//  lw $3, 04($1)
//  lw $4, 08($1)
//  lw $5, 12($1)
//  Assume register $1 has value 0
//
//////////////////////////////////////////////////////////////////////////////////

//==============================================================================
// TOP-LEVEL DATAPATH MODULE
//==============================================================================
// This module connects all the pipeline stages together.
// Input:  clk - clock signal
// Output: None (all signals are internal)
//
// You need to:
// 1. Declare all internal wires to connect the modules
// 2. Instantiate all 9 modules and connect them properly
// 3. Decode the instruction fields (op, rs, rt, rd, func, imm) from dinstOut
//==============================================================================

module Datapath(
    input clk,
    output [31:0] pc_out,
    output [31:0] dinstOut_out,
    output [31:0] wbData_out,
    output [4:0] wdestReg_out,
    output wwreg_out
);

    // Declare wires for IF stage
    // Hint: You need wires for pc, nextpc, instOut
    wire [31:0] pc, nextpc, instOut;
    
    // Declare wire for IF/ID pipeline register output
    // Hint: dinstOut holds the instruction in the ID stage
    wire [31:0] dinstOut;
    
    // Decode instruction fields from dinstOut
    // Hint: Use assign statements to extract:
    //   Example: op    = dinstOut[31:26]  (6 bits - opcode)
    wire [5:0] op, func;
    wire [4:0] rs, rt, rd;
    wire [15:0] imm;
    
    assign op   = dinstOut[31:26];
    assign rs   = dinstOut[25:21];
    assign rt   = dinstOut[20:16];
    assign rd   = dinstOut[15:11];
    assign imm  = dinstOut[15:0];
    assign func = dinstOut[5:0];
    
    //  Declare wires for control unit outputs
    // Hint: wreg, m2reg, wmem, aluc[3:0], aluimm, regrt
    wire wreg, m2reg, wmem, aluimm, regrt;
    wire [3:0] aluc;
    
    // Declare wires for ID stage
    // Hint: destReg[4:0], qa[31:0], qb[31:0], imm32[31:0]
    wire [4:0] destReg;
    wire [31:0] qa, qb, imm32;
    
    // Declare wires for ID/EXE pipeline register outputs
    // Hint: Use 'e' prefix for EXE stage signals (ewreg, em2reg, etc.)
    wire ewreg, em2reg, ewmem, ealuimm;
    wire [3:0] ealuc;
    wire [4:0] edestReg;
    wire [31:0] eqa, eqb, eimm32;

    // Declare wires for EXE stage
    wire [31:0] b;
    wire [31:0] r;

    // Declare wires for EXE/MEM pipeline register outputs
    wire mwreg, mm2reg, mwmem;
    wire [4:0] mdestReg;
    wire [31:0] mr, mqb;

    // Declare wires for MEM stage
    wire [31:0] mdo;

    // Declare wires for MEM/WB pipeline register outputs
    wire wwreg, wm2reg;
    wire [4:0] wdestReg;
    wire [31:0] wr, wdo, wbData;
    
    //==========================================================================
    // STAGE 1: INSTRUCTION FETCH (IF) - Instantiate modules
    //==========================================================================
    
    // Instantiate PC (Program Counter)
    PC pc1(
        .clk(clk),
        .nextpc(nextpc),
        .pc(pc)
    );
    // Instantiate PCAdd4 (PC + 4 Adder)
    PCAdd4 add1(
        .pc(pc),
        .nextpc(nextpc)
    );
    // Instantiate IM (Instruction Memory)
    IM im1(
        .pc(pc),
        .instOut(instOut)
    );
    // Instantiate IFID (IF/ID Pipeline Register)
    IFID ifid1(
        .clk(clk),
        .instOut(instOut),
        .dinstOut(dinstOut)
    );
    //==========================================================================
    // STAGE 2: INSTRUCTION DECODE (ID) - Instantiate modules
    //==========================================================================
    
    // Instantiate CU (Control Unit)
    CU cu1(
        .op(op),
        .func(func),
        .wreg(wreg),
        .m2reg(m2reg),
        .wmem(wmem),
        .aluc(aluc),
        .aluimm(aluimm),
        .regrt(regrt)
    );
    // Instantiate Regfile (Register File)
    Regfile reg1(
        .clk(clk),
        .rs(rs),
        .rt(rt),
        .wwreg(wwreg),
        .wdestReg(wdestReg),
        .wbData(wbData),
        .qa(qa),
        .qb(qb)
    );
    // Instantiate Mux (Regrt Multiplexer)
    Mux mux1(
        .rd(rd),
        .rt(rt),
        .regrt(regrt),
        .destReg(destReg)
    );
    // Instantiate Ext (Sign Extender)
    Ext ext1(
        .imm(imm),
        .imm32(imm32)
    );
    // Instantiate IDEXE (ID/EXE Pipeline Register)
    IDEXE idexe1(
        .clk(clk),
        .wreg(wreg),
        .m2reg(m2reg),
        .wmem(wmem),
        .aluc(aluc),
        .aluimm(aluimm),
        .destReg(destReg),
        .qa(qa),
        .qb(qb),
        .imm32(imm32),
        .ewreg(ewreg),
        .em2reg(em2reg),
        .ewmem(ewmem),
        .ealuc(ealuc),
        .ealuimm(ealuimm),
        .edestReg(edestReg),
        .eqa(eqa),
        .eqb(eqb),
        .eimm32(eimm32)
    );

    // EXE stage
    ALUMux alumux1(
        .eqb(eqb),
        .eimm32(eimm32),
        .ealuimm(ealuimm),
        .b(b)
    );

    ALU alu1(
        .eqa(eqa),
        .b(b),
        .ealuc(ealuc),
        .r(r)
    );

    // MEM stage
    EXEMEM exemem1( // EXE/MEM pipeline register
        .clk(clk),
        .ewreg(ewreg),
        .em2reg(em2reg),
        .ewmem(ewmem),
        .edestReg(edestReg),
        .r(r),
        .eqb(eqb),
        .mwreg(mwreg),
        .mm2reg(mm2reg),
        .mwmem(mwmem),
        .mdestReg(mdestReg),
        .mr(mr),
        .mqb(mqb)
    );

    DataMem dm1( // Data memory
        .mwmem(mwmem),
        .mr(mr),
        .mqb(mqb),
        .mdo(mdo)
    );

    MEMWB memwb1( // MEM/WB pipeline register
        .clk(clk),
        .mwreg(mwreg),
        .mm2reg(mm2reg),
        .mdestReg(mdestReg),
        .mr(mr),
        .mdo(mdo),
        .wwreg(wwreg),
        .wm2reg(wm2reg),
        .wdestReg(wdestReg),
        .wr(wr),
        .wdo(wdo)
    );

    WbMux wbmux1( // Writeback multiplexer
        .wr(wr),
        .wdo(wdo),
        .wm2reg(wm2reg),
        .wbData(wbData)
    );

    assign pc_out       = pc;
    assign dinstOut_out = dinstOut;
    assign wbData_out   = wbData;
    assign wdestReg_out = wdestReg;
    assign wwreg_out    = wwreg;

endmodule


//==============================================================================
// STAGE 1: INSTRUCTION FETCH (IF) MODULES
//==============================================================================

//------------------------------------------------------------------------------
// PC - Program Counter
//------------------------------------------------------------------------------
// Holds the address of the current instruction being fetched.
// Starts at address 100 as specified in the lab.
//
// Inputs:
//   clk     - clock signal (update PC on positive edge)
//   nextpc  - the next PC value (PC + 4)
//
// Outputs:
//   pc      - current program counter value (32 bits)
//
// Hints:
//   - Use an initial block to set pc = 100
//   - Use always @(posedge clk) to update pc with nextpc
//   - Use non-blocking assignment (<=) in sequential logic
//------------------------------------------------------------------------------

module PC(
    input clk,
    input [31:0] nextpc,
    output reg [31:0] pc
);
    // Implement the program counter
    // Initialize pc to 100, update to nextpc on each clock edge
    initial
        pc = 32'd100;

    always @(posedge clk)
        pc <= nextpc;
    
endmodule


//------------------------------------------------------------------------------
// PCAdd4 - PC + 4 Adder
//------------------------------------------------------------------------------
// Calculates the address of the next sequential instruction.
//
// Inputs:
//   pc      - current program counter value (32 bits)
//
// Outputs:
//   nextpc  - next program counter value (pc + 4) (32 bits)
//
// Hints:
//   - This is combinational logic, use always @(*)
//------------------------------------------------------------------------------

module PCAdd4(
    input [31:0] pc,
    output reg [31:0] nextpc
);
    // Implement the PC + 4 adder
        always @(*)
        nextpc = pc + 4;
    
endmodule


//------------------------------------------------------------------------------
// IM - Instruction Memory
//------------------------------------------------------------------------------
// Stores the program instructions. Read-only memory.
// Address 100 (index 25) and 104 (index 26) contain the lw instructions.
//
// Inputs:
//   pc      - program counter (address to read from) (32 bits)
//
// Outputs:
//   instOut - instruction at the given address (32 bits)
//
// Hints:
//   - Declare a reg array: reg [31:0] instructions [0:127]
//   - Use initial block 
//------------------------------------------------------------------------------

module IM(
    input [31:0] pc,
    output reg [31:0] instOut
);
    // Declare instruction memory array
    // Initialize instructions at index 25 and 26
    // Read instruction based on pc (use pc >> 2 or pc / 4 as index)
    reg [31:0] instructions [0:127];

    initial begin
        instructions[25] = 32'h8c220000;
        instructions[26] = 32'h8c230004;
        instructions[27] = 32'h8c240008;
        instructions[28] = 32'h8c25000c;
        instructions[29] = 32'h004A3020;
    end

    always @(*) begin
        instOut = instructions[pc >> 2];
    end
    
endmodule

module ALUMux(
    input [31:0] eqb,
    input [31:0] eimm32,
    input ealuimm,
    output reg [31:0] b
);
    // Select ALU input B
    always @(*) begin
        if (ealuimm == 1'b0)
            b = eqb;
        else
            b = eimm32;
    end
endmodule

module ALU(
    input [31:0] eqa,
    input [31:0] b,
    input [3:0] ealuc,
    output reg [31:0] r
);
    // ALU operation
    always @(*) begin
        case (ealuc)
            4'b0010: r = eqa + b;
            default: r = 32'b0;
        endcase
    end
endmodule

module EXEMEM(
    input clk,
    input ewreg,
    input em2reg,
    input ewmem,
    input [4:0] edestReg,
    input [31:0] r,
    input [31:0] eqb,
    output reg mwreg,
    output reg mm2reg,
    output reg mwmem,
    output reg [4:0] mdestReg,
    output reg [31:0] mr,
    output reg [31:0] mqb
);
    always @(posedge clk) begin
        mwreg    <= ewreg;
        mm2reg   <= em2reg;
        mwmem    <= ewmem;
        mdestReg <= edestReg;
        mr       <= r;
        mqb      <= eqb;
    end
endmodule

// Data memory
module DataMem(
    input mwmem,
    input [31:0] mr,
    input [31:0] mqb,
    output reg [31:0] mdo
);
    reg [31:0] memory [0:127];

    initial begin
        memory[0] = 32'hA00000AA;
        memory[1] = 32'h10000011;
        memory[2] = 32'h20000022;
        memory[3] = 32'h30000033;
        memory[4] = 32'h40000044;
        memory[5] = 32'h50000055;
        memory[6] = 32'h60000066;
        memory[7] = 32'h70000077;
        memory[8] = 32'h80000088;
        memory[9] = 32'h90000099;
    end

    // Read data memory
    always @(*) begin
        mdo = memory[mr >> 2];
    end
endmodule

// MEM/WB pipeline register
module MEMWB(
    input clk,
    input mwreg,
    input mm2reg,
    input [4:0] mdestReg,
    input [31:0] mr,
    input [31:0] mdo,
    output reg wwreg,
    output reg wm2reg,
    output reg [4:0] wdestReg,
    output reg [31:0] wr,
    output reg [31:0] wdo
);
    // MEM/WB pipeline register
    always @(posedge clk) begin
        wwreg    <= mwreg;
        wm2reg   <= mm2reg;
        wdestReg <= mdestReg;
        wr       <= mr;
        wdo      <= mdo;
    end
endmodule

// Writeback multiplexer
module WbMux(
    input [31:0] wr,
    input [31:0] wdo,
    input wm2reg,
    output reg [31:0] wbData
);
    always @(*) begin
        if (wm2reg == 1'b0)
            wbData = wr;
        else
            wbData = wdo;
    end
endmodule


//------------------------------------------------------------------------------
// IFID - IF/ID Pipeline Register
//------------------------------------------------------------------------------
// Stores the instruction fetched in IF stage for use in ID stage.
// Updates on the positive edge of the clock.
//
// Inputs:
//   clk     - clock signal
//   instOut - instruction from instruction memory (32 bits)
//
// Outputs:
//   dinstOut - instruction passed to ID stage (32 bits)
//
// Hints:
//   - Use always @(posedge clk)
//   - Use non-blocking assignment (<=)
//------------------------------------------------------------------------------

module IFID(
    input clk,
    input [31:0] instOut,
    output reg [31:0] dinstOut
);
    // Implement the IF/ID pipeline register
        always @(posedge clk)
        dinstOut <= instOut;
    
endmodule


//==============================================================================
// STAGE 2: INSTRUCTION DECODE (ID) MODULES
//==============================================================================

//------------------------------------------------------------------------------
// CU - Control Unit
//------------------------------------------------------------------------------
// Generates control signals based on the opcode and function code.
//
// Inputs:
//   op      - opcode field from instruction (6 bits)
//   func    - function field from instruction (6 bits)
//
// Outputs:
//   wreg    - write enable for register file (1 bit)
//   m2reg   - memory to register (1 = load data from memory) (1 bit)
//   wmem    - write enable for data memory (1 bit)
//   aluc    - ALU control signals (4 bits)
//   aluimm  - ALU source B select (1 = use immediate) (1 bit)
//   regrt   - register destination select (0 = rd, 1 = rt) (1 bit)
//
// Hints:
//   - Use a case statement on the opcode
//   - Add a default case to handle undefined opcodes
//------------------------------------------------------------------------------

module CU(
    input [5:0] op,
    input [5:0] func,
    output reg wreg,
    output reg m2reg,
    output reg wmem,
    output reg [3:0] aluc,
    output reg aluimm,
    output reg regrt
);
    // Implement the control unit using a case statement
    always @(*) begin
        case (op)
            6'b000000: begin   // R-type
                case (func)
                    6'b100000: begin   // add
                        wreg   = 1'b1;
                        m2reg  = 1'b0;
                        wmem   = 1'b0;
                        aluc   = 4'b0010;
                        aluimm = 1'b0;
                        regrt  = 1'b0;
                    end

                    default: begin
                        wreg   = 1'b0;
                        m2reg  = 1'b0;
                        wmem   = 1'b0;
                        aluc   = 4'b0000;
                        aluimm = 1'b0;
                        regrt  = 1'b0;
                    end
                endcase
            end

            6'b100011: begin   // lw
                wreg   = 1'b1;
                m2reg  = 1'b1;
                wmem   = 1'b0;
                aluc   = 4'b0010;
                aluimm = 1'b1;
                regrt  = 1'b1;
            end

            default: begin
                wreg   = 1'b0;
                m2reg  = 1'b0;
                wmem   = 1'b0;
                aluc   = 4'b0000;
                aluimm = 1'b0;
                regrt  = 1'b0;
            end
        endcase
    end
    
endmodule


//------------------------------------------------------------------------------
// Regfile - Register File
//------------------------------------------------------------------------------
// Contains 32 general-purpose registers. Provides two read ports.
// All registers should be initialized to 0.
//
// Inputs:
//   rs      - source register 1 address (5 bits)
//   rt      - source register 2 address (5 bits)
//
// Outputs:
//   qa      - data from register rs (32 bits)
//   qb      - data from register rt (32 bits)
//
// Hints:
//   - Declare a reg array: reg [31:0] registers [0:31]
//   - Use a for loop in initial block to set all registers to 0
//   - Use always @(*) for combinational read logic
//------------------------------------------------------------------------------

module Regfile(
    input clk,
    input [4:0] rs,
    input [4:0] rt,
    input wwreg,
    input [4:0] wdestReg,
    input [31:0] wbData,
    output reg [31:0] qa,
    output reg [31:0] qb
);
    // Declare register array   
    // Initialize all 32 registers to 0
    // Read registers based on rs and rt
    reg [31:0] registers [0:31];
    integer i;

    initial begin
        for (i = 0; i < 32; i = i + 1)
            registers[i] = 32'b0;
    end

    always @(*) begin
        qa = registers[rs];
        qb = registers[rt];
    end

    always @(negedge clk) begin
        if (wwreg)
            registers[wdestReg] <= wbData;
    end
    
endmodule


//------------------------------------------------------------------------------
// Mux - Regrt Multiplexer
//------------------------------------------------------------------------------
// Selects the destination register number.
// For R-type instructions, destination is rd.
// For I-type instructions (like lw), destination is rt.
//
// Inputs:
//   rd      - destination register for R-type (5 bits)
//   rt      - destination register for I-type (5 bits)
//   regrt   - select signal (0 = rd, 1 = rt)
//
// Outputs:
//   destReg - selected destination register (5 bits)
//
// Hints:
//   - Use if-else
//   - When regrt = 0, select rd
//   - When regrt = 1, select rt
//------------------------------------------------------------------------------

module Mux(
    input [4:0] rd,
    input [4:0] rt,
    input regrt,
    output reg [4:0] destReg
);
    // Implement the multiplexer
        always @(*) begin
            if (regrt == 1'b0)
                destReg = rd;
            else
                destReg = rt;
        end
endmodule


//------------------------------------------------------------------------------
// Ext - Immediate Extender
//------------------------------------------------------------------------------
// Extends the 16-bit immediate value to 32 bits using sign extension.
//
// Inputs:
//   imm     - 16-bit immediate value from instruction
//
// Outputs:
//   imm32   - 32-bit sign-extended immediate
//
// Hints:
//   - Use concatenation with replication
//   - imm[15] is the sign bit
//   - Replicate the sign bit 16 times and concatenate with original imm
//------------------------------------------------------------------------------

module Ext(
    input [15:0] imm,
    output reg [31:0] imm32
);
    // Implement sign extension
        always @(*)
        imm32 = {{16{imm[15]}}, imm};
    
endmodule


//------------------------------------------------------------------------------
// IDEXE - ID/EXE Pipeline Register
//------------------------------------------------------------------------------
// Stores all control signals and data from ID stage for use in EXE stage.
// Updates on the positive edge of the clock.
//
// Inputs:
//   clk     - clock signal
//   wreg    - write register enable (1 bit)
//   m2reg   - memory to register (1 bit)
//   wmem    - write memory enable (1 bit)
//   aluc    - ALU control (4 bits)
//   aluimm  - ALU immediate select (1 bit)
//   destReg - destination register (5 bits)
//   qa      - register data A (32 bits)
//   qb      - register data B (32 bits)
//   imm32   - sign-extended immediate (32 bits)
//
// Outputs (active in EXE stage, prefix 'e'):
//   ewreg   - write register enable
//   em2reg  - memory to register
//   ewmem   - write memory enable
//   ealuc   - ALU control
//   ealuimm - ALU immediate select
//   edestReg - destination register
//   eqa     - register data A
//   eqb     - register data B
//   eimm32  - sign-extended immediate
//
// Hints:
//   - Use always @(posedge clk)
//   - Use non-blocking assignments (<=)
//   - Transfer each input to its corresponding output
//------------------------------------------------------------------------------

module IDEXE(
    input clk,
    input wreg,
    input m2reg,
    input wmem,
    input [3:0] aluc,
    input aluimm,
    input [4:0] destReg,
    input [31:0] qa,
    input [31:0] qb,
    input [31:0] imm32,
    output reg ewreg,
    output reg em2reg,
    output reg ewmem,
    output reg [3:0] ealuc,
    output reg ealuimm,
    output reg [4:0] edestReg,
    output reg [31:0] eqa,
    output reg [31:0] eqb,
    output reg [31:0] eimm32
);

    always @(posedge clk) begin
        ewreg    <= wreg;
        em2reg   <= m2reg;
        ewmem    <= wmem;
        ealuc    <= aluc;
        ealuimm  <= aluimm;
        edestReg <= destReg;
        eqa      <= qa;
        eqb      <= qb;
        eimm32   <= imm32;
    end
    
endmodule
