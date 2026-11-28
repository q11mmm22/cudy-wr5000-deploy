#!/usr/bin/env python3
"""Run the actual preinit function with fixture sysfs and a mocked ubimkvol."""
import json
import os
import re
import subprocess
import tempfile
from pathlib import Path

kit=Path(__file__).resolve().parents[1]
source=kit/'overlay/target/linux/mediatek/filogic/base-files/lib/preinit/76_wr5000_overlay'
results=[]
for name,board,cmdline,free,existing,ubi,tool_fail,expected,count in [
 ('create on first boot','cudy,wr5000-v1',True,156,False,'ubi',False,0,1),
 ('keep existing overlay','cudy,wr5000-v1',True,0,True,'ubi',False,0,0),
 ('skip another board','other,board',True,156,False,'ubi',False,0,0),
 ('skip another overlay choice','cudy,wr5000-v1',False,156,False,'ubi',False,0,0),
 ('reject insufficient space','cudy,wr5000-v1',True,63,False,'ubi',False,1,0),
 ('reject wrong MTD','cudy,wr5000-v1',True,156,False,'Factory',False,1,0),
 ('propagate UBI creation error','cudy,wr5000-v1',True,156,False,'ubi',True,1,1),
]:
 with tempfile.TemporaryDirectory() as td:
  root=Path(td)
  def put(path,data):
   q=root/path;q.parent.mkdir(parents=True,exist_ok=True);q.write_text(str(data)+'\n')
  for p,v in {'sys/class/ubi/ubi0/mtd_num':5,'sys/class/mtd/mtd5/name':ubi,
              'sys/class/ubi/ubi0/avail_eraseblocks':free,'sys/class/ubi/ubi0/eraseblock_size':126976,
              'proc/cmdline':'fstools_overlay_name=owrt_data' if cmdline else ''}.items():put(p,v)
  if existing:put('sys/class/ubi/ubi0_6/name','owrt_data')
  s=re.sub(r'/(sys|proc|dev)/',lambda m:str(root)+m.group(),source.read_text())
  s+='\nboard_name() { echo "$BOARD"; }\nboot_hook_add() { :; }\n'
  # Hook registration runs at load time, so define it before the source too.
  s='boot_hook_add() { :; }\n'+s
  s+='ubimkvol() { echo "$*" >> "$EVENTS"; [ "$TOOL_FAIL" = 0 ]; }\nwr5000_overlay_prepare\n'
  env=dict(os.environ,BOARD=board,EVENTS=str(root/'events'),TOOL_FAIL='1' if tool_fail else '0')
  result=subprocess.run(['bash','-c',s],env=env,capture_output=True,text=True)
  assert result.returncode==expected,(name,result.stderr,result.stdout)
  events=(root/'events').read_text().splitlines() if (root/'events').exists() else []
  assert len(events)==count,(name,events)
  if events:assert events[0].endswith('-N owrt_data -s 8126464'),events
  results.append({'case':name,'pass':True})
print(json.dumps({'scope':'real preinit shell function, mocked UBI tool; not hardware','results':results},indent=2))
