`timescale 1ns/1ps
module tb_g3_overlay;
 reg clk=0,rst_n=0;always #5 clk=~clk;
 reg [3:0] ctl=0;reg edge_pixel=0;reg [2:0] shape=3,shape_b=4;
 wire paint;wire [23:0] color;
 // (140,128),(220,140),(236,216),(156,204), quantized to ROI cells.
 localparam [63:0] Q={8'd27,8'd7,8'd30,8'd27,8'd11,8'd23,8'd8,8'd3};
 img_geometry_overlay #(.WIDTH(512),.HEIGHT(384)) dut(.clk(clk),.rst_n(rst_n),.ctl(ctl),.edge_pixel(edge_pixel),
  .shape(shape),.left(16'd140),.top(16'd128),.right(16'd239),.bottom(16'd219),.quad(Q),.profile(16'hffff),
  .shape_b(shape_b),.left_b(16'd292),.top_b(16'd164),.right_b(16'd351),.bottom_b(16'd219),.quad_b(64'd0),.profile_b({8'd55,8'd41}),
  .debug_reason(4'd0),.debug_cells(16'd100),.debug_count(16'd80),.debug_sides(32'd0),.debug_radial(8'd0),.paint(paint),.color(color));
 integer x,y,f,green_a=0,green_b=0,amber=0;
 integer analytic;
 initial begin
  repeat(4)@(negedge clk);rst_n=1;
  for(f=0;f<3;f=f+1)begin
   @(negedge clk);ctl=4;@(negedge clk);ctl=0;
   if(f==1)begin shape=0;shape_b=4;end
   if(f==2)begin shape=0;shape_b=0;end
   for(y=0;y<384;y=y+1)for(x=0;x<640;x=x+1)begin
    @(negedge clk);ctl=0;ctl[0]=x<512;
    edge_pixel=(x==148&&y==164)||(x==292&&y==192)||(x==320&&y==192)||(x==140&&y==176);
    #1;
    analytic=20*(y-130)-3*(x-142);
    if(ctl[0] && shape==3 && dut.target[0].side[0].distance!==analytic)
     $fatal(1,"line recurrence phase x%0d y%0d got%0d analytic%0d",x,y,dut.target[0].side[0].distance,analytic);
    analytic=-4*(y-206)+19*(x-158);
    if(ctl[0] && shape==3 && dut.target[0].side[3].distance!==analytic)
     $fatal(1,"negative slope recurrence phase x%0d y%0d got%0d analytic%0d",x,y,dut.target[0].side[3].distance,analytic);
    if(!ctl[0] && paint)$fatal(1,"overlay paints blanking");
    if(f==0 && x==148&&y==164)begin if(!paint || color!=24'h20ff40)$fatal(1,"slanted real edge not green");green_a=green_a+1;end
    if(f<2 && x==292&&y==192)begin if(!paint || color!=24'h20ff40)$fatal(1,"second target not green");green_b=green_b+1;end
    if(y>128 && ((x==320&&y==192)||(x==140&&y==176)) && paint)$fatal(1,"unrelated interior or axis box painted");
    if(f==2 && y>128 && x>128&&x<383&&y<287&&paint)$fatal(1,"NONE has false contour");
    if(f==0 && y>128 && paint && color==24'hffb020)amber=amber+1;
   end
  end
  if(green_a!=1 || green_b!=2 || amber<10)$fatal(1,"overlay coverage %0d %0d %0d",green_a,green_b,amber);
  $display("G3 OVERLAY PASS real tilted/second contour green, amber completion, no axis box, NONE clean, blanking clean");$finish;
 end
endmodule
