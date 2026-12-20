"""Raster RTL fixtures, including hard negatives and two-target frame commits."""
from pathlib import Path
import math,json,os,sys,hashlib,argparse
os.environ.setdefault('RTL_SIM','icarus_direct')
os.environ.setdefault('VVP',str(Path(os.environ.get('FPGA_ICARUS_ROOT', Path(__file__).resolve().parents[1]/'.local-tools/iverilog/app'))/'bin/vvp.exe'))
os.environ.setdefault('IVERILOG',str(Path(os.environ.get('FPGA_ICARUS_ROOT', Path(__file__).resolve().parents[1]/'.local-tools/iverilog/app'))/'bin/iverilog.exe'))
import run_tests as sim
from verify_g1r_cases import polygon,line
from record_g1r_inputs import snapshot
R=Path(__file__).resolve().parents[1];D=R/'sim/g3_cases';D.mkdir(exist_ok=True)
def oval(cx,cy,a,b):return {(round(cx+a*math.cos(i*math.tau/4096)),round(cy+b*math.sin(i*math.tau/4096))) for i in range(4096)}
def rect(l,t,r,b):return polygon([(l,t),(r,t),(r,b),(l,b)])
def run(w,h):
 rx,ry=w//4,h//4;cases=[];rows=[]
 def add(name,points,targets=()):
  points=set(points);expected=[]
  for shape,outline in targets:
   xx,yy=zip(*outline);box=[rx+(min(xx)-rx)//4*4,ry+(min(yy)-ry)//4*4,rx+((max(xx)-rx)//4+1)*4-1,ry+((max(yy)-ry)//4+1)*4-1]
   expected.append([shape,*box])
  name=f'{w}_{name}';f=D/(name+'.hex');f.write_text(''.join(f'{y*w+x:08x}\n' for x,y in sorted(points,key=lambda q:(q[1],q[0]))))
  values=[len(expected),*sum(expected,[]),*([0]*5*(2-len(expected)))]
  rows.append(f'{name} {f.name} {len(points)} '+ ' '.join(map(str,values))+'\n')
  cases.append(dict(name=name,expected=expected))
 if w==512:
  for k in range(4):
   a=oval(212+k,182+k,24,24);b=rect(280+k,150+k,351+k,221+k)
   add(f'circle_rect_phase{k}',a|b,[(1,a),(2,b)] if k==0 else [(1,a),(2,b)])
  for name,vertices in [
   ('parallelogram',[(172,140),(284,120),(320,236),(208,256)]),
   ('trapezoid',[(192,128),(300,144),(328,248),(164,232)]),
   ('perspective',[(168,136),(308,120),(324,224),(192,252)]),
   ('rotated20',[(200,120),(320,164),(292,252),(172,208)]),
   ('rotated_negative',[(172,164),(292,120),(324,208),(204,252)])]:
   p=polygon(vertices);add(name,p,[(3,p)])
  # Axis aligned prior capabilities, scaled strokes and model-independent negatives.
  for radius in [24,32,44,60]:
   p=oval(256,192,radius,radius);add(f'circle{radius}',p,[(1,p)])
  for a,b in [(60,28),(28,60),(60,40)]:
   p=oval(256,192,a,b);add(f'ellipse{a}_{b}',p,[(4,p)])
  for thick in [4,12,24]:
   outer=rect(176,128,335,255);p=outer|rect(176+thick,128+thick,335-thick,255-thick)
   add(f'thick_rect{thick}',p,[(3,outer)])
  p=rect(176,128,335,255);p={q for q in p if not(q[1]==128 and 244<=q[0]<256)}
  add('short_gap_rect',p,[(3,p)])
  a=rect(156,136,223,211);b=rect(276,148,351,223);add('two_rects',a|b,[(2,a),(2,b)])
  a=oval(200,180,24,24);b=oval(308,202,32,24);add('circle_ellipse',a|b,[(1,a),(4,b)])
  a=rect(144,120,207,183);b=rect(272,200,347,255);add('diagonal_two',a|b,[(2,a),(3,b)])
  # A smaller disconnected inside stroke must not become a second object.
  p=oval(256,192,60,60);add('double_circle',p|oval(256,192,48,48),[(1,p)])
  for k in range(3):
   a=oval(200+k*4,168+k*4,24,24);b=rect(276-k*4,204,347-k*4,259)
   add(f'move_two{k}',a|b,[(1,a),(3,b)])
  add('triangle',polygon([(256,120),(336,252),(176,252)]))
  add('open_U',{q for q in rect(176,128,335,255) if q[1]!=128})
  add('missing_long_side',{q for q in rect(176,128,335,255) if not(q[1]==128 and 200<=q[0]<308)})
  add('arc',{q for q in oval(256,192,60,40) if not(q[0]>256 and q[1]<192)})
  add('dense',{(x,y) for y in range(128,256) for x in range(176,304)})
  add('blank',set())
  # Third valid object: deterministic capacity limit, exactly two reported.
  a=rect(140,112,187,159);b=oval(260,152,24,24);c=rect(300,224,363,271)
  add('three_cap',a|b|c,[(1,b),(3,c)])
 else:
  a=oval(720,450,100,100);b=polygon([(1040,460),(1320,412),(1352,664),(1096,700)])
  add('circle_perspective',a|b,[(1,a),(3,b)])
  a=polygon([(560,348),(864,388),(832,648),(580,620)]);b=rect(1040,420,1359,651)
  add('two_large_rects',a|b,[(3,a),(3,b)])
  a=oval(720,480,120,80);b=oval(1192,584,100,100);add('ellipse_circle',a|b,[(4,a),(1,b)])
  add('blank',set())
 (D/f'cases_{w}.txt').write_text(''.join(rows))
 before=snapshot();sim.BUILD=R/f'sim/build_g3_{w}';sim.BUILD.mkdir(exist_ok=True)
 sim.RTL=[R/'rtl/edge/video/img_coords.sv',R/'rtl/edge/geometry/img_geometry.sv']
 sim.run('tb_g3_raster',dict(WIDTH=w,HEIGHT=h,DATA_DIR='"'+D.as_posix()+'"'))
 assert snapshot()==before
 (R/f'reports/g3_shapes_{w}.json').write_text(json.dumps(dict(status='PASS',cases=cases,inputs=before,board_tested=False),indent=2))
if __name__=='__main__':
 p=argparse.ArgumentParser();p.add_argument('--width',type=int,default=512);a=p.parse_args();run(a.width,1080 if a.width==1920 else 384)
