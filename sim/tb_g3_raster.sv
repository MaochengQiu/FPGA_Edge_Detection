`timescale 1ns/1ps
module tb_g3_raster #(parameter WIDTH=512,HEIGHT=384,DATA_DIR="../g3_cases",
 HTOTAL=(WIDTH==1920?2200:640),VTOTAL=(HEIGHT==1080?1125:HEIGHT),CASE_START=0,CASE_END=9999);
 reg clk=0,rst_n=0,edge_pixel=0;reg [3:0] ctl=0;always #5 clk=~clk;
 wire [2:0] shape,shape_b;wire [15:0] left,top,right,bottom,left_b,top_b,right_b,bottom_b;
 wire [63:0] quad,quad_b;wire [3:0] reason;
 wire [15:0] profile,profile_b;
 img_geometry #(.WIDTH(WIDTH),.HEIGHT(HEIGHT)) dut(.clk(clk),.rst_n(rst_n),.edge_pixel(edge_pixel),.ctl(ctl),
 .shape(shape),.left(left),.top(top),.right(right),.bottom(bottom),
 .shape_b(shape_b),.left_b(left_b),.top_b(top_b),.right_b(right_b),.bottom_b(bottom_b),
 .quad(quad),.quad_b(quad_b),.profile(profile),.profile_b(profile_b),.debug_reason(reason));
 reg [265:0] held;reg previous_vs=0,monitor=0;
 always @(posedge clk)begin #1;
  if(rst_n && monitor && !(ctl[2] && !previous_vs) &&
    {shape,left,top,right,bottom,shape_b,left_b,top_b,right_b,bottom_b,quad,quad_b,reason}!==held)
    $fatal(1,"G3 result changed mid-frame");
  held={shape,left,top,right,bottom,shape_b,left_b,top_b,right_b,bottom_b,quad,quad_b,reason};previous_vs=ctl[2];
 end
 reg [31:0] pixels[0:599999];integer fd,rc,n,wanted,es[0:1],el[0:1],et[0:1],er[0:1],eb[0:1];
 integer x,y,pointer,address,frames=0,failures=0,i,j,got,matched,ordinal=0;reg good;
 reg [1023:0] case_name,pixel_file;reg [2047:0] list_file,full_path;
 function integer ad(input integer a,b);ad=a>b?a-b:b-a;endfunction
 task commit;begin @(negedge clk);ctl=4;edge_pixel=0;@(posedge clk);#2;end endtask
 initial begin
  $sformat(list_file,"%0s/cases_%0d.txt",DATA_DIR,WIDTH);fd=$fopen(list_file,"r");if(!fd)$fatal(1,"no manifest");
  repeat(5)@(negedge clk);rst_n=1;commit();monitor=1;
  while(!$feof(fd))begin
   rc=$fscanf(fd,"%s %s %d %d %d %d %d %d %d %d %d %d %d %d\n",case_name,pixel_file,n,wanted,
    es[0],el[0],et[0],er[0],eb[0],es[1],el[1],et[1],er[1],eb[1]);
   if(rc!=14)$fatal(1,"bad manifest %0d",rc);
   if(ordinal>=CASE_START && ordinal<=CASE_END)begin
    $sformat(full_path,"%0s/%0s",DATA_DIR,pixel_file);if(n>0)$readmemh(full_path,pixels,0,n-1);
    pointer=0;@(negedge clk);ctl=0;
    for(y=0;y<VTOTAL;y=y+1)for(x=0;x<HTOTAL;x=x+1)begin
     @(negedge clk);ctl=0;ctl[0]=x<WIDTH && y<HEIGHT;ctl[1]=x==WIDTH+8;edge_pixel=0;
     if(ctl[0])begin address=y*WIDTH+x;if(pointer<n && pixels[pointer]==address)begin edge_pixel=1;pointer=pointer+1;end end
    end
    if(pointer!=n)$fatal(1,"stimulus incomplete");
    $display("G3 BUDGET case=%0s cycles=%0d ready=%0d pending=%0d",case_name,dut.work_cycles,dut.ready,dut.pending);
    commit();frames=frames+1;got=(shape!=0)+(shape_b!=0);good=got==wanted;
    if(shape==0 && {left,top,right,bottom}!==0)good=0;
    if(shape_b==0 && {left_b,top_b,right_b,bottom_b}!==0)good=0;
    for(i=0;i<wanted;i=i+1)begin
     matched=0;
     if(shape==es[i] && ad(left,el[i])<=3 && ad(top,et[i])<=3 && ad(right,er[i])<=3 && ad(bottom,eb[i])<=3)matched=matched+1;
     if(shape_b==es[i] && ad(left_b,el[i])<=3 && ad(top_b,et[i])<=3 && ad(right_b,er[i])<=3 && ad(bottom_b,eb[i])<=3)matched=matched+1;
     if(matched!=1)good=0;
    end
    if(!good)begin failures=failures+1;$display("G3 MISMATCH case=%0s wanted=%0d expected=%0d,%0d got=%0d,%0d A=%0d,%0d,%0d,%0d B=%0d,%0d,%0d,%0d reason=%0d",case_name,wanted,es[0],es[1],shape,shape_b,left,top,right,bottom,left_b,top_b,right_b,bottom_b,reason);end
    else $display("G3 CASE PASS %0s count=%0d A=%0d B=%0d",case_name,got,shape,shape_b);
    repeat(3)@(negedge clk);
   end
   ordinal=ordinal+1;
  end
  if(failures)$fatal(1,"G3 raster failures=%0d frames=%0d",failures,frames);
  $display("G3 RASTER PASS frames=%0d width=%0d",frames,WIDTH);$finish;
 end
 initial begin #4000000000;$fatal(1,"watchdog");end
endmodule
