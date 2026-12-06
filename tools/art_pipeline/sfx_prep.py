"""효과음 정리 (2026-12-06): 48kHz 모노 16bit, 앞뒤 무음 자르기, 최대 -1dB, 짧은 페이드.
split=True면 무음(-40dB, 0.3초)으로 나뉜 소리를 하나씩 잘라 번호를 붙인다."""
import subprocess, re, sys, os, json
def dur(f): return float(subprocess.check_output(['ffprobe','-v','error','-show_entries','format=duration','-of','csv=p=0',f]).decode())
def spans(f,th=-40,d=0.3):
    out=subprocess.run(['ffmpeg','-i',f,'-af',f'silencedetect=n={th}dB:d={d}','-f','null','-'],capture_output=True,text=True).stderr
    st=[float(x) for x in re.findall(r'silence_start: ([\d.]+)',out)]; en=[float(x) for x in re.findall(r'silence_end: ([\d.]+)',out)]
    D=dur(f); sil=list(zip(st,en+[D]*(len(st)-len(en))))
    res=[]; cur=0.0
    for a,b in sil:
        if a-cur>0.2: res.append((max(0,cur-0.05),min(D,a+0.05)))
        cur=b
    if D-cur>0.2: res.append((max(0,cur-0.05),D))
    return res
def render(f,out,ss=None,to=None,trim=True):
    tmp='/tmp/_p.wav'
    cmd=['ffmpeg','-v','error','-y']+(['-ss',str(ss),'-to',str(to)] if ss is not None else [])+['-i',f]
    af='aformat=channel_layouts=mono'
    if trim: af+=',silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse'
    subprocess.run(cmd+['-af',af,'-ar','48000',tmp],check=True)
    pk=float(re.search(r'max_volume: ([-\d.]+)',subprocess.run(['ffmpeg','-i',tmp,'-af','volumedetect','-f','null','-'],capture_output=True,text=True).stderr).group(1))
    D=dur(tmp)
    subprocess.run(['ffmpeg','-v','error','-y','-i',tmp,'-af',f'volume={-1-pk}dB,afade=t=in:d=0.01,afade=t=out:st={max(0,D-0.05)}:d=0.05','-ar','48000','-ac','1','-c:a','pcm_s16le',out],check=True)
    return D
