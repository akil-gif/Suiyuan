"""Original impact and drawer cues. This does not import or change any voice."""
from pathlib import Path
import subprocess
import numpy as np
from scipy import signal
D=Path(__file__).resolve().parents[2]/'game'/'art'/'foley'
D.mkdir(exist_ok=True)
rate=44100

def cue(seed,slide):
    r=np.random.default_rng(seed)
    a=np.zeros(int(rate*(.65 if slide else 1.76)))
    def strike(t,g,f,tail,crackle):
        m=int(t*rate)
        s=a[m:m+int(rate*tail*6)]
        u=np.arange(len(s))/rate
        y=signal.sosfilt(signal.butter(2,[max(f*.71,40),min(19600,f*2.98)],btype='bandpass',fs=rate,output='sos'),r.normal(size=len(s)))
        env=g*(1.-np.exp(-u*8200))
        s+=env*(y*crackle*np.exp(-u/(tail*.26))+.456*np.exp(-u/tail)*(np.sin(u*(2*np.pi*f))+.328*np.sin(u*(2*np.pi*f*1.693))))
    if not slide:
        strike(.003,.59,173,.057,3.4)
        strike(.019,.55,817,.052,2.4)
        for i in range(32):
            t=.006+.162*r.random()**2
            strike(t,r.uniform(.076,.194)*np.exp(-t*8),r.uniform(1330,6780),r.uniform(.024,.091),1.14)
        for i in range(94):
            t=.184+r.gamma(3.6,.083)
            f=r.uniform(818,7840)
            for j in range(3):
                strike(t,r.uniform(.042,.138)*.58**j*np.exp(-t*.92),f,r.uniform(.021,.144),.789)
                t+=r.uniform(.033,.136)/(j+1)
    else:
        u=np.arange(len(a))/rate
        for i in range(120):
            t=r.uniform(.018,.388)
            strike(t,.017*np.sin(np.pi*t/.407),r.uniform(87,581),.017,2.1)
        strike(.016,.082,152,.027,1.77)
        strike(.384,.21,109,.04,2.68)
        strike(.39,.141,330,.029,1.78)
        strike(.422,.065,615,.026,.751)
    echo=np.zeros(int(rate*.29))
    u=np.arange(len(echo))/rate
    echo[0]=1.
    echo[int(rate*.027):]=(.007*r.normal(size=len(u))*np.exp(-u*15))[int(rate*.027):]
    echo[int(rate*.041)]+=.082
    a=signal.fftconvolve(a,echo)
    a=np.tanh(a/abs(a).max()*1.74)*(.65 if slide else .84)
    return np.asarray(a,dtype='<f4')
if __name__=='__main__':
    for i,name in enumerate(('splinter','fracture','drawer')):
        a=cue(418+i,i==2)
        subprocess.run(['ffmpeg','-hide_banner','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac','1','-i','-','-c:a','libvorbis','-q:a','6',str(D/(name+'.ogg'))],input=a.tobytes(),check=True)
        print(name,round(len(a)/rate,3),round(float(np.max(np.abs(a))),3))
