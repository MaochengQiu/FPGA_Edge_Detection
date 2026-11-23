`timescale 1ns/1ps
module tb_g3_faults;
 reg clk=0,rst_n=0,edge_pixel=0;reg [3:0] ctl=0;always #5 clk=~clk;
 wire [2:0] shape,shape_b;wire [15:0] left,top,right,bottom,left_b,top_b,right_b,bottom_b;
 wire [3:0] reason;
 img_geometry #(.WIDTH(512),.HEIGHT(384)) dut(.clk(clk),.rst_n(rst_n),.ctl(ctl),.edge_pixel(edge_pixel),
 .shape(shape),.shape_b(shape_b),.left(left),.top(top),.right(right),.bottom(bottom),
 .left_b(left_b),.top_b(top_b),.right_b(right_b),.bottom_b(bottom_b),.debug_reason(reason));
 wire [2:0] budget_shape,budget_shape_b;wire [3:0] budget_reason;
 img_geometry #(.WIDTH(512),.HEIGHT(384),.PROCESS_BUDGET(128)) limited(.clk(clk),.rst_n(rst_n),.ctl(ctl),.edge_pixel(edge_pixel),
 .shape(budget_shape),.shape_b(budget_shape_b),.debug_reason(budget_reason));
 integer x,y,i,completed_shape,slot;
 task commit;begin @(negedge clk);ctl=4;edge_pixel=0;@(posedge clk);#2;end endtask
 task roi_frame;begin
  @(negedge clk);ctl=0;
  for(y=0;y<288;y=y+1)for(x=0;x<640;x=x+1)begin
   @(negedge clk);ctl=0;ctl[0]=x<512;
   edge_pixel=ctl[0] && (((x==156 || x==223)&&y>=120&&y<=187)||((y==120 || y==187)&&x>=156&&x<=223)||
    ((x==276 || x==351)&&y>=184&&y<=259)||((y==184 || y==259)&&x>=276&&x<=351));
  end
  @(negedge clk);ctl=0;edge_pixel=0;
 end endtask
 task reset_now;begin
  @(negedge clk);rst_n=0;repeat(4)@(negedge clk);@(posedge clk);#2;
  if({shape,shape_b,left,top,right,bottom,left_b,top_b,right_b,bottom_b}!==0)$fatal(1,"reset stale target");
  @(negedge clk);rst_n=1;commit();
 end endtask
 initial begin
  repeat(5)@(negedge clk);rst_n=1;
  roi_frame();repeat(50000)@(negedge clk);
  if(dut.frame_synced || shape || shape_b)$fatal(1,"accepted pixels before first VS");
  commit();if(shape || shape_b || reason!=1)$fatal(1,"startup commit");
  $display("G3 FAULT PASS first VS arming");
  roi_frame();wait(dut.state==24);commit();
  if(shape || shape_b || reason!=7)$fatal(1,"partial first profile published");
  $display("G3 FAULT PASS first profile interrupted");
  roi_frame();wait(dut.chosen_shape!=0);wait(dut.state==24);commit();
  if((shape!=0)+(shape_b!=0)!=1 || reason!=7)$fatal(1,"completed target lost or partial second published %0d %0d",shape,shape_b);
  $display("G3 FAULT PASS preserve completed first target, reject incomplete second");
  roi_frame();repeat(50000)@(negedge clk);commit();
  if(shape!=2 || shape_b!=2)$fatal(1,"two-target recovery");
  if(budget_shape || budget_shape_b || budget_reason!=7)$fatal(1,"watchdog did not reject");
  $display("G3 FAULT PASS two-target recovery and budget watchdog");
  roi_frame();wait(dut.state==5);reset_now();
  if(shape || shape_b)$fatal(1,"post-reset republished");
  roi_frame();repeat(50000)@(negedge clk);commit();
  if(shape!=2 || shape_b!=2)$fatal(1,"reset recovery");
  $display("G3 FAULT PASS reset during search and next-frame recovery");
  $display("G3 FAULTS PASS");$finish;
 end
 initial begin #4000000000;$fatal(1,"fault test watchdog");end
endmodule
