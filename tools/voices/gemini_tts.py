"""Suiyuan · offline dialogue editor. No credentials or HTTP in the game.

The default operation is a local plan. Network jobs require --generate and an
explicit take selection. The game and Blender consume the SAME approved Ogg.
"""
from __future__ import annotations
import argparse,base64,binascii,csv,hashlib,io,json,math,os,re,sys,tempfile,time,urllib.error,urllib.request
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import resample_poly,butter,sosfilt
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'play'/'voices'/'gemini'
DRAFT=ROOT/'studio'/'dialogue'
ENDPOINT='https://generativelanguage.googleapis.com/v1beta/interactions'
MODEL='gemini-3.8-flash-tts'
# IDs match game/voices.gd and the saved actor cards. Intentional variation in
# speed and emotion comes from the reading, never from pitch shifting a take.
VOICES={
    66:('Achird','北方男街坊，亲切松弛，像和熟人说话，偶尔先吸一小口气。'),
    12:('Kore','女摊主，一边忙活一边回答，嗓音沉稳利落，语尾收得干净。'),
    89:('Charon','中年男职工，声音略低，话少，习惯在重点前稍作停顿。'),
    31:('Callirrhoe','年轻女店员，语调轻快，咬字自然，遇到急事会放慢说清楚。'),
    74:('Algenib','上年纪的男工人，声音粗粝，带一点下工后的疲惫。'),
    48:('Gacrux','年长女街坊，略有沙哑，语气有分寸，温和而坚定。'),
    98:('Puck','年轻男工友，有点爱开玩笑，说话快，气息自然。'),
    27:('Vindemiatrix','女医务员，语气温和，声音清晰，像在安抚眼前的人。')}
TRIAL=[(66,'锅里这点汤，够后边的人分吗？'),(12,'有人替他们付过了。再添一瓢水。')]
def lines():
    s=(ROOT/'game/street_lines.gd').read_text(encoding='utf8')
    text=s[s.index('const STARTERS'):]
    return list(dict.fromkeys(re.findall(r'"([^"\n]+[？！。])"',text)))
def name(v,t):
    return '%d-%s'%(v,hashlib.md5(t.encode()).hexdigest()[:12])
def take_style(v,t):
    tone='隔着面摊小声商量。' if '汤' in t or '一瓢水' in t else (
        '有突发状况，短促急切，向几步外的人喊话。' if '！' in t else
        '发自内心地询问对方，结尾稍稍留白。' if '？' in t else
        '在冬天的街边和同伴说话，控制音量。')
    return '普通话，轻微北方口音。'+VOICES[v][1]+tone+'用写实电影对白的表演方式，保留原句，干声，无配乐或环境音。'
def payload(v,t,model=MODEL):
    return {'model':model,'input':[{'type':'user_input','content':[{'type':'text','text':t,
        'annotations':[{'type':'speech_metadata','style':take_style(v,t)}]}]}],
        'response_format':{'type':'audio'},'generation_config':{'speech_config':[{'voice':VOICES[v][0]}]}}
def select(catalog,ids):
    if ids is None:return TRIAL
    chosen=[]
    for key in ids:
        if key not in catalog:raise ValueError('未识别的台词编号 '+key)
        if catalog[key] not in chosen:chosen.append(catalog[key])
    return chosen
def decode(reply):
    blocks=[c for s in reply.get('steps',[]) if s.get('type')=='model_output'
            for c in s.get('content',[]) if c.get('type')=='audio' and c.get('data')]
    if not blocks:raise ValueError('Google 没有返回音频，原文件未改动。')
    try:audio=base64.b64decode(blocks[-1]['data'],validate=True)
    except (binascii.Error,TypeError) as e:raise ValueError('无效的音频编码') from e
    if not audio.startswith(b'RIFF') or audio[8:12]!=b'WAVE':raise ValueError('需要 WAV 响应')
    return audio
def call(body,key):
    req=urllib.request.Request(ENDPOINT,data=json.dumps(body,ensure_ascii=False).encode(),
        headers={'Content-Type':'application/json','x-goog-api-key':key},method='POST')
    # No redirect or implicit resubmission of metered requests.
    class Fixed(urllib.request.HTTPRedirectHandler):
        def redirect_request(self,*a,**kw):return None
    try:
        with urllib.request.build_opener(Fixed()).open(req,timeout=120) as f:
            raw=f.read(16*1024**2+1)
        if len(raw)>16*1024**2:raise ValueError('单句响应过大')
        return decode(json.loads(raw))
    except urllib.error.HTTPError as e:
        why={400:'检查模型名和请求参数',401:'检查授权',403:'检查项目权限及服务可用性',404:'检查项目支持的模型',
             429:'达到调用限额，请检查配额'}.get(e.code,'请求未完成')
        raise RuntimeError(f'Gemini HTTP {e.code}，{why}。已停止本批次。') from None
    except (TimeoutError,urllib.error.URLError):
        raise RuntimeError('网络请求没有完成，请先检查项目用量再重试。') from None

def prepare(raw):
    with sf.SoundFile(io.BytesIO(raw)) as f:
        rate=f.samplerate
        if not 8000<=rate<=192000 or f.channels not in (1,2) or not .22<=len(f)/rate<=40.:
            raise ValueError('不符合单句时长或通道要求')
        x=f.read(dtype='float32',always_2d=True).astype(float).mean(1)
    if not np.isfinite(x).all() or np.max(np.abs(x))<.0007:raise ValueError('无声或无效音频')
    if rate!=24000:
        f=math.gcd(rate,24000)
        x=resample_poly(x,24000//f,rate//f);rate=24000
    x=sosfilt(butter(2,56,'highpass',fs=rate,output='sos'),x)
    nonzero=np.flatnonzero(np.abs(x)>max(.00064,np.max(abs(x))*.014))
    if len(nonzero)<rate*.021:raise ValueError('没有连续人声')
    x=x[max(0,nonzero[0]-1440):nonzero[-1]+3360]
    if len(x)<rate*.2:raise ValueError('语音过短')
    x*=min(7.,.118/max(.0001,float(np.sqrt(np.mean(x*x)))),.912/max(abs(x)))
    ramp=np.linspace(0.,1.,192)
    x[:192]*=ramp;x[-192:]*=ramp[::-1]
    buf=io.BytesIO()
    sf.write(buf,x,rate,format='OGG',subtype='VORBIS',compression_level=.82)
    encoded=buf.getvalue()
    with sf.SoundFile(io.BytesIO(encoded)) as f:
        assert f.channels==1 and f.samplerate==rate and abs(len(f)-len(x))<rate*.02
        pcm=f.read(dtype='float32')
    if not np.isfinite(pcm).all() or np.max(np.abs(pcm))<.02:raise ValueError('转码后无效')
    # 50 Hz amplitude envelope for rests, breaths and consonants. The text
    # still drives vowel shape, lip rounding and closures in the expression rig.
    y=np.pad(pcm,(0,(-len(pcm))%480)).reshape(-1,480)
    rms=np.sqrt(np.mean(y*y,axis=1))
    level=np.sqrt(np.clip((rms-.0035)/max(.04,float(np.percentile(rms,88))),0.,1.))
    env=np.rint(255*np.convolve(level,[.17,.60,.23],mode='same')).astype(int).tolist()
    return encoded,{'hz':50,'envelope':env,'seconds':len(pcm)/rate,'sha256':hashlib.sha256(encoded).hexdigest()}

def atomic(target,raw):
    target.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=target.parent,delete=False,suffix='.part') as f:
        tmp=Path(f.name);f.write(raw)
    try:tmp.replace(target)
    finally:tmp.unlink(missing_ok=True)
def js(obj):return json.dumps(obj,ensure_ascii=False,indent=2).encode()
def digest(body):return hashlib.sha256(js(body)).hexdigest()
def valid(key,folder,body=None):
    try:
        data=json.loads((folder/(key+'.json')).read_text(encoding='utf8'))
        ogg=(folder/(key+'.ogg')).read_bytes()
        if not isinstance(data,dict) or data.get('id')!=key or data.get('hz')!=50:return False
        if not isinstance(data.get('text'),str) or name(int(key.split('-')[0]),data['text'])!=key:return False
        duration=data.get('seconds')
        if type(duration) not in (int,float) or not .19<=duration<=40.1:return False
        env=data.get('envelope')
        if not isinstance(env,list) or abs(len(env)-math.ceil(50*duration))>1 or not all(type(x) is int and 0<=x<=255 for x in env):return False
        return ogg[:4]==b'OggS' and data.get('sha256')==hashlib.sha256(ogg).hexdigest() and (not body or data.get('source')==digest(body))
    except (FileNotFoundError,ValueError,TypeError):return False
def publish(v,t,raw,body,folder=None,archive=None):
    if folder is None:folder=OUT
    if archive is None:archive=DRAFT
    key=name(v,t)
    ogg,meta=prepare(raw)
    meta.update({'id':key,'model':body['model'],'voice':VOICES[v][0],'source':digest(body),'text':t})
    atomic(archive/'masters'/key/(digest(body)[:14]+'-'+meta['sha256'][:12]+'.wav'),raw)
    atomic(folder/(key+'.ogg'),ogg)
    atomic(folder/(key+'.json'),js(meta))
    return meta
def plan(catalog):
    buf=io.StringIO()
    w=csv.writer(buf)
    w.writerow(['编号','声线','台词','表演指导','已生成'])
    for k,(v,t) in catalog.items():w.writerow([k,VOICES[v][0],t,take_style(v,t),'是' if valid(k,OUT) else '否'])
    atomic(DRAFT/'Gemini.csv',buf.getvalue().encode('utf-8-sig'))
    print(f'本地清单共 {len(catalog)} 条录音任务，{len(VOICES)} 种声线。')
    print(DRAFT/'Gemini.csv')
    for v,t in TRIAL:print(name(v,t),VOICES[v][0],t)
def main():
    p=argparse.ArgumentParser()
    group=p.add_mutually_exclusive_group()
    group.add_argument('--generate',action='store_true',help='按所选范围调用 Google，可能产生费用')
    group.add_argument('--import-wav',type=Path,help='导入已从 AI Studio 下载的单句 WAV')
    select_group=p.add_mutually_exclusive_group()
    select_group.add_argument('--trial',action='store_true')
    select_group.add_argument('--id',nargs='+',help='Gemini.csv 中的台词编号')
    select_group.add_argument('--all',action='store_true')
    p.add_argument('--limit',type=int,default=2,help='本次最多实际生成的句数，默认 2')
    p.add_argument('--force',action='store_true',help='重新生成已存在的同名试音')
    p.add_argument('--model',choices=[MODEL,'gemini-3.8-flash-lite-tts'],default=MODEL)
    args=p.parse_args()
    catalog={name(v,t):(v,t) for t in lines() for v in VOICES}
    assert len(catalog)==len(lines())*len(VOICES) and all(name(v,t) in catalog for v,t in TRIAL)
    if args.limit<1:p.error('limit 须为正数')
    if not (args.generate or args.import_wav):
        plan(catalog)
        print('已完成本地预览，无网络请求。')
        return
    if not (args.id or args.all or args.trial):p.error('请选择 --trial、--id 或 --all')
    if args.import_wav and (not args.id or len(args.id)!=1):p.error('本地导入需要一个 --id')
    queue=list(catalog.values()) if args.all else select(catalog,args.id)
    todo=[(v,t) for v,t in queue if args.force or not valid(name(v,t),OUT)]
    if args.generate and todo:
        key=os.getenv('GEMINI_API_KEY') or os.getenv('GOOGLE_API_KEY')
        if not key:raise RuntimeError('未配置 GEMINI_API_KEY。未发送请求，现有配音保持原样。')
    for number,(v,t) in enumerate(todo[:args.limit]):
        k=name(v,t)
        body=payload(v,t,args.model)
        print(k,body['model'],VOICES[v][0],t,flush=True)
        if args.import_wav:
            if args.import_wav.stat().st_size>16*1024**2:raise ValueError('文件过大')
            raw=args.import_wav.read_bytes()
            if raw[:4]!=b'RIFF' or raw[8:12]!=b'WAVE':raise ValueError('仅支持 WAV')
            body['model']='AI Studio · imported'
        else:
            if number:time.sleep(1.0)
            raw=call(body,key)
        meta=publish(v,t,raw,body)
        print('已验证 %.2f 秒'%meta['seconds'],flush=True)
    print('本次已完成',min(len(todo),args.limit),'条，跳过已有',len(queue)-len(todo),'条，范围内剩余',max(0,len(todo)-args.limit),'条')
    plan(catalog)
if __name__=='__main__':
    try:main()
    except (OSError,ValueError,RuntimeError,sf.LibsndfileError) as e:
        print(str(e),file=sys.stderr)
        raise SystemExit(1)
