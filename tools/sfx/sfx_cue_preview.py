"""data/sfx_cues.json 의 역마차 신호를 미리듣기 mp3로 만든다 (2026-12-06).
사용: python3 tools/sfx/sfx_cue_preview.py coach_depart|coach_arrive [출력.mp3]"""
import json, sys, subprocess, os
R=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
C=json.load(open(f'{R}/data/sfx_cues.json')); B=f"{R}/{C['base_dir']}"
cue=sys.argv[1]; out=sys.argv[2] if len(sys.argv)>2 else f'{cue}_preview.mp3'; c=C['cues'][cue]
ins=[];fl=[]
def add(path,start,length,fi=0,fo_at=None,fo=0,vol=0):
    i=ins.count('-i'); ins.extend(['-stream_loop','-1','-i',f'{B}/{path}'])
    f=f'[{i}]atrim=0:{length}'
    if fi: f+=f',afade=t=in:d={fi}'
    if fo_at is not None: f+=f',afade=t=out:st={fo_at}:d={fo}'
    if vol: f+=f',volume={vol}dB'
    ms=int(start*1000); f+=f',adelay={ms}|{ms}[s{i}]'; fl.append((f,f's{i}'))
if cue=='coach_depart':
    T=8.0
    for s in c['steps']:
        L=T-s['at'] if s.get('loop') else 3
        add(s['sfx'],s['at'],L,s.get('fade_in',0),(L-1.5) if s.get('loop') else None,1.5,s.get('volume_db',0))
elif cue=='coach_arrive':
    stop=5.0; d={o['sfx']:o for o in c['on_stop']}
    for s in c['steps']:
        o=d[s['sfx']]; L=stop+o['stop_after']+o['fade_out']
        add(s['sfx'],0,L,s.get('fade_in',0),stop+o['stop_after'],o['fade_out'],s.get('volume_db',0))
    t=[o for o in c['on_stop'] if 'play_after' in o][0]
    i=ins.count('-i'); ins.extend(['-i',f"{B}/{t['sfx']}"])
    ms=int((stop+t['play_after'])*1000); fl.append((f'[{i}]adelay={ms}|{ms}[s{i}]',f's{i}'))
fc=';'.join(f for f,_ in fl)+';'+''.join(f'[{n}]' for _,n in fl)+f'amix=inputs={len(fl)}:normalize=0[m]'
subprocess.run(['ffmpeg','-v','error','-y']+ins+['-filter_complex',fc,'-map','[m]','-b:a','128k',out],check=True); print(out)
