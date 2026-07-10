`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.05.2022 14:13:44
// Design Name: 
// Module Name: RV32IMF_XPosit_3
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1ns / 1ps




module RV32IMF_XPosit_3(clk,rst,start,done,MEM_WB_A,MEM_WB_B,MEM_WB_IR,INST);
    parameter word_size = 32;
    //input [word_size-1:0]Result;
    input clk,rst,start;output done;output  [word_size-1:0]MEM_WB_A,MEM_WB_B,MEM_WB_IR,INST;
    wire [word_size-1:0]INST,rdData1,rdData2,ID_EX_NPC,ID_EX_A,ID_EX_B,ID_EX_Imm,
        MemtoRegData,MEM_WB_LMD,MEM_WB_ALUout,alu_out,ALU_data_1,ALU_data_2,LMD, EX_MEM_B, EX_MEM_ALUout,
        IF_ID_IR,IF_MUX_DATA0,IF_MUX_DATA1,PC_in,float_Result,Result;
    wire RegWrite,ALU_srcA,ALU_srcB,MemtoReg,alu_zero_flag,MemWrite,MemRead,PC_src,alu_zero_flag_branch;
    wire [4:0]sr1,sr2,dr;
    wire [3:0]sel;wire [6:0]type;wire [2:0]curr_state;
    
    Instruction_Memory_Unit IF_MEM (INST, PC_in, clk);
    regbank ID_REGbank(rdData1,rdData2,MemtoRegData,sr1,sr2,dr,RegWrite,rst,clk);
    
   
    Data_Memory_Unit MEM_DATA(LMD, EX_MEM_B, EX_MEM_ALUout, clk, MemWrite,MemRead);
    Multiplexer_2ch  EX_MUX_A(ALU_data_1,ID_EX_NPC,ID_EX_A,ALU_srcA);
           Multiplexer_2ch  EX_MUX_B(ALU_data_2,ID_EX_B,ID_EX_Imm,ALU_srcB);
    
    controlpath control_RISCV(clk,rst,start,IF_ID_IR,alu_zero_flag_branch,type,ALU_srcA,
         ALU_srcB,sel,PC_src,MemtoReg,RegWrite,MemRead,MemWrite,done,curr_state);
         
    datapath datapath_RISCV(clk,rst,type,PC_in,IF_MUX_DATA0,
        IF_MUX_DATA1,IF_ID_IR,alu_zero_flag,EX_MEM_B,EX_MEM_ALUout,alu_out,MEM_WB_ALUout,
        ID_EX_B,ID_EX_Imm,ID_EX_NPC,ID_EX_A,rdData1,rdData2,sr1,sr2,dr,LMD,MEM_WB_LMD,INST,
        curr_state,MEM_WB_A,MEM_WB_B,MEM_WB_IR);
        
     Alu_RISCV ALU_MODULE(alu_zero_flag,alu_out,ALU_data_1,ALU_data_2,sel,rst);   
     Alu_RISCV_BRANCH ALU_MODULE_BRANCH(alu_zero_flag_branch,ID_EX_A,ID_EX_B,rst);   
            
    Multiplexer_2ch  IF_MUX(PC_in,IF_MUX_DATA0,IF_MUX_DATA1,PC_src);
    
     Multiplexer_2ch  WB_MUX(MemtoRegData,MEM_WB_LMD,MEM_WB_ALUout,MemtoReg); 
    // Multiplexer_2ch Posit_inst(wrData, Result, MemtoRegData,  XD); 
    
    posit_32_2_block    POSIT_BLOCK(clk,rst,start,INST,Result);
    Float_block          FLOAT_BLOCK(clk,rst,INST,start,float_Result);
endmodule




module Float_block(clk,rst,ID_EX_IR,start,float_Result);
   input clk,rst,start;input [31:0]ID_EX_IR; //output reg [31:0] float_Result;
   wire [31:0]A1,B1;//output done;
 output[31:0]float_Result;
   wire A_sign,B_sign,ZA,ZB,InfA,InfB,add_Result_sign,float_RegWrite,div_Result_sign,mul_Result_sign,float_Result_sign;
   wire [7:0]A_exp,B_exp,add_Result_exp,div_Result_exp,mul_Result_exp,float_Result_exp;
   wire [23:0]A_frac,B_frac;
   wire [4:0] sr1,sr2,dr;
   wire [22:0]add_Result_frac,div_Result_frac,mul_Result_frac,float_Result_frac;
   parameter float_custom_op_size = 2;
  wire [float_custom_op_size-1: 0]float_custom_sel;
 Float_controlpath controlpath_float(clk,rst,start,ID_EX_IR,
   float_RegWrite,float_custom_sel);  
   
 floatregbank  float_regbank(A1,B1,float_Result,sr1,sr2,dr,float_RegWrite,rst,clk);
 
 Float_extract_block decoder_float(clk,rst,A1,B1,
           A_sign,A_exp,A_frac,B_sign,B_exp,B_frac,ZA,ZB,InfA,InfB);  
           
   div_block_float div_float(clk,rst,A_sign,A_exp,A_frac,B_sign,B_exp,B_frac,
             div_Result_sign,div_Result_exp,div_Result_frac);        
   add_block_Float add_block_float(clk,rst,A_sign,A_exp,A_frac,B_sign,B_exp,B_frac,
           add_Result_sign,add_Result_exp,add_Result_frac,InfA,InfB); 
    mul_block_float mul_float(clk,rst,A_sign,A_exp,A_frac,B_sign,B_exp,B_frac,
    mul_Result_sign,mul_Result_exp,mul_Result_frac);              
  Float_encoder_block add_encoder(clk,rst,float_Result_sign,float_Result_exp,float_Result_frac,
                   ); 
  float_datapath datapath_float(clk,rst,ID_EX_IR,
                       A1,B1,sr1,sr2,dr,float_custom_sel,float_Result); 
    float_Multiplexer_3ch mux_sign(float_Result_sign,add_Result_sign , mul_Result_sign, div_Result_sign, float_custom_sel);  
 float_Multiplexer_3ch_exp mux_exp (float_Result_exp, add_Result_exp, mul_Result_exp, div_Result_exp, float_custom_sel);   
 float_Multiplexer_3ch_frac  mux_frac(float_Result_frac, add_Result_frac, mul_Result_frac, div_Result_frac, float_custom_sel);                           
endmodule
module float_Multiplexer_3ch_frac (mux_out, data_a, data_b, data_c, selectpin);
  parameter 	word_size = 32; 
  output 		[22:0]	 mux_out;
  input 	[22:0]data_a, data_b, data_c;
  input 		[1: 0] selectpin;

  assign  mux_out = (selectpin == 0) ? data_a: (selectpin == 2) ? data_b : (selectpin == 3) ? data_c:23'bx;
endmodule
module float_Multiplexer_3ch (mux_out, data_a, data_b, data_c, selectpin);
  parameter 	word_size = 32;
  output 			 mux_out;
  input 	 	data_a, data_b, data_c;
  input 		[1: 0] selectpin;

  assign  mux_out = (selectpin == 0) ? data_a: (selectpin == 2) ? data_b : (selectpin == 3) ? data_c:1'bx;
endmodule

module float_Multiplexer_3ch_exp (mux_out, data_a, data_b, data_c, selectpin);
  parameter 	word_size = 32; 
  output 		[7:0]	 mux_out;
  input 	 [7:0]data_a, data_b, data_c;
  input 		[1: 0] selectpin;

  assign  mux_out = (selectpin == 0) ? data_a: (selectpin == 2) ? data_b : (selectpin == 3) ? data_c:8'bx;
endmodule
module floatregbank(rdData1,rdData2,wrData,sr1,sr2,dr,float_RegWrite,rst,clk);
input clk,float_RegWrite,rst;
input [4:0] sr1,sr2,dr;
input[31:0] wrData;
output  reg [31:0] rdData1,rdData2;
integer k;
reg[31:0] regfile[0:31];


always @(posedge clk)
begin
    rdData1=(sr1==0)?32'b0:regfile[sr1];rdData2=(sr2==0)?32'b0:regfile[sr2];
    if (rst)
        begin
            for(k=0;k<32;k=k+1)
             regfile[k]<=0;
        end

    else
        begin
           // if(RegWrite&dr!=0)
           if((float_RegWrite==1)&&(dr!==5'b0))
            regfile[dr]<=wrData;
            
        end
  end      
endmodule

module float_datapath(clk,rst,ID_EX_IR,
    rdData1,rdData2,sr1,sr2,dr,float_custom_sel,float_Result);
parameter custom_op_size = 2;
     input  [custom_op_size-1: 0]float_custom_sel;parameter word_size=32;




input clk,rst;input [word_size-1:0]rdData1,rdData2;
input [word_size-1:0]ID_EX_IR;
//output 
reg [word_size-1:0]fcsr;
output reg [4:0]sr1,sr2,dr;
reg  DZ_fcsr,NV,OF,UF,NX;

input [31:0]float_Result;

 always @(posedge clk)
 begin:systeM
 fcsr[31:8]=24'b0;
 //pcsr[3]=DZ;
 if(float_custom_sel==2'b11 & rdData2==32'b0)fcsr[3]=1;else fcsr[3]=0;
DZ_fcsr<= fcsr[3];
 
 fcsr[7:5]=3'b000;//Assuming rounding mode is round to even type
 if (ID_EX_IR[6:0]!==7'b1010011)fcsr[4]=1;else fcsr[4]=0;
NV<= fcsr[4];
if( float_Result==32'h7f800000||float_Result==32'hff800000) fcsr[2]=1; else fcsr[2]=0;
OF<=fcsr[2];
if (float_Result==32'h00000000||float_Result==32'h80000000)fcsr[1]=1;else fcsr[1]=0;
UF<=fcsr[1];
fcsr[0]=0;
NX<=fcsr[0];
 sr1<=ID_EX_IR[19:15];
 sr2<=ID_EX_IR[24:20];
 
dr<=ID_EX_IR[11:7]; 



 end

 endmodule

module Float_controlpath(clk,rst,start,ID_EX_IR,
float_RegWrite,float_custom_sel);
 input clk,rst,start;
 //output reg done=1'b0;
 //output [6:0]custom_type;
 
 output reg float_RegWrite=0;
 parameter float_custom_op_size = 2;
 output reg [float_custom_op_size-1: 0]float_custom_sel;
 parameter word_size=32;
 input [word_size-1:0]ID_EX_IR;

 //output posit_curr_state;
  localparam sf0=2'b00, sf1=2'b01, sf2=2'b10, sf3=2'b11;
  reg [1:0] float_nxt_state, float_curr_state;
 
  reg [6:0]float_custom_opcode,float_custom_type;
  reg [6:0]float_custom_funct7;
  parameter float_custom_0_type=7'b1010011; 
    
    // custom_SEL
   
    parameter float_custom_ADD     = 2'b00;
    //parameter custom_SUB     = 2'b01;
    parameter float_custom_MUL     = 2'b10;
   parameter float_custom_DIV     = 2'b11;
    

  //control path state transition
always @(posedge clk)
  begin
  
  float_custom_opcode=ID_EX_IR[6:0];float_custom_funct7=ID_EX_IR[31:25];
  //funct3=IF_ID_IR[14:12];
  if(rst)begin
     float_curr_state <= sf0;
    end
  else
    float_curr_state <= float_nxt_state;

  end
  //control path NSD and OD
 
 
  always @(posedge clk)
  begin 
  
  case(float_curr_state)
  sf0:#5 if(start) float_nxt_state = sf1; else float_nxt_state = sf0;
  sf1:begin//fetch
  #5
 float_nxt_state = sf2;
    float_custom_type<=float_custom_opcode;
  end
  sf2:begin//decode
   float_nxt_state = sf3;
   if(float_custom_type==float_custom_0_type)
    begin 
        float_custom_sel=(float_custom_funct7==7'b0000000)?float_custom_ADD:(float_custom_funct7==7'b0001000)?float_custom_MUL
        :(float_custom_funct7==7'b0001100)?float_custom_DIV:2'bxx;
    end
   
   end
  sf3: begin//WRITEBACK
  #5
  
  float_RegWrite=1;
 
   float_nxt_state = sf0; 
 //  done=1'b1;
  end
  default: float_nxt_state = sf0;
  endcase
  end
  
  endmodule
module Float_extract_block(clk,rst,A1,B1,
        A_sign,A_exp,A_frac,B_sign,B_exp,B_frac,ZA,ZB,InfA,InfB);
parameter word_size=32;

//input start,done;
input [word_size-1:0]A1,B1;input clk,rst;
output reg ZA=0,ZB=0,InfA=0,InfB=0;
reg Z1,Z2,Inf1,Inf2;
output reg A_sign,B_sign; 
reg [word_size-1:0]A,B;


 
 output reg [7:0]A_exp,B_exp;
 output reg [23:0]A_frac,B_frac;
integer k,cA,cB,j;
//Check for Exceptions

always @(posedge clk)
begin
if (rst)begin
A=0;B=0;end
A=A1;B=B1;
if (A==32'h00000000||A==32'h80000000)begin ZA=1;end
if (B==32'h00000000||B==32'h80000000)begin ZB=1;end
if (A==32'h7f800000||A==32'hff800000)begin InfA=1;end
if (B==32'h7f800000||B==32'hff800000)begin InfB=1;end
// Sign Extraction
A_sign=A[word_size-1];  B_sign=B[word_size-1]; 
A[word_size-2:0]=(A_sign)?-A[word_size-2:0]:A[word_size-2:0];
B[word_size-2:0]=(B_sign)?-B[word_size-2:0]:B[word_size-2:0];

  //Exponent Extraction
   A_exp[7:0]=A[30:23];
  B_exp[7:0]=B[30:23];
  //Fraction Extraction
  A_frac={1'b1,A[22:0]};
  B_frac={1'b1,B[22:0]};
end
endmodule

module add_block_Float(clk,rst,A_sign,A_exp,A_frac,B_sign,B_exp,B_frac,
add_Result_sign,add_Result_exp,add_Result_frac,InfA,InfB);
 parameter N=32;
 input  A_sign,B_sign;
 input  clk,rst;
 input InfA,InfB;
 input  [7:0]A_exp,B_exp;
 input  [23:0]A_frac,B_frac;
 output reg add_Result_sign;
 output reg [22:0]add_Result_frac; 

 output reg [7:0]add_Result_exp;

 
 reg [4:0]left_shift;//to represent(no of bits in result_frac-1)
  reg carry_frac; reg [7:0]Ediff;//Ediff has ES+RS(es+2) bits
 reg temp_sign,A1_sign,B1_sign;
  
  reg [7:0]temp_exp,A1_exp,B1_exp;reg swap;
  reg [23:0]temp_frac,A1_frac,B1_frac;
 integer break=0,i;
reg [24:0]Result_frac1;//reg [es:0]Result_exp1;
 always @(posedge clk)
 begin
 carry_frac=0;temp_frac=0;temp_exp=0;temp_sign=0;left_shift=0;
 A1_sign=A_sign;A1_exp=A_exp;A1_frac=A_frac;
 B1_sign=B_sign;B1_exp=B_exp;B1_frac=B_frac;
 if (A1_exp<B1_exp)swap=1;
 if(swap)//swap A and B if A<B so that the A=large and B=small
  begin
  temp_sign=A1_sign;temp_exp=A1_exp;temp_frac=A1_frac;
  A1_sign=B1_sign;A1_exp=B1_exp;A1_frac=B1_frac;
  B1_sign=temp_sign;B1_exp=temp_exp;B1_frac=temp_frac;
  end
  Ediff=(A1_exp-B1_exp);
  B1_frac=B1_frac>>Ediff;
  //Result_frac1=(A1_sign^B1_sign)?(A1_frac-B1_frac):(A1_frac+B1_frac);carry_frac=Result_frac1[N-es-2];
   
  Result_frac1=A1_frac+B1_frac;carry_frac=Result_frac1[24];
  
  
  
    
    //Result normalisation
  if(Result_frac1[23]==0)
  
    begin
      //while(~Result_frac1[N-es-3]) 
                                       for(i=0;i<23;i=i+1)//Result_frac1-2=11
                                         begin
                                            if(Result_frac1[23]==0 &break==0)
                                              begin
                                                Result_frac1=Result_frac1<<1;left_shift=left_shift+1;
                                              end
                                              else break=1;  
                                         end
        //begin
        // Result_frac1=Result_frac1<<1;left_shift=left_shift+1;
       // end
        if(left_shift>23)Result_frac1=0;  
      end
    //adjust result_exp and result_reg_N
    add_Result_frac=Result_frac1[22:0]; 
    
   add_Result_exp=(carry_frac==1)?A_exp+1:A_exp;
  
    //SIGN of result
    add_Result_sign=A1_sign;
 end
endmodule
module mul_block_float(clk,rst,A_sign,A_exp,A_frac,B_sign,B_exp,B_frac,mul_Result_sign,mul_Result_exp,mul_Result_frac);
  parameter N=32;
  input  A_sign,B_sign;input  clk,rst;
 
  input wire [7:0]A_exp,B_exp;
  input wire [23:0]A_frac,B_frac;
  output reg mul_Result_sign;
  output reg [22:0]mul_Result_frac;
  reg [24:0]Result_frac1;//2*(24)-1
  output reg [7:0]mul_Result_exp;
  reg [8:0]Result_exp1;

  //reg [1:0]left_shift=0;//to represent(no of bits in result_frac-1)
  //Exponent Comparison
  reg carry_frac=0;//Ediff has ES+RS(es+2) bits
  reg A1_sign,B1_sign;
   
  reg [7:0]A1_exp,B1_exp;
  reg [23:0]A1_frac,B1_frac; 
  reg [46:0]Result_frac_temp;//2(N-es-2)-1:0
  always @(posedge clk)
  begin
  A1_sign=A_sign;A1_exp=A_exp;A1_frac=A_frac;
  B1_sign=B_sign;B1_exp=B_exp;B1_frac=B_frac;
  //multiplication
   Result_frac_temp=A1_frac*B1_frac;
   Result_frac1=Result_frac_temp[46:22];//here 55:27//7:3
     carry_frac=Result_frac1[24];
     //Result normalisation
     Result_frac1=carry_frac?Result_frac1>>1:Result_frac1;
    mul_Result_frac=Result_frac1[22:0]; 
     //exponent calculation
     Result_exp1=A1_exp+B1_exp;
     Result_exp1=carry_frac?Result_exp1+1:Result_exp1;
  
     mul_Result_exp=Result_exp1[7:0];
   
     
    

     //sign of result
     mul_Result_sign=A_sign^B_sign;
     
  end
 endmodule
module div_block_float(clk,rst,A_sign,A_exp,A_frac,B_sign,B_exp,B_frac,
  div_Result_sign,div_Result_exp,div_Result_frac);
    parameter N=32;
    input  A_sign,B_sign;
    input clk,rst;
 
    input  [7:0]A_exp,B_exp;
    input  [23:0]A_frac,B_frac;
    output reg div_Result_sign;
    reg [24:0]Result_frac1;output 
    reg [22:0]div_Result_frac;
    output reg [7:0]div_Result_exp;
     reg [8:0]Result_exp1;
   
     reg [4:0]left_shift=0;//to represent(no of bits in result_frac-1)
    //Exponent Comparison
    reg carry_exp=0;//Ediff has ES+RS(es+2) bits
    reg A1_sign,B1_sign,A1_reg_S,B1_reg_S;
     reg [5:0]A1_reg_N,B1_reg_N;
    reg [7:0]A1_exp,B1_exp;
    reg [23:0]A1_frac,B1_frac;//2(N-es-2)-1:0
  reg break=0;integer i;
    always @(posedge clk)
    begin
    A1_sign=A_sign;A1_exp=A_exp;A1_frac=A_frac;
    B1_sign=B_sign;B1_exp=B_exp;B1_frac=B_frac;
    //multiplication
     Result_frac1=A1_frac/B1_frac;
     
     if (Result_frac1[23]==0)
                              for(i=0;i<23;i=i+1)
                                              begin
                                                 if(Result_frac1[23]==0 &break==0)
                                                   begin
                                                     Result_frac1=Result_frac1<<1;left_shift=left_shift+1;
                                                   end
                                                   else break=1;  
                                              end
     //Result_frac1=Result_frac_temp[7:N-es-3];//7:3
       //carry_frac=Result_frac1[N-es-2];
       //Result normalisation
      // Result_frac1=carry_frac?Result_frac1>>1:Result_frac1;
      if(left_shift>23)Result_frac1=0; 
      div_Result_frac=Result_frac1[22:0]; 
       //exponent calculation
       Result_exp1=A1_exp-B1_exp;
       //Result_exp1=carry_frac?Result_exp1+1:Result_exp1;

       div_Result_exp=Result_exp1[7:0];
       //Regime calculation
       
       
       //sign of result
        div_Result_sign=A_sign^B_sign;
       
    end
   endmodule
  
  
module Float_encoder_block(clk,rst,Result_sign,Result_exp,Result_frac,
        float_Result);    
parameter N=32;
    input Result_sign;
 input clk,rst;
 input [7:0]Result_exp;
 input [22:0]Result_frac;
 output reg [N-1:0]float_Result;
 

 
 always @(posedge clk)
  begin
 
     float_Result={Result_sign,Result_exp,Result_frac};
    end   

endmodule









module posit_32_2_block(clk,rst,start,ID_EX_IR,Result);
input clk,rst;
     parameter word_size=32;
    parameter es=2;
    input [word_size-1:0]ID_EX_IR; input start;
  //  output done;
    //
   output reg [31:0]Result; 
   wire [word_size-1:0]Result;
    parameter custom_op_size = 2;
    wire [custom_op_size-1: 0] custom_sel;
    wire [5:0]A_reg_N,B_reg_N,Result_reg_N,add_Result_reg_N,mul_Result_reg_N,div_Result_reg_N;
   // wire [word_size-1:0]rdData1,rdData2;
   wire [word_size-1:0]rdData2;
    wire [4:0]sr1,sr2,dr;
    wire [es-1:0]A_exp,B_exp,Result_exp,add_Result_exp,div_Result_exp,mul_Result_exp;
    wire [word_size-es-3:0]A_frac,B_frac;
    wire [word_size-es-4:0]Result_frac,add_Result_frac,mul_Result_frac,div_Result_frac;
    wire posit_RegWrite,A_sign,Result_reg_S,A_reg_S,B_sign,B_reg_S,Z,Inf,
    add_Result_sign,add_Result_reg_S,mul_Result_sign,mul_Result_reg_S,div_Result_sign,Result_sign,div_Result_reg_S;
    Positregbank PositRegFile(rdData1,rdData2,Result,sr1,sr2,dr,posit_RegWrite,rst,clk);
    
    Posit_extract_block decoder(clk,rst,rdData1,rdData2,
            A_sign,A_reg_S,A_reg_N,A_exp,A_frac,B_sign,B_reg_S,B_reg_N,B_exp,B_frac,Z,Inf);
            
    add_block_Posit posit_add_block(clk,rst,A_sign,A_reg_S,A_reg_N,A_exp,A_frac,B_sign,B_reg_S,B_reg_N,B_exp,B_frac,
                    add_Result_sign,add_Result_reg_S,add_Result_reg_N,add_Result_exp,add_Result_frac);
     mul_block_Posit posit_mul_block(clk,rst,A_sign,A_reg_S,A_reg_N,A_exp,A_frac,B_sign,B_reg_S,B_reg_N,B_exp,B_frac,
                    mul_Result_sign,mul_Result_reg_S,mul_Result_reg_N,mul_Result_exp,mul_Result_frac);   
    div_block_Posit posit_div(clk,rst,A_sign,A_reg_S,A_reg_N,A_exp,A_frac,B_sign,B_reg_S,B_reg_N,B_exp,B_frac,
                     div_Result_sign,div_Result_reg_S,div_Result_reg_N,div_Result_exp,div_Result_frac);                            
     Posit_encoder_block encoder(clk,rst,Z,Inf,Result_sign,Result_reg_S,Result_reg_N,Result_exp,Result_frac,
                            Result);                         
   Posit_controlpath control_path(clk,rst,start,ID_EX_IR,
                            posit_RegWrite,custom_sel); 
    Posit_datapath data_path(clk,rst,ID_EX_IR,
                               rdData1,rdData2,sr1,sr2,dr,custom_sel); 
                               //done 
    Posit_Multiplexer_3ch posit_sign (Result_sign, add_Result_sign, mul_Result_sign, div_Result_sign, custom_sel); 
    Posit_Multiplexer_3ch posit_reg_S (Result_reg_S, add_Result_reg_S, mul_Result_reg_S, div_Result_reg_S, custom_sel); 
    Posit_Multiplexer_3ch_reg_N posit_reg_N (Result_reg_N, add_Result_reg_N, mul_Result_reg_N, div_Result_reg_N, custom_sel); 
    Posit_Multiplexer_3ch_exp posit_exp (Result_exp, add_Result_exp, mul_Result_exp, div_Result_exp, custom_sel); 
    Posit_Multiplexer_3ch_frac posit_frac (Result_frac, add_Result_frac, mul_Result_frac, div_Result_frac, custom_sel);                                                       
endmodule

module Posit_Multiplexer_3ch_frac (mux_out, data_a, data_b, data_c, selectpin);
  parameter 	word_size = 32; parameter es=2;
  output 		[word_size-es-4:0]	 mux_out;
  input 	[word_size-es-4:0]data_a, data_b, data_c;
  input 		[1: 0] selectpin;

  assign  mux_out = (selectpin == 0) ? data_a: (selectpin == 2) ? data_b : (selectpin == 3) ? data_c:6'bx;
endmodule
module Posit_Multiplexer_3ch_exp (mux_out, data_a, data_b, data_c, selectpin);
  parameter 	word_size = 32; parameter es=2;
  output 		[es-1:0]	 mux_out;
  input 	 [es-1:0]data_a, data_b, data_c;
  input 		[1: 0] selectpin;

  assign  mux_out = (selectpin == 0) ? data_a: (selectpin == 2) ? data_b : (selectpin == 3) ? data_c:6'bx;
endmodule
module Posit_Multiplexer_3ch_reg_N (mux_out, data_a, data_b, data_c, selectpin);
  parameter 	word_size = 32;
  output 		[5:0]	 mux_out;
  input 	 [5:0]	data_a, data_b, data_c;
  input 		[1: 0] selectpin;

  assign  mux_out = (selectpin == 0) ? data_a: (selectpin == 2) ? data_b : (selectpin == 3) ? data_c:6'bx;
endmodule
module Posit_Multiplexer_3ch (mux_out, data_a, data_b, data_c, selectpin);
  parameter 	word_size = 32;
  output 			 mux_out;
  input 	 	data_a, data_b, data_c;
  input 		[1: 0] selectpin;

  assign  mux_out = (selectpin == 0) ? data_a: (selectpin == 2) ? data_b : (selectpin == 3) ? data_c:1'bx;
endmodule
 
module Posit_controlpath(clk,rst,start,ID_EX_IR,
posit_RegWrite,custom_sel);
 input clk,rst,start;
 //output reg done=1'b0;
 //output [6:0]custom_type;
 
 output reg posit_RegWrite;
 parameter custom_op_size = 2;
 output reg [custom_op_size-1: 0] 	custom_sel;
 parameter word_size=32;
 input [word_size-1:0]ID_EX_IR;

 //output posit_curr_state;
  localparam sp0=2'b00, sp1=2'b01, sp2=2'b10, sp3=2'b11;
  reg [1:0] posit_nxt_state, posit_curr_state;
 
  reg [6:0]custom_opcode,custom_type;
  reg [6:0]custom_funct7;
  parameter custom_0_type=7'b0001011; 
    
    // custom_SEL
   
    parameter custom_ADD     = 2'b00;
    //parameter custom_SUB     = 2'b01;
    parameter custom_MUL     = 2'b10;
   parameter custom_DIV     = 2'b11;
    

  //control path state transition
always @(posedge clk)
  begin
  
  custom_opcode=ID_EX_IR[6:0];custom_funct7=ID_EX_IR[31:25];
  //funct3=IF_ID_IR[14:12];
  if(rst)begin:oo
     posit_curr_state <= sp0;
    end
  else
     posit_curr_state <= posit_nxt_state;

  end
  //control path NSD and OD
 
 
  always @(posedge clk)
  begin 
  
  case(posit_curr_state)
  sp0:#5 if(start) posit_nxt_state = sp1; else posit_nxt_state = sp0;
  sp1:begin//fetch
  #5
  posit_nxt_state = sp2;
    custom_type<=custom_opcode;
  end
  sp2:begin//decode
   posit_nxt_state = sp3;
   if(custom_type==custom_0_type)
    begin 
        custom_sel=(custom_funct7==7'b0000000)?custom_ADD:(custom_funct7==7'b0001000)?custom_MUL
        :(custom_funct7==7'b0001100)?custom_DIV:2'bxx;
    end
   
   end
  sp3: begin//WRITEBACK
  #5
  
   posit_RegWrite=1;
 
   posit_nxt_state = sp0; 
   //done=1'b1;
  end
  default: posit_nxt_state = sp0;
  endcase
  end
  
  endmodule
module Positregbank(rdData1,rdData2,wrData,sr1,sr2,dr,posit_RegWrite,rst,clk);
input clk,posit_RegWrite,rst;
input [4:0] sr1,sr2,dr;
input[31:0] wrData;
output  reg [31:0] rdData1,rdData2;
integer k;
reg[31:0] regfile[0:31];


always @(posedge clk)
begin
    rdData1=(sr1==0)?32'b0:regfile[sr1];rdData2=(sr2==0)?32'b0:regfile[sr2];
    if (rst)
        begin
            for(k=0;k<32;k=k+1)
             regfile[k]<=0;
        end

    else
        begin
           // if(RegWrite&dr!=0)
           if((posit_RegWrite==1)&&(dr!==5'b0))
            regfile[dr]<=wrData;
            
        end
  end      
endmodule


module Posit_Multiplexer_2ch (mux_out, data_0, data_1,  selectpin);
  parameter 	word_size = 32;
  output 		[word_size-1: 0]	 mux_out;
  input 		[word_size-1: 0] 	data_0, data_1;
  input          selectpin;
  //always@(rst)		 

 
  assign mux_out = (selectpin == 0) ? data_0: (selectpin == 1) ? data_1 : 1'bx;
endmodule


module Posit_extract_block(clk,rst,A1,B1,
        A_sign,A_reg_S,A_reg_N,A_exp,A_frac,B_sign,B_reg_S,B_reg_N,B_exp,B_frac,Z,Inf);
parameter word_size=32;
parameter es=2;
//input start,done;
input [word_size-1:0]A1,B1;input clk,rst;
output reg Z,Inf;
reg Z1,Z2,Inf1,Inf2;
output reg A_sign,B_sign,A_reg_S,B_reg_S; 
reg [word_size-1:0]A,B,A_tmp,B_tmp;
reg [word_size-4:0]A_flush,B_flush;

 output reg [5:0]A_reg_N,B_reg_N;// MSB bound=log2N
 output reg [es-1:0]A_exp,B_exp;
 output reg [word_size-es-3:0]A_frac,B_frac;
integer k,cA,cB,j;
//Check for Exceptions

always @(posedge clk)
begin
if (rst)begin
A=0;B=0;end
A=A1;B=B1;
Z1=~(|A); Z2=~(|B); Z=Z1&Z2;
Inf1=A[word_size-1]&~|A[word_size-2:0]; Inf2=B[word_size-1]&~|B[word_size-2:0]; Inf=Inf1|Inf2;
// Sign Extraction
A_sign=A[word_size-1];  B_sign=B[word_size-1]; 
A[word_size-2:0]=(A_sign)?-A[word_size-2:0]:A[word_size-2:0];
B[word_size-2:0]=(B_sign)?-B[word_size-2:0]:B[word_size-2:0];
//Regime Extraction
A_reg_S=A[word_size-2];B_reg_S=B[word_size-2];
A_tmp=A_reg_S?~A:A; B_tmp=B_reg_S?~B:B;
A_reg_N=0; cA=0;B_reg_N=0; cB=0;// LOD (000..1) initialising the count A_reg_N=0 and the loop break variable c=0
for(k=word_size-2;k>=0;k=k-1) //LOD 
 begin
 if(A_tmp[k]==0 & cA==0)A_reg_N=A_reg_N+1;
 else
 cA=1;
 end
 for(j=word_size-2;j>=0;j=j-1) //LOD 
  begin
  if(B_tmp[j]==0 & cB==0)B_reg_N=B_reg_N+1;
  else
  cB=1;
  end
  //Exponent Extraction
  A_flush=A<<(A_reg_N-1); A_exp[es-1:0]=A_flush[word_size-4:word_size-4-es+1];//[4:3] for <8,2>
  B_flush=B<<(B_reg_N-1); B_exp[es-1:0]=B_flush[word_size-4:word_size-4-es+1];
  //Fraction Extraction
  A_frac={1'b1,A_flush[word_size-es-4:0]};
  B_frac={1'b1,B_flush[word_size-es-4:0]};
end
endmodule


module add_block_Posit(clk,rst,A_sign,A_reg_S,A_reg_N,A_exp,A_frac,B_sign,B_reg_S,B_reg_N,B_exp,B_frac,
add_Result_sign,add_Result_reg_S,add_Result_reg_N,add_Result_exp,add_Result_frac);
 parameter N=32,es=2;
 input  A_sign,B_sign,A_reg_S,B_reg_S;
 input  clk,rst;
 input  [5:0]A_reg_N,B_reg_N;
 input  [es-1:0]A_exp,B_exp;
 input  [N-es-3:0]A_frac,B_frac;
 output reg add_Result_sign,add_Result_reg_S;
 output reg [N-es-4:0]add_Result_frac; 

 output reg [es-1:0]add_Result_exp;
 output reg [5:0]add_Result_reg_N;
 
 reg [4:0]left_shift;//to represent(no of bits in result_frac-1)
  reg neg_condition,carry_frac,carry_exp; reg [5+es-1:0]Ediff;//Ediff has ES+RS(es+2) bits
 reg temp_sign,temp_reg_S,A1_sign,B1_sign,A1_reg_S,B1_reg_S;
  reg [5:0]temp_reg_N,A1_reg_N,B1_reg_N;
  reg [es-1:0]temp_exp,A1_exp,B1_exp;reg swap;
  reg [N-es-3:0]temp_frac,A1_frac,B1_frac;
 integer break=0,i;
reg [N-es-2:0]Result_frac1;reg [es:0]Result_exp1;
 always @(posedge clk)
 begin
 carry_frac=0;carry_exp=0;temp_frac=0;temp_exp=0;temp_reg_N=0;temp_sign=0;temp_reg_S=0;left_shift=0;
 A1_sign=A_sign;A1_reg_S=A_reg_S;A1_reg_N=A_reg_N;A1_exp=A_exp;A1_frac=A_frac;
 B1_sign=B_sign;B1_reg_S=B_reg_S;B1_reg_N=B_reg_N;B1_exp=B_exp;B1_frac=B_frac;
 swap=(A1_reg_S==0&B1_reg_S==1)|(A1_reg_S==0&B1_reg_S==0&A1_reg_N>B1_reg_N)|(A1_reg_S==0&B1_reg_S==0&A1_reg_N==B1_reg_N&A1_exp<B1_exp)|(A1_reg_S==0&B1_reg_S==0&A1_reg_N==B1_reg_N&A1_exp==B1_exp&A1_frac<B1_frac)|(A1_reg_S==1&B1_reg_S==1&A1_reg_N<B1_reg_N)|(A1_reg_S==1&B1_reg_S==1&A1_reg_N==B1_reg_N&A1_exp<B1_exp)|(A1_reg_S==1&B1_reg_S==1&A1_reg_N==B1_reg_N&A1_exp==B1_exp&A1_frac<B1_frac);
 if(swap)//swap A and B if A<B so that the A=large and B=small
  begin
  temp_sign=A1_sign;temp_reg_S=A1_reg_S;temp_reg_N=A1_reg_N;temp_exp=A1_exp;temp_frac=A1_frac;
  A1_sign=B1_sign;A1_reg_S=B1_reg_S;A1_reg_N=B1_reg_N;A1_exp=B1_exp;A1_frac=B1_frac;
  B1_sign=temp_sign;B1_reg_S=temp_reg_S;B1_reg_N=temp_reg_N;B1_exp=temp_exp;B1_frac=temp_frac;
  end
  Ediff=(A1_reg_N-B1_reg_N)+(A1_exp-B1_exp);
  B1_frac=B1_frac>>Ediff;
  //Result_frac1=(A1_sign^B1_sign)?(A1_frac-B1_frac):(A1_frac+B1_frac);carry_frac=Result_frac1[N-es-2];
  if (A1_sign^B1_sign==1)
  begin
      B1_frac=B1_frac;
  end    
  Result_frac1=A1_frac+B1_frac;carry_frac=Result_frac1[N-es-2];
  neg_condition=(A1_sign^B1_sign==1)&(Result_frac1[N-es-2]==0)&(Result_frac1[N-es-3]==1);//Checking negative condition
  
  if(neg_condition)
    begin
      Result_frac1=-Result_frac1;
    end
    
    //Result normalisation
  if(A1_sign==B1_sign & Result_frac1[N-es-2]==1)
    begin
     Result_frac1=Result_frac1>>1;//carry_frac=1;  
    end
  else
    begin
      //while(~Result_frac1[N-es-3]) 
                                       for(i=0;i<27;i=i+1)//Result_frac1-2=11
                                         begin
                                            if(Result_frac1[N-es-3]==0 &break==0)
                                              begin
                                                Result_frac1=Result_frac1<<1;left_shift=left_shift+1;
                                              end
                                              else break=1;  
                                         end
        //begin
        // Result_frac1=Result_frac1<<1;left_shift=left_shift+1;
       // end
        if(left_shift>N-es-2)Result_frac1=0;  
      end
    //adjust result_exp and result_reg_N
    add_Result_frac=Result_frac1[N-es-4:0]; 
    Result_exp1=A1_exp;add_Result_reg_N=A1_reg_N;
    Result_exp1=carry_frac?Result_exp1+1:Result_exp1;add_Result_exp=Result_exp1[es-1:0];add_Result_reg_S=add_Result_exp[es-1];
    if(Result_exp1[es]==1)carry_exp=1;
    add_Result_reg_N=carry_exp?add_Result_reg_N+1:add_Result_reg_N;
    //SIGN of result
    add_Result_sign=A1_sign;
 end
endmodule
module mul_block_Posit(clk,rst,A_sign,A_reg_S,A_reg_N,A_exp,A_frac,B_sign,B_reg_S,B_reg_N,B_exp,B_frac,mul_Result_sign,mul_Result_reg_S,mul_Result_reg_N,mul_Result_exp,mul_Result_frac);
  parameter N=32,es=2;
  input  A_sign,B_sign,A_reg_S,B_reg_S;input  clk,rst;
  input [5:0]A_reg_N,B_reg_N;
  input wire [es-1:0]A_exp,B_exp;
  input wire [N-es-3:0]A_frac,B_frac;
  output reg mul_Result_sign,mul_Result_reg_S;
  output reg [N-es-4:0]mul_Result_frac;
  reg [N-es-2:0]Result_frac1;
  output reg [es-1:0]mul_Result_exp;
  reg [es:0]Result_exp1;
  output reg [5:0]mul_Result_reg_N;
  //reg [1:0]left_shift=0;//to represent(no of bits in result_frac-1)
  //Exponent Comparison
  reg carry_frac=0,carry_exp=0;//Ediff has ES+RS(es+2) bits
  reg A1_sign,B1_sign,A1_reg_S,B1_reg_S;
   reg [5:0]A1_reg_N,B1_reg_N;
  reg [es-1:0]A1_exp,B1_exp;
  reg [N-es-3:0]A1_frac,B1_frac; reg [55:0]Result_frac_temp;//2(N-es-2)-1:0
  always @(posedge clk)
  begin
  A1_sign=A_sign;A1_reg_S=A_reg_S;A1_reg_N=A_reg_N;A1_exp=A_exp;A1_frac=A_frac;
  B1_sign=B_sign;B1_reg_S=B_reg_S;B1_reg_N=B_reg_N;B1_exp=B_exp;B1_frac=B_frac;
  //multiplication
   Result_frac_temp=A1_frac*B1_frac;
   Result_frac1=Result_frac_temp[55:N-es-3];//here 55:27//7:3
     carry_frac=Result_frac1[N-es-2];
     //Result normalisation
     Result_frac1=carry_frac?Result_frac1>>1:Result_frac1;
    mul_Result_frac=Result_frac1[N-es-4:0]; 
     //exponent calculation
     Result_exp1=A1_exp+B1_exp;
     Result_exp1=carry_frac?Result_exp1+1:Result_exp1;
     if(Result_exp1[es]==1)carry_exp=1;
     mul_Result_exp=Result_exp1[es-1:0];
     //Regime calculation
     mul_Result_reg_S=mul_Result_exp[es-1];
     mul_Result_reg_N=A1_reg_N+B1_reg_N;
     mul_Result_reg_N=carry_exp?mul_Result_reg_N+1:mul_Result_reg_N;
     //sign of result
     mul_Result_sign=A_sign^B_sign;
     
  end
 endmodule
 
 
 module div_block_Posit(clk,rst,A_sign,A_reg_S,A_reg_N,A_exp,A_frac,B_sign,B_reg_S,B_reg_N,B_exp,B_frac,
 div_Result_sign,div_Result_reg_S,div_Result_reg_N,div_Result_exp,div_Result_frac);
   parameter N=32,es=2;
   input  A_sign,B_sign,A_reg_S,B_reg_S;
   input clk,rst;
   input  [5:0]A_reg_N,B_reg_N;
   input  [es-1:0]A_exp,B_exp;
   input  [N-es-3:0]A_frac,B_frac;
   output reg div_Result_sign,div_Result_reg_S;
   reg [N-es-2:0]Result_frac1;output 
   reg [N-es-4:0]div_Result_frac;
   output reg [es-1:0]div_Result_exp;
    reg [es:0]Result_exp1;
   output reg [5:0]div_Result_reg_N;
    reg [1:0]left_shift=0;//to represent(no of bits in result_frac-1)
   //Exponent Comparison
   reg carry_exp=0;//Ediff has ES+RS(es+2) bits
   reg A1_sign,B1_sign,A1_reg_S,B1_reg_S;
    reg [5:0]A1_reg_N,B1_reg_N;
   reg [es-1:0]A1_exp,B1_exp;
   reg [N-es-3:0]A1_frac,B1_frac;//2(N-es-2)-1:0
 reg break=0;integer i;
   always @(posedge clk)
   begin
   A1_sign=A_sign;A1_reg_S=A_reg_S;A1_reg_N=A_reg_N;A1_exp=A_exp;A1_frac=A_frac;
   B1_sign=B_sign;B1_reg_S=B_reg_S;B1_reg_N=B_reg_N;B1_exp=B_exp;B1_frac=B_frac;
   //multiplication
    Result_frac1=A1_frac/B1_frac;
    
    if (Result_frac1[N-es-3]==0)
                             for(i=0;i<3;i=i+1)
                                             begin
                                                if(Result_frac1[N-es-3]==0 &break==0)
                                                  begin
                                                    Result_frac1=Result_frac1<<1;left_shift=left_shift+1;
                                                  end
                                                  else break=1;  
                                             end
    //Result_frac1=Result_frac_temp[7:N-es-3];//7:3
      //carry_frac=Result_frac1[N-es-2];
      //Result normalisation
     // Result_frac1=carry_frac?Result_frac1>>1:Result_frac1;
     if(left_shift>N-es-2)Result_frac1=0; 
     div_Result_frac=Result_frac1[N-es-4:0]; 
      //exponent calculation
      Result_exp1=A1_exp-B1_exp;
      //Result_exp1=carry_frac?Result_exp1+1:Result_exp1;
      if(Result_exp1[es]==1)carry_exp=1;
      div_Result_exp=Result_exp1[es-1:0];
      //Regime calculation
      div_Result_reg_S=div_Result_exp[es-1];
     div_Result_reg_N=A1_reg_N+B1_reg_N;
      div_Result_reg_N=carry_exp?div_Result_reg_N+1:div_Result_reg_N;
      //sign of result
       div_Result_sign=A_sign^B_sign;
      
   end
  endmodule
 
 
 
 
module Posit_encoder_block(clk,rst,Z,Inf,Result_sign,Result_reg_S,Result_reg_N,Result_exp,Result_frac,
        Result);    
parameter N=32,es=2;
    input Result_sign,Result_reg_S,Z,Inf;
 input [5:0]Result_reg_N;input clk,rst;
 input [es-1:0]Result_exp;
 input [N-es-4:0]Result_frac;
 output reg [N-1:0]Result; //output reg [N-1:0]Result_final;
 reg [N-1+3:0]REF;
 reg ULP_add,G,R,S,L;
 integer k,i;
 //always @(Result_sign,Result_reg_S,Result_reg_N,Result_exp,Result_frac,Z,Inf)
 always @(posedge clk)
  begin
 REF={~Result_reg_S,Result_exp,Result_frac,2'b0,3'b0};
// Result_final=Result;//N-es-1 MSB bits of Result_frac
 REF=REF>>Result_reg_N;
 k=N-1+3;
 for (i=0;i<Result_reg_N;i=i+1)//Filling the regime bits with ~Result_reg_S
     begin
     REF[k]=Result_reg_S;
     k=k-1;
      end
 
 S=REF[0];R=REF[1];G=REF[2];L=REF[3];
 
 if(Result_reg_N<N-es-2)
   begin
       ULP_add=G*(R+S)+L*G*(~(R+S));
       //REF=REF+{N-1'b0,ULP_add,3'b0};
       REF=REF+35'b00000000000000000000000000000001000;//N+3 bits
   end
   REF={Result_sign,REF[N-1+3:1+3]};
   if(Z==1)
    begin
     Result=0;
    end
   else if(Inf==1)
    begin
     Result=32'b10000000000000000000000000000000;//Result=N'b100000..
    end
   else 
    begin
     Result=REF;
    end   
  end
endmodule

module Posit_datapath(clk,rst,ID_EX_IR,
    rdData1,rdData2,sr1,sr2,dr,custom_sel);
parameter custom_op_size = 2;
     input  [custom_op_size-1: 0]custom_sel;parameter word_size=32;
parameter es=2;
    


input clk,rst;input [word_size-1:0]rdData1,rdData2;
input [word_size-1:0]ID_EX_IR;
//output 
reg [word_size-1:0]pcsr;
output reg [4:0]sr1,sr2,dr;
reg  DZ;

 always @(posedge clk)
 begin:system_oKK
 pcsr[31:13]=19'b0;
 //pcsr[3]=DZ;
 if(custom_sel==2'b11 & rdData2==32'b0)pcsr[3]=1;
DZ<= pcsr[3];
 pcsr[12:8]=5'b00010;
 pcsr[7:5]=3'b000;
 pcsr[2:0]=0;pcsr[4]=0; 
 sr1<=ID_EX_IR[19:15];
 sr2<=ID_EX_IR[24:20];
 
dr<=ID_EX_IR[11:7]; 



 end

 endmodule

module Alu_RISCV_BRANCH (alu_zero_flag_branch,ALU_data_1_branch,ALU_data_2_branch,rst);   
output alu_zero_flag_branch;parameter word_size=32;
input[word_size-1:0]ALU_data_1_branch,ALU_data_2_branch;input rst;
reg [word_size-1:0]alu_out_branch;

  
  assign  alu_zero_flag_branch = ~|alu_out_branch;
  always @ ( ALU_data_1_branch or ALU_data_2_branch) 
  alu_out_branch = ALU_data_1_branch - ALU_data_2_branch;
  
endmodule

module Data_Memory_Unit (data_out, data_in, address, clk, MemWrite,MemRead);
  parameter word_size = 32;
  parameter memory_size = 256;

  output  [word_size-1: 0] data_out;
  input [word_size-1: 0] data_in;
  input [word_size-1: 0] address;
  input clk, MemWrite,MemRead;
  reg [word_size-1: 0] memory [memory_size-1: 0];


  always @ (posedge clk)
    //if (MemWrite) memory[address] <= data_in;
    memory[address]<=(MemWrite==1)?data_in:memory[address];
    assign data_out = (MemRead==1)?memory[address]:32'bx;

endmodule


module Instruction_Memory_Unit (data_out, address, clk);
  parameter word_size = 32;
  parameter memory_size = 15;

  output reg [word_size-1: 0] data_out;
  
  input [word_size-1: 0] address;
  input clk;
  reg [word_size-1: 0] memory [memory_size-1: 0];
  
  always @ (posedge clk)
    begin
   // memory[0]=32'h00a00093;                 //ADDI R1, R0, 10
   // memory[1]=32'h01400113;
  // memory[1]=32'h00208233;  //ADD R4,R1,R2
  // memory[2]=32'h40128333;   //SUB R6,R5,R1
   // memory[2]=32'h01900193;
  memory[3]=32'h0021e3b3;    //OR R7,R3,R2
   // memory[3]=32'h00208233;
  memory[4]=32'h0311c513; // XORI R10,R3,49
   // memory[4]=32'h003202b3;
  //memory[0]=32'h001101d3;  //FADD.S R3,R2,R1
  //memory[1]=32'h101101d3;//FMUL.S R3,R2,R1
   //memory[2]=32'h181101d3;//FDIV.S R3,R2,R1
  
  //memory[0]=32'h0011018B; //PADD PR3,PR2,PR1
  //memory[1]=32'h1011028B;  //PMUL PR5,PR2,PR1
  //memory[2]=32'h1811038B;  //PDIV PR7,PR2,PR1
  
  //memory[0]=32'hC051332B;  //F6=P2+I5 
   //memory[1]=32'hC051532B; //P6=F2+I5
  // memory[2]=32'h6051632B; //I6=P2+F5
  
  
  //memory[0]=32'hD051332B; //F6=P2*I5
  // memory[1]=32'hD051532B; //P6=F2*I5
  //memory[2]=32'h7051632b; //I6=P2*F5
   memory[0]=32'hd851332b; //F6=P2/I5 
   memory[1]=32'hd851532b; //P6=F2/I5
   memory[2]=32'h7851532b; //I6=P2/F5
   
    memory[5]=32'h40128333;
    memory[6]=32'h0011018B;
    memory[7]=32'h1011028B;
    memory[8]=32'h1811038B;
    memory[9]=32'h001101d3;
    memory[10]=32'h101101d3;
    memory[11]=32'h181101d3;
    memory[12]=32'hC051332B;
    memory[13]=32'hC051532B;
    memory[14]=32'h6051632B;
    end
  always @ (posedge clk)
   data_out= memory[address];
endmodule


module Alu_RISCV (alu_zero_flag, alu_out, data_1, data_2, sel,rst);
  parameter word_size = 32;
  parameter op_size = 4;
  // Opcodes
 
  parameter ADD 	= 4'b0000;
  parameter SUB 	= 4'b0001;
  parameter OR 	= 4'b0010;
    parameter AND 	= 4'b0011;
  parameter XOR 	= 4'b0100;
  parameter XORI 	= 4'b0101;
  parameter ADDI  		= 4'b0110;
  parameter LW		= 4'b0111;
  parameter SW		= 4'b1000;
  parameter BEQ		= 4'b1001;
  parameter BNQ		= 4'b1010;
   parameter MUL		= 4'b1011; 
    parameter DIV		= 4'b1100;

input rst;
 //parameter R_type=7'b0110011;//00 TYPES
// parameter I_type=7'b0010011;//01
/// parameter S_type=7'b0100011;//10
// parameter SB_type=7'b1100011;//11
  output 			alu_zero_flag;
  output [word_size-1: 0] 	alu_out;
  input 	[word_size-1: 0] 	data_1, data_2;
  input 	[op_size-1: 0] 	sel;
  reg 	[word_size-1: 0]	alu_out;
 
  ///reg [1:0]type;
  //reg  [3:0]alu_op;
  assign  alu_zero_flag = ~|alu_out;
  always @ (sel or data_1 or data_2 or rst )  
     //type= IR[6:0]==R_type?00:IR[6:0]==I_type?01:IR[6:0]==S_type?10:11;
begin
 if(rst)alu_out<=0;
     case  (sel)
      
      ADD:	alu_out = data_1 + data_2;  // Reg_Y + Bus_1
      SUB:	alu_out = data_1 - data_2;
      OR: alu_out = data_1 | data_2;
       AND:	alu_out = data_1 & data_2;
       XOR: alu_out = data_1 ^ data_2;
       XORI:alu_out = data_1 ^ data_2;
       ADDI:alu_out = data_1 + data_2;
       LW:alu_out = data_1 + data_2;
       SW:alu_out = data_1 + data_2;
       BEQ:alu_out = data_1 + data_2;
       BNQ:alu_out = data_1 + data_2;
       MUL:alu_out = data_1 * data_2;
       DIV:alu_out = data_1 / data_2;
       
     
      default: 	alu_out = 1'bx;
    endcase 
    end
endmodule


module Multiplexer_2ch (mux_out, data_0, data_1,  selectpin);
  parameter 	word_size = 32;
  output 		[word_size-1: 0]	 mux_out;
  input 		[word_size-1: 0] 	data_0, data_1;
  input          selectpin;
  //always@(rst)		 

 
  assign mux_out = (selectpin == 0) ? data_0: (selectpin == 1) ? data_1 : 1'bx;
endmodule
module controlpath(clk,rst,start,IF_ID_IR,alu_zero_flag_branch,type,ALU_srcA,ALU_srcB,sel,
PC_src,MemtoReg,RegWrite,MemRead,MemWrite,done,curr_state);
 input clk,rst,start;
 input alu_zero_flag_branch;
 output [6:0]type;
 output reg ALU_srcA,ALU_srcB;
 output reg PC_src,MemtoReg,MemRead,MemWrite,RegWrite;
 parameter op_size = 4;
 output 	reg [op_size-1: 0] 	sel;
 parameter word_size=32;
 input [word_size-1:0]IF_ID_IR;
// reg [word_size-1:0]PC,NPC,data_0;
 //reg HALTED=0;
  output reg done=0;output curr_state;
  localparam s0=3'b000, s1=3'b001, s2=3'b010, s3=3'b011,s4=3'b100,s5=3'b101;
  reg [2:0] nxt_state, curr_state;
  reg  branch;
  reg [6:0]opcode,type;
  reg [6:0]funct7;reg[2:0]funct3;
  parameter R_type=7'b0110011; parameter I_type=7'b0010011; parameter S_type=7'b0100011; parameter SB_type=7'b1100011;parameter NONE=7'bxxxxxxx;
  parameter I_type_LW=7'b0000011;parameter Posit_custom_0=7'b0001011;
    // SEL
   
    parameter ADD     = 4'b0000;
    parameter SUB     = 4'b0001;
    parameter OR     = 4'b0010;
      parameter AND     = 4'b0011;
    parameter XOR     = 4'b0100;
    parameter XORI     = 4'b0101;
    parameter ADDI          = 4'b0110;
    parameter LW        = 4'b0111;
    parameter SW        = 4'b1000;
    parameter BEQ        = 4'b1001;
    parameter BNQ        = 4'b1010;
     parameter MUL        = 4'b1011; 
      parameter DIV        = 4'b1100;

  //control path state transition
always @(posedge clk)
  begin
  
  opcode=IF_ID_IR[6:0];funct7=IF_ID_IR[31:25];funct3=IF_ID_IR[14:12];
  
  
  if(rst)begin:oo
    curr_state <= s0;
    end
   
  else
    curr_state <= nxt_state;

  end
  //control path NSD and OD
 
 
  always @(posedge clk)
  begin 
  
    

  case(curr_state)
  s0:#5 if(start) nxt_state = s1; else nxt_state = s0;
  s1:begin//fetch
  #5
  nxt_state = s2;
  end
  s2:begin//decode
   #5
   type<=opcode;
  
   nxt_state = s3;
   end
  s3: begin//execute
  #5
  nxt_state = s4; 
  ALU_srcA<=(type==SB_type)?0:1; ALU_srcB<=(type==R_type)?0:1;
  if(type==R_type)
      begin
        if(funct7==7'b0100000)sel=SUB;
        else if(funct7==7'b0000000)begin
                                      
                                        case(funct3)
                                        3'b110:sel=OR;
                                        3'b000:sel=ADD;
                                        3'b111:sel=AND;
                                        3'b100:sel=XOR;
                                         endcase
                                      end
                                
         else if(funct7==7'b0000001)begin
                                  sel=(funct3==3'b000)?MUL:DIV;
                                  end     
      end
    else if(type==I_type)
      begin
       
       sel=(funct3==3'b100)?XORI:ADDI;
      end
   else if(type==I_type_LW)   sel=LW;
  else if(type==SB_type)
          begin
           sel=(funct3==3'b000)?BEQ:BNQ;
          end
  else if(type==S_type)   sel=SW;
  else sel=4'bxxxx; 
  end
  s4: begin//MEMORY
  #5
  nxt_state = s5;
  branch=(type==SB_type)?1:0;
  MemWrite=(type==S_type)?1:0;
  MemRead=(sel==LW)?1:0;
 if(sel==BEQ)PC_src=branch&alu_zero_flag_branch;
 else PC_src=branch&~alu_zero_flag_branch;
  
  end
  s5: begin//WRITEBACK
  #5
   MemtoReg=((type==R_type)|(type==I_type))?1:0;
   //XD=(type==Posit_custom_0&xd==1)?0:1;
   RegWrite=(type==I_type)|(type==R_type)|(type==I_type_LW)?1:0;
  done = 1'b1;
   nxt_state = s0; 
  end
  default: nxt_state = s0;
  endcase
  end
  
  endmodule

module regbank(rdData1,rdData2,wrData,sr1,sr2,dr,RegWrite,rst,clk);
input clk,RegWrite,rst;
input [4:0] sr1,sr2,dr;
input[31:0] wrData;
output  reg [31:0] rdData1,rdData2;
integer k,i,c;
reg[31:0] regfile[0:31];


always @(posedge clk)
begin
    rdData1=(sr1==0)?32'b0:regfile[sr1];rdData2=(sr2==0)?32'b0:regfile[sr2];
    if (rst)
        begin
            for(k=0;k<32;k=k+1)
             regfile[k]<=0;
        end

    else
        begin
           // if(RegWrite&dr!=0)
           c<=0;
           for (i=0;i<32;i=i+1)
            begin
            if(wrData[i]==1'bx && c==0)
              c<=1;
              end
           if((RegWrite==1)&&(dr!==5'b0)&&(wrData!=='bx)&&(c==0))
            regfile[dr]<=wrData;
            
        end
  end      
endmodule

module datapath(clk,rst,type,PC_in,
IF_MUX_DATA0,IF_MUX_DATA1,
    IF_ID_IR,alu_zero_flag,EX_MEM_B,EX_MEM_ALUout,alu_out,MEM_WB_ALUout,
    ID_EX_B,ID_EX_Imm,ID_EX_NPC,ID_EX_A,rdData1,rdData2,sr1,sr2,dr,LMD,MEM_WB_LMD,INST,curr_state,MEM_WB_A,MEM_WB_B,MEM_WB_IR);
    
localparam s0=3'b000, s1=3'b001, s2=3'b010, s3=3'b011,s4=3'b100,s5=3'b101;
parameter word_size=32; parameter R_type=7'b0110011; parameter I_type=7'b0010011; parameter S_type=7'b0100011; parameter SB_type=7'b1100011;parameter NONE=7'bxxxxxxx;
 parameter I_type_LW=7'b0000011;

reg [20:0]ID_EX_Imm_R;reg [19:0]ID_EX_Imm_SB;
input clk,rst;

input [6:0]type;input [2:0]curr_state;
input [word_size-1:0]rdData1,rdData2,LMD,INST,alu_out;
input [word_size-1:0]PC_in;
output reg [word_size-1:0] IF_MUX_DATA0,IF_MUX_DATA1,MEM_WB_LMD;output [word_size-1:0]IF_ID_IR,MEM_WB_ALUout;
reg EX_MEM_zero;
reg[word_size-1:0]EX_MEM_ALUout,IF_ID_NPC,IF_ID_IR;
reg[word_size-1:0]ID_EX_NPC,ID_EX_A,ID_EX_B,ID_EX_Imm,ID_EX_IR,EX_MEM_A;
output reg[word_size-1:0]MEM_WB_A,MEM_WB_B,MEM_WB_IR;
reg[word_size-1:0]EX_MEM_IR,EX_MEM_B;output [word_size-1:0]EX_MEM_B,EX_MEM_ALUout,ID_EX_B,ID_EX_Imm,ID_EX_NPC,ID_EX_A;
reg[word_size-1:0]MEM_WB_ALUout;
output reg [4:0]sr1,sr2,dr;
//output reg xd;


input alu_zero_flag;

 


 always @(posedge clk)
 begin:system_ok

//FETCH
     begin
     
        IF_MUX_DATA0<=PC_in+1;
        IF_MUX_DATA1<=EX_MEM_ALUout;
        
        IF_ID_NPC<=PC_in;
        IF_ID_IR<=INST;
        
      end
 //DECODE
 begin
        
        
 ID_EX_NPC<=IF_ID_NPC;
 sr1<=IF_ID_IR[19:15];
 sr2<=IF_ID_IR[24:20];
dr<=IF_ID_IR[11:7]; 

 ID_EX_A<=rdData1;
 ID_EX_B<=rdData2; 
 ID_EX_IR<=IF_ID_IR;
 case(type)
 I_type: begin

 ID_EX_Imm_R<={21{IF_ID_IR[31]}};
 ID_EX_Imm<={ID_EX_Imm_R[20:0],IF_ID_IR[30:25],IF_ID_IR[24:21],IF_ID_IR[20]};
 end
 I_type_LW: begin
 
  ID_EX_Imm_R<={21{IF_ID_IR[31]}};
  ID_EX_Imm<={ID_EX_Imm_R[20:0],IF_ID_IR[30:25],IF_ID_IR[24:21],IF_ID_IR[20]};
  end
 S_type: begin

  ID_EX_Imm_R<={21{IF_ID_IR[31]}};
  ID_EX_Imm<={ID_EX_Imm_R[20:0],IF_ID_IR[30:25],IF_ID_IR[11:8],IF_ID_IR[7]};
  end
  SB_type: begin

   ID_EX_Imm_SB<={20{IF_ID_IR[31]}};
   ID_EX_Imm<={ID_EX_Imm_SB[19:0],IF_ID_IR[7],IF_ID_IR[30:25],IF_ID_IR[11:8],1'b0};
   end
   default: ID_EX_Imm<=31'b0;
 endcase
 end
 //EXECUTE
  begin 
  EX_MEM_IR<=ID_EX_IR;
  EX_MEM_A<=ID_EX_A;
  EX_MEM_B<=ID_EX_B;
  EX_MEM_ALUout<=alu_out;
  EX_MEM_zero<=alu_zero_flag;
  end 
//MEMORY
    begin 
     MEM_WB_A<=EX_MEM_A;
     MEM_WB_B<=EX_MEM_B;
     MEM_WB_LMD<=LMD;
     MEM_WB_ALUout<=EX_MEM_ALUout;
     MEM_WB_IR<=EX_MEM_IR;
     
     end

 end

 endmodule
