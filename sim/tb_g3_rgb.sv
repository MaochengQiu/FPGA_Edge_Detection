`timescale 1ns/1ps
// Real PRE2 -> Sobel -> NMS -> linking -> two-target detection and overlay.
module tb_g3_rgb;
 reg clk=0,rst=0,de=0,hs=0,vs=0;always #5 clk=~clk;
 reg [23:0] rgb=0;wire [23:0] out_rgb;wire od,oh,ov;
 img_pipeline #(.WIDTH(384),.HEIGHT(320),.HTOTAL(448),.NMS_ENABLE(1),.LINK_ENABLE(1),.QUALITY_FILTER_ENABLE(1),.G1_ENABLE(1)) dut(
 .clk(clk),.rst_n(rst),.in_rgb(rgb),.in_de(de),.in_hs(hs),.in_vs(vs),.cfg_preprocess(2'd2),.cfg_threshold(11'd50),.cfg_display(3'd7),.out_rgb(out_rgb),.out_de(od),.out_hs(oh),.out_vs(ov));
 integer green_a=0,green_b=0,amber=0;
 always @(posedge clk)if(rst && dut.mark && dut.g_geometry.overlay.y>=128)begin
  if(dut.final_edge && dut.ink==24'h20ff40)begin
   if(dut.g_geometry.overlay.x<192)green_a=green_a+1;else green_b=green_b+1;
  end
  if(dut.ink==24'hffb020)amber=amber+1;
 end
 integer f,x,y,xx,yy,dx,dy,expected_a,expected_b,actual_count;
 reg [7:0] gray;
 initial begin
  repeat(5)@(negedge clk);rst=1;
  for(f=0;f<8;f=f+1)begin
   for(y=0;y<340;y=y+1)for(x=0;x<448;x=x+1)begin
    @(negedge clk);de=y>=2&&y<322&&x<384;hs=x==388;vs=y==0;gray=200;xx=x;yy=y-2;
    case(f)
     0,1:begin dx=xx-148;dy=yy-150;if(dx*dx+dy*dy<=28*28 || (xx>=212&&xx<=271&&yy>=120&&yy<=179))gray=32;end
     2,3:begin
      // Convex slanted object: vertices (120,108),(248,124),(272,216),(140,228).
      if(128*(yy-108)-16*(xx-120)>=0 && 24*(yy-124)-92*(xx-248)>=0 &&
       -132*(yy-216)-12*(xx-272)>=0 && -20*(yy-228)+120*(xx-140)>=0)gray=32;
     end
     4:if(yy>=104&&yy<=216&&xx>=192-(yy-104)/2&&xx<=192+(yy-104)/2)gray=32;
     6:begin dx=xx-144;dy=yy-154;if(dx*dx+dy*dy<=28*28 || (xx>=208&&xx<=267&&yy>=124&&yy<=183))gray=32;end
    endcase
    rgb=de?{gray,gray,gray}:0;
   end
   case(f)0,5,6:begin expected_a=0;expected_b=0;end
    1,2,7:begin expected_a=1;expected_b=2;end
    3,4:begin expected_a=3;expected_b=0;end
   endcase
   if(!((dut.shape==expected_a && dut.shape_b==expected_b)||(dut.shape_b==expected_a && dut.shape==expected_b)))
    $fatal(1,"G3 RGB frame%0d got%0d,%0d expected%0d,%0d reason%0d",f,dut.shape,dut.shape_b,expected_a,expected_b,dut.geometry_reason);
   $display("G3 RGB FRAME PASS f%0d shapes%0d,%0d",f,dut.shape,dut.shape_b);
  end
  if(green_a<50 || green_b<50 || amber<4)$fatal(1,"G3 contour missing green=%0d,%0d amber=%0d",green_a,green_b,amber);
  $display("G3 RGB PASS two targets/tilted rect/triangle/blank/motion; previous-frame result, green=%0d,%0d amber=%0d",green_a,green_b,amber);$finish;
 end
 initial begin #4000000000;$fatal(1,"RGB watchdog");end
endmodule
