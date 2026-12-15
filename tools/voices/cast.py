"""Build dry, mono dialogue takes, never runtime synthesis or network speech."""
import sys, os, re, time, json, pathlib, hashlib
from pathlib import Path
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE/'vendor'))
import sherpa_onnx as sh
import soundfile as sf
import numpy as np
from scipy.signal import butter, sosfilt
ROOT=HERE.parents[1]
OUT=ROOT/'game'/'voices'
OUT.mkdir(parents=True,exist_ok=True)
src=ROOT/'game'/'street_lines.gd'
def engine(threads=3):
    os.chdir(HERE)
    folder='kokoro-multi-lang-v1_1/'
    k=sh.OfflineTtsKokoroModelConfig(model=folder+"model.onnx",voices=folder+"voices.bin",
        tokens=folder+"tokens.txt",
        lexicon=folder+'lexicon-us-en.txt,'+folder+'lexicon-zh.txt')
    model=sh.OfflineTtsModelConfig(kokoro=k,num_threads=threads,provider="cpu",debug=False)
    cfg=sh.OfflineTtsConfig(model=model,max_num_sentences=1)
    if not cfg.validate():raise ValueError(cfg)
    return sh.OfflineTts(cfg)
CAST=[66,12,89,31,74,48,98,27]
def path(text,vid):
    return OUT/('%d-%s.ogg'%(vid,hashlib.md5(text.encode('utf-8')).hexdigest()[:12]))
def generate(tts,text,vid):
    target=path(text,vid)
    if 'sample' not in sys.argv and target.is_file() and target.stat().st_size>2400:return
    line=text
    emotion=1.074 if text.endswith('！') else (.964 if '……' in text else 1.)
    spd=emotion*[1.426,1.346,1.435,1.412,1.38,1.401,1.296,1.311][CAST.index(vid)]
    a=tts.generate(line,sid=vid,speed=spd)
    rate=int(a.sample_rate)
    x=np.asarray(a.samples,dtype=np.float32)
    assert len(x)>rate*.32 and np.isfinite(x).all() and np.max(abs(x))>.001,(text,vid)
    x=sosfilt(butter(2,74,'highpass',fs=rate,output='sos'),x)
    ids=np.flatnonzero(abs(x)>.0065)
    x=x[max(0,int(ids[0]-.039*rate)):int(ids[-1]+.148*rate)]
    x=x*min(6.,.109/max(np.sqrt(np.mean(x**2)),.008))
    x=np.tanh(1.19*x)*.89
    n=min(len(x)//3,int(rate*.009))
    x[:n]*=np.linspace(0,1,n)
    x[-n:]*=np.linspace(1,0,n)
    tmp=target.with_suffix('.part')
    sf.write(tmp,x,rate,format='OGG',subtype='VORBIS',compression_level=.54)
    tmp.replace(target)
def lines():
    data=src.read_text(encoding='utf-8')
    text=data[data.index('const STARTERS'):]
    return list(dict.fromkeys(re.findall(r'"([^"\n]+[？！。])"',text)))
if __name__=='__main__':
    start=time.monotonic()
    speak=engine(int(os.environ.get("VOICE_THREADS","3")))
    texts=lines()
    print(len(texts),'original lines, voices',CAST,flush=True)
    plan=[(v,t) for t in texts for v in CAST] if 'sample' not in sys.argv else [(v,texts[0]) for v in CAST]
    for i,(v,t) in enumerate(plan):
        generate(speak,t,v)
        if i%20==0 or 'sample' in sys.argv:
            print(f'{i+1}/{len(plan)} {time.monotonic()-start:.1f}s voice {v}',path(t,v).name,t,flush=True)
    print('Finished',len(plan),time.monotonic()-start)
