"""Final-source video, geometry fail-safe and project regression."""
from pathlib import Path
import json,os,subprocess,sys
from record_g1r_inputs import snapshot
R=Path(__file__).resolve().parents[1]
def main():
 before=snapshot();steps=[]
 os.environ.setdefault('RTL_SIM','icarus_direct');os.environ.setdefault('IVERILOG',str(Path(os.environ.get('FPGA_ICARUS_ROOT', Path(__file__).resolve().parents[1]/'.local-tools/iverilog/app'))/'bin/iverilog.exe'))
 os.environ.setdefault('VVP',str(Path(os.environ.get('FPGA_ICARUS_ROOT', Path(__file__).resolve().parents[1]/'.local-tools/iverilog/app'))/'bin/vvp.exe'));os.environ['PYTHONUTF8']='1'
 for name,script,args in [
  ('rgb_overlay_faults','run_tests.py',['tb_g3_rgb','tb_g3_overlay','tb_g3_faults']),
  ('video_core','verify_g1_core.py',[]),('disabled','verify_g1_disabled.py',[]),
  ('structure','check_project.py',[]),('metadata','test_project_structure.py',[])]:
  log=R/f'reports/g3_{name}.log'
  with log.open('w',encoding='utf8') as f:c=subprocess.run([sys.executable,str(R/'scripts'/script),*args],cwd=R,stdout=f,stderr=subprocess.STDOUT)
  steps.append(dict(name=name,script=script,args=args,log=log.relative_to(R).as_posix(),exit_code=c.returncode))
  if c.returncode:print(log.read_text());raise RuntimeError(name+' failed')
  print('G3 integration PASS '+name,flush=True)
 assert snapshot()==before,'Source changed during final regression'
 (R/'reports/g3_integration_manifest.json').write_text(json.dumps(dict(status='PASS',inputs=before,tests=steps,board_tested=False),indent=2))
 print('G3 FINAL INTEGRATION PASS')
if __name__=='__main__':main()
