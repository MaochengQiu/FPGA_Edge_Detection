`timescale 1ns/1ps
`default_nettype none
// Same-cycle video overlay. Two published, previous-frame models. Real edges
// are green; a validated quadrilateral's locally absent model is dashed amber.
module img_geometry_overlay #(parameter WIDTH=1920,HEIGHT=1080,S=4)(
 input wire clk,rst_n,input wire [3:0] ctl,input wire edge_pixel,
 input wire [2:0] shape,shape_b,input wire [15:0] left,top,right,bottom,
 input wire [15:0] left_b,top_b,right_b,bottom_b,
 input wire [63:0] quad,quad_b,input wire [15:0] profile,profile_b,
 input wire [3:0] debug_reason,input wire [15:0] debug_cells,debug_count,
 input wire [31:0] debug_sides,input wire [7:0] debug_radial,
 output wire paint,output wire [23:0] color);
 localparam RX=WIDTH/4,RY=HEIGHT/4,RW=WIDTH/2,RH=HEIGHT/2;
 localparam CW=(RW+S-1)/S,CH=(RH+S-1)/S;
 wire [15:0] x,y;wire unused_sof,unused_eol;
 img_coords #(.WIDTH(WIDTH),.HEIGHT(HEIGHT)) coords(.clk(clk),.rst_n(rst_n),
  .de(ctl[0]),.vs(ctl[2]),.x(x),.y(y),.sof(unused_sof),.eol(unused_eol));
 reg frame_started;
 always @(posedge clk)begin
  if(!rst_n)frame_started<=0;
  else if(ctl[2])frame_started<=0;
  else if(ctl[0])frame_started<=1;
 end
 wire [15:0] gx=(x-RX)/S,gy=(y-RY)/S;
 wire [2:0] shapes[0:1];wire [15:0] ls[0:1],ts[0:1],rs[0:1],bs[0:1],profiles[0:1];
 wire [63:0] quads[0:1];
 assign shapes[0]=shape;assign shapes[1]=shape_b;
 assign ls[0]=left;assign ls[1]=left_b;assign ts[0]=top;assign ts[1]=top_b;
 assign rs[0]=right;assign rs[1]=right_b;assign bs[0]=bottom;assign bs[1]=bottom_b;
 assign profiles[0]=profile;assign profiles[1]=profile_b;
 assign quads[0]=quad;assign quads[1]=quad_b;
 wire [1:0] recolor,complete;
 genvar t,k;
 generate for(t=0;t<2;t=t+1)begin:target
  wire inside_box=x>=ls[t] && x<=rs[t] && y>=ts[t] && y<=bs[t];
  wire [7:0] curve_l=profiles[t][7:0],curve_r=profiles[t][15:8];
  wire [15:0] curve_band=(y<ts[t]+(bs[t]-ts[t])/8 || y+(bs[t]-ts[t])/8>bs[t])?16'd6:16'd2;
  wire curve=(shapes[t]==1 || shapes[t]==4) && inside_box && gy<CH && curve_l<=curve_r &&
   ((gx+curve_band>=curve_l && gx<=curve_l+curve_band) ||
    (gx+curve_band>=curve_r && gx<=curve_r+curve_band) || y<ts[t]+S || y+S>bs[t]);
  wire [3:0] near_line,thin_line;
  for(k=0;k<4;k=k+1)begin:side
   localparam J=(k+1)%4;
   wire [7:0] ax=quads[t][k*16+:8],ay=quads[t][k*16+8+:8];
   wire [7:0] bx=quads[t][J*16+:8],by=quads[t][J*16+8+:8];
   wire signed [9:0] dx=$signed({2'b0,bx})-$signed({2'b0,ax});
   wire signed [9:0] dy=$signed({2'b0,by})-$signed({2'b0,ay});
   // E(x,y)=dx*(y-y0)-dy*(x-x0). Initialize once at the frame's
   // first blanking, then walk one addition per pixel / per line.
   // The value BEFORE each posedge belongs to that same current x,y;
   // neither video nor paint receives an extra pipeline delay.
   wire signed [12:0] vertex_x=RX+ax*S+S/2,vertex_y=RY+ay*S+S/2;
   wire signed [27:0] origin=dy*vertex_x-dx*vertex_y;
   reg signed [27:0] distance,row_origin;
   always @(posedge clk)begin
    if(!rst_n)begin distance<=0;row_origin<=0;end
    else if(shapes[t]!=2 && shapes[t]!=3)begin distance<=origin;row_origin<=origin;end
    else if(ctl[2] || (!ctl[0] && y==0 && !frame_started))begin distance<=origin;row_origin<=origin;end
    else if(ctl[0])begin
     distance<=distance-dy;
     if(x==WIDTH-1)row_origin<=row_origin+dx;
    end else distance<=row_origin;
   end
   wire [27:0] ad=distance<0?-distance:distance;
   wire [9:0] nx=dx<0?-dx:dx,ny=dy<0?-dy:dy;
   wire [10:0] norm=nx+ny;
   wire span=x+S>=RX+(ax<bx?ax:bx)*S && x<=RX+(ax>bx?ax:bx)*S+2*S &&
    y+S>=RY+(ay<by?ay:by)*S && y<=RY+(ay>by?ay:by)*S+2*S;
   assign near_line[k]=span && ad<=norm*2*S;
   assign thin_line[k]=span && ad<=(norm>>1);
  end
  assign recolor[t]=edge_pixel && (curve || ((shapes[t]==2 || shapes[t]==3) && inside_box && |near_line));
  assign complete[t]=(shapes[t]==2 || shapes[t]==3) && inside_box && |thin_line && !edge_pixel && x[2]==y[2];
 end endgenerate
 wire in_roi=x>=RX && x<RX+RW && y>=RY && y<RY+RH;
 wire guide=in_roi && (((x==RX || x==RX+RW-1) && (y<RY+12 || y>=RY+RH-12)) ||
  ((y==RY || y==RY+RH-1) && (x<RX+12 || x>=RX+RW-12)));
 function [55:0] name(input [2:0] id);begin
  case(id)1:name="CIRCLE ";2:name="SQUARE ";3:name="RECT   ";4:name="ELLIPSE";default:name="NONE   ";endcase
 end endfunction
 function [7:0] hx(input [3:0] n);begin hx=n<10?8'd48+n:8'd55+n;end endfunction
 function [15:0] h2(input [7:0] n);begin h2={hx(n[7:4]),hx(n[3:0])};end endfunction
 function [31:0] h4(input [15:0] n);begin h4={h2(n[15:8]),h2(n[7:0])};end endfunction
 wire [1:0] total={1'b0,shape!=0}+{1'b0,shape_b!=0};
 wire [15:0] tx=x-16,ty=y-56;
 wire [1:0] text_row=ty<18?0:(ty<36?1:(ty<54?2:3));
 wire [15:0] text_y=ty<18?ty:(ty<36?ty-18:(ty<54?ty-36:ty-54));
 reg [255:0] line_text;
 always @*begin
  case(text_row)
   0:line_text={"G3 N:",hx({2'b0,total})," A:",name(shape)," B:",name(shape_b),"      "};
   1:line_text={"E:",h4(debug_cells)," N:",h4(debug_count)," REASON:",hx(debug_reason),"          "};
   2:line_text={"A W:",h4(shape!=0?right-left+1:16'd0)," H:",h4(shape!=0?bottom-top+1:16'd0)," PX HEX          "};
   3:line_text={"B W:",h4(shape_b!=0?right_b-left_b+1:16'd0)," H:",h4(shape_b!=0?bottom_b-top_b+1:16'd0)," PX HEX          "};
  endcase
 end
 reg [7:0] letter;
 always @*begin letter=32;if(tx<512)letter=line_text[255-tx[8:4]*8-:8];end
    function [34:0] font5(input [7:0] c);
        begin case(c)
            8'h20:font5=35'h000000000;
            8'h41:font5=35'h3a31fc631;
            8'h42:font5=35'h7a31f463e;
            8'h43:font5=35'h3e108420f;
            8'h44:font5=35'h7a318c63e;
            8'h45:font5=35'h7e10f421f;
            8'h46:font5=35'h7e10f4210;
            8'h47:font5=35'h3e10bc62f;
            8'h48:font5=35'h4631fc631;
            8'h49:font5=35'h7c842109f;
            8'h4a:font5=35'h1c4214a4c;
            8'h4b:font5=35'h4654c5251;
            8'h4c:font5=35'h42108421f;
            8'h4d:font5=35'h4775ac631;
            8'h4e:font5=35'h47359c631;
            8'h4f:font5=35'h3a318c62e;
            8'h50:font5=35'h7a31f4210;
            8'h51:font5=35'h3a318d64d;
            8'h52:font5=35'h7a31f5251;
            8'h53:font5=35'h3e107043e;
            8'h54:font5=35'h7c8421084;
            8'h55:font5=35'h46318c62e;
            8'h56:font5=35'h46318c544;
            8'h57:font5=35'h4631ad6aa;
            8'h58:font5=35'h462a22a31;
            8'h59:font5=35'h462a21084;
            8'h5a:font5=35'h7c222221f;
            8'h30:font5=35'h3a75ae62e;
            8'h31:font5=35'h11842108e;
            8'h32:font5=35'h3a211111f;
            8'h33:font5=35'h78217043e;
            8'h34:font5=35'h08ca97c42;
            8'h35:font5=35'h7e10f043e;
            8'h36:font5=35'h3a10f462e;
            8'h37:font5=35'h7c2222108;
            8'h38:font5=35'h3a317462e;
            8'h39:font5=35'h3a317842e;
            8'h3a:font5=35'h008401080;
            8'h2e:font5=35'h0000000c6;
            8'h2f:font5=35'h042222210;
            8'h2b:font5=35'h0084f9080;
            8'h2d:font5=35'h0000f8000;
            8'h3d:font5=35'h001f07c00;
            8'h28:font5=35'h088842082;
            8'h29:font5=35'h208210888;
            default:font5=0;
        endcase end
    endfunction


 wire [34:0] glyph=font5(letter);
 wire text_on=x>=16 && tx<512 && ty<72 && text_y<14 && tx[3:0]<10 &&
  glyph[34-((text_y>>1)*5+(tx[3:0]>>1))];
 assign paint=ctl[0] && (text_on || guide || |recolor || |complete);
 assign color=text_on?(total!=0?24'h20ff40:24'hb0b0b0):guide?24'h606060:(|recolor)?24'h20ff40:24'hffb020;
endmodule
`default_nettype wire
