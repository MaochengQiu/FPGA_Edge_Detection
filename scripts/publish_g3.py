"""Release only final-source tested, constrained timing-clean firmware."""
from pathlib import Path
import json,hashlib,re,shutil
from record_g1r_inputs import snapshot
from finalize_g1r import timing
R=Path(__file__).resolve().parents[1];P=R/'reports'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def load(p):return json.loads(p.read_text(encoding='utf8'))
def main():
 now=snapshot();assert now==load(P/'g1r_build_inputs.json'),'build source mismatch'
 build=(P/'efinity_g3_compile.log').read_text(encoding='utf8')
 assert 'snapshot MATCH' in build
 for stage in ['map','interface','pnr','pgm']:assert re.search(r'\b'+stage+r'\s*:\s*PASS',build),stage
 integration=load(P/'g3_integration_manifest.json');assert integration['status']=='PASS' and integration['inputs']==now
 tests=[]
 # Direct raster simulations compile only detector+coordinates. Display-only
 # changes do not invalidate these dependency-scoped results.
 deps=['rtl/edge/geometry/img_geometry.sv','rtl/edge/video/img_coords.sv']
 for w in [512,1920]:
  row=load(P/f'g3_shapes_{w}.json');assert row['status']=='PASS'
  for n in deps:assert row['inputs']['source_sha256'][n]==sha(R/n)
  tests.append(dict(test='G3 raster',width=w,frames=len(row['cases']),dependencies=deps,status='PASS'))
  row=load(P/f'g2_shapes_{w}.json');assert row['status']=='PASS'
  prior_sources={n.replace('\\','/'):h for n,h in row['source'].items()}
  for n in deps:assert prior_sources[n]==sha(R/n)
  tests.append(dict(test='G2 prior capability regression',width=w,frames=len(row['cases']),dependencies=deps,status='PASS'))
 old=R.parents[1]/'V11_G2/ti60f225_oob';m=load(old/'reports/g2_release_manifest.json');changed=[]
 for n,h in m['inputs']['source_sha256'].items():
  assert sha(old/n)==h,('original G2 changed',n)
  if sha(R/n)!=h:changed.append(n)
 assert snapshot()['project_semantic_sha256']==m['inputs']['project_semantic_sha256']
 assert set(changed)=={'rtl/edge/geometry/img_geometry.sv','rtl/edge/geometry/img_geometry_overlay.sv','rtl/edge/top/img_pipeline.sv'}
 for a in m['artifacts']:assert sha(old/a['path'])==a['sha256']
 for name,manifest,field in [('V11_G1R','g1r_release_manifest.json','inputs'),('v11-gray-baseline','baseline_release_manifest.json',None)]:
  base=R.parents[1]/name/'ti60f225_oob';bm=load(base/'reports'/manifest)
  source=(bm[field] if field else bm)['source_sha256']
  for n,h in source.items():assert sha(base/n)==h,('original changed',name,n)
  for a in bm['artifacts']:
   p=Path(a['path']);p=p if p.is_absolute() else base/p;assert sha(p)==a['sha256']
 t=timing(R/'outflow/ti60f225_oob.timing.rpt')
 cdc=(R/'outflow/ti60f225_oob.cdc.rpt').read_text();assert 'No Synchronizer warnings to report.' in cdc
 warn=(R/'outflow/ti60f225_oob.warn.log').read_text();warn=warn.rsplit('Efinity Synthesis Started',1)[-1]
 assert not re.search(r'Mapping into logic memory block.*g_geometry',warn),'Geometry RAM inference failed'
 resources={};place=(R/'outflow/ti60f225_oob.place.rpt').read_text()
 for name in ['XLRs','Memory Blocks','DSP Blocks']:
  match=re.search(r'^'+name+r':\s*(\d+) / (\d+) \(([^)]+)\)',place,re.M);assert match
  resources[name]=dict(used=int(match[1]),total=int(match[2]),percent=match[3]);assert int(match[1])<=int(match[2])
 for ext in ['timing.rpt','place.rpt','hier_util.rpt','map.rpt','cdc.rpt','log']:shutil.copy2(R/f'outflow/ti60f225_oob.{ext}',P/f'g3_{ext}')
 (P/'g3_warn_final.log').write_text(warn,encoding='utf8')
 artifacts=[]
 for ext in ['bit','hex']:
  src=R/f'outflow/ti60f225_oob.{ext}';dst=R/f'programming/ti60f225_oob_V11_G3.{ext}'
  assert src.stat().st_size>0
  assert not dst.exists() or sha(dst)==sha(src),'Refuse overwrite of different published firmware'
  shutil.copy2(src,dst);artifacts.append(dict(path=dst.relative_to(R).as_posix(),sha256=sha(dst),bytes=dst.stat().st_size))
 cycles=[int(x) for x in re.findall(r'cycles=(\d+)',(R/'sim/build_g3_1920/tb_g3_raster_run.log').read_text())]
 assert cycles and max(cycles)<=400000
 record=dict(revision='V11-G3',status='OFFLINE_AND_BUILD_PASS_AWAITING_BOARD',board_tested=False,
  inputs=now,resources=resources,timing=t,changed=changed,originals_preserved=True,geometry_tests=tests,
  integration=integration['tests'],hd_max_processing_cycles=max(cycles),artifacts=artifacts,
  limitations=['central ROI','two disjoint bounding boxes','bounded 8 candidates/2048 cells/400000 clocks',
   'approximately one frame lag','four-sided RECT is an application assumption, not proven physical rectangle',
   'extreme perspective/rotation/connected clutter not guaranteed'])
 (P/'g3_release_manifest.json').write_text(json.dumps(record,ensure_ascii=False,indent=2),encoding='utf8')
 lines=['# V11-G3 实际验证记录','','最终 RTL 测试、Efinity 编译与原约束下的 setup/hold 检查通过；没有上板验收结论。',
  '','## 本轮功能','','最多两个分离目标；正视圆/方形/矩形、轴向椭圆，以及一定旋转/透视下的四边形 RECT 候选。',
  '四个方向极值角点建模，每边至少80%投影支持、最大连续缺口不超过边长约20%（最低容许2格），四个转角凸性和整体80%点支持验证。',
  '这不是通用最小二乘轮廓拟合；不能从图像证明物体三维矩形性质。斜视分支不判正方形。',
  '真实边缘绿色、拟合缺口琥珀虚线，NONE 不绘制目标。两结果/轮廓在帧边界提交，完整复制后才发布。',
  '','## 实际离线测试','','| 测试 | 分辨率 | 帧数 | 结果 |','|---|---:|---:|---|']
 for row in tests:lines.append(f'| {row["test"]} | {row["width"]} | {row["frames"]} | PASS |')
 lines+=['','G3 512组包含平行四边形、梯形、透视、正负倾斜、双圆/矩形/椭圆组合、移动、粗正视描边、短缺口和三目标限额；三角形、开口U、长缺边、残弧、密集和空白反例。',
  '1920组使用1920×1080/2200×1125实际栅格，包含圆+斜四边形、两个大矩形、椭圆+圆及空白。',
  f'G3 HD组实测最大处理周期 {max(cycles)}，内部预算400000拍；不是任意场景都完成的保证。',
  '8帧真实 RGB→PRE2→Sobel→NMS→连接→双目标/斜视识别集成通过，验证约一帧滞后、移动后的分类和两侧真实边缘着色。',
  '独立叠加验证：斜边绿色、第二目标绿色、琥珀虚线、无多余轴向框、内部边缘不涂色、NONE与消隐不误绘。',
  '异常验证：首VS前不接受帧、首/次目标profile复制中途遇VS、已完成目标保留、未完成目标拒绝、预算看门狗、搜索中复位及恢复。',
  '7组原视频/控制/异常恢复回归，包含8模式×4PRE、1920宽分屏/银行缓存、逐周期RGB/DE/HS/VS/debug/SOF；关闭几何支路与工程接口/元数据检查。',
  '直接边缘测试只依赖geometry+coords；其报告保存运行时全工程快照，发布检查实际编译依赖，显示分支优化未改动这两个依赖。',
  '','## 最终布局资源与时序','','| 项目 | 使用 |','|---|---:|']
 for name,v in resources.items():lines.append(f'| {name} | {v["used"]}/{v["total"]} ({v["percent"]}) |')
 lines+=['',f'最小 setup +{t["min_setup_ns"]:.3f}ns；最小 hold +{t["min_hold_ns"]:.3f}ns；HDMI像素域 setup +{t["hdmi_setup_ns"]:.3f}ns。',
  'map/interface/pnr/pgm均PASS，CDC无synchronizer警告。没有删除/放宽时序约束；中间构建即使生成bit，只要STA有负余量就不发布。',
  '已逐项校验G2、G1R和灰度基准的原源码及固件；本轮仅三个RTL改动。',
  '','## 交付边界','','仍限制中央ROI、分离目标包围框，约一帧滞后/4像素量化；无稳定追踪ID。目标接触、强透视、极粗斜描边、一般旋转椭圆和复杂粘连纹理不保证。',
  '没有真实相机帧回放、实物准确率、长时间运行或上板验收结论。详见 START_HERE_G3.md、CHANGELOG_G3.md 和 g3_release_manifest.json。']
 (P/'V11_G3_VALIDATION.md').write_text('\n'.join(lines)+'\n',encoding='utf8')
 print(json.dumps(dict(resources=resources,timing=t,artifacts=artifacts),indent=2));print('G3 RELEASE PASS')
if __name__=='__main__':main()
