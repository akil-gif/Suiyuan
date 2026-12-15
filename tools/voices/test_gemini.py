"""Offline contract tests. No external calls and no writes to game or play."""
from __future__ import annotations
import base64, hashlib, io, json, os, sys, unittest
from unittest.mock import patch
import numpy as np
import soundfile as sf
import gemini_tts as g

FIX=g.ROOT/'tests'/'speech-fixture'
READY=FIX/'take'
def audio(silent=False):
    t=np.arange(2*44100)/44100
    tone=.16*np.sin(2*np.pi*220*t)+.053*np.sin(2*np.pi*470*t)
    x=np.where(((t>.12)&(t<.52))|((t>1.32)&(t<1.88)),tone,0.)
    buf=io.BytesIO()
    sf.write(buf,np.column_stack([x,.8*x])*(0 if silent else 1),44100,format='WAV')
    return buf.getvalue()

class Test(unittest.TestCase):
    def setUp(self):
        stop=patch.object(g.urllib.request,'build_opener',side_effect=AssertionError('HTTP forbidden'))
        stop.start();self.addCleanup(stop.stop)
    def test_plan(self):
        catalog={g.name(v,t) for v in g.VOICES for t in g.lines()}
        self.assertEqual(catalog,{p.stem for p in (g.ROOT/'game/voices').glob('*.ogg')})
        for v,t in g.TRIAL:
            body=g.payload(v,t)
            self.assertEqual(body['input'][0]['content'][0]['text'],t)
            self.assertEqual(body['response_format']['type'],'audio')
            self.assertEqual(body['generation_config']['speech_config'][0]['voice'],g.VOICES[v][0])
            self.assertIn(g.name(v,t),catalog)
    def test_missing_key(self):
        with patch.dict(os.environ,{'GEMINI_API_KEY':'','GOOGLE_API_KEY':''}),patch.object(g,'OUT',FIX/'empty'),patch.object(sys,'argv',['test','--generate','--trial']):
            with self.assertRaisesRegex(RuntimeError,'未配置'):g.main()
    def test_reject(self):
        for response in ({},{'steps':[]},{'steps':[{'type':'model_output','content':[{'type':'audio','data':'???'}]}]}):
            with self.assertRaises(ValueError):g.decode(response)
        with self.assertRaises(ValueError):g.prepare(audio(True))
        with self.assertRaises(ValueError):g.select({},['missing'])
    def test_publish(self):
        v,t=g.TRIAL[0];k=g.name(v,t);raw=audio()
        self.assertEqual(g.decode({'steps':[{'type':'model_output','content':[{'type':'audio','data':base64.b64encode(raw).decode()}]}]}),raw)
        # Use --import-wav as a human would, with every destination redirected.
        FIX.mkdir(parents=True,exist_ok=True)
        source=FIX/'fixture.wav';source.write_bytes(raw)
        with patch.object(sys,'argv',['test','--import-wav',str(source),'--id',k,'--force']),patch.object(g,'OUT',READY),patch.object(g,'DRAFT',FIX/'masters'):
            g.main()
        self.assertTrue(g.valid(k,READY))
        ogg=(READY/(k+'.ogg')).read_bytes()
        meta=json.loads((READY/(k+'.json')).read_bytes())
        self.assertEqual(meta['sha256'],hashlib.sha256(ogg).hexdigest())
        self.assertLess(max(meta['envelope'][31:55]),4)
        self.assertGreater(max(meta['envelope']),210)
        self.assertEqual(sf.info(io.BytesIO(ogg)).samplerate,24000)
        self.assertEqual(sf.info(io.BytesIO(ogg)).channels,1)
        for mode in ('corrupt','short','wrong','bad_curve','partial','bad_type'):
            alt=FIX/mode
            obj=dict(meta)
            if mode=='wrong':obj['text']='wrong'
            if mode=='bad_type':obj['envelope'][4]='xx'
            if mode=='bad_curve':obj['envelope']=[1,2,3]
            if mode=='short':obj['seconds']=13.
            if mode!='partial':g.atomic(alt/(k+'.ogg'),ogg if mode!='corrupt' else ogg[:-20])
            g.atomic(alt/(k+'.json'),g.js(obj))
if __name__=='__main__':unittest.main(verbosity=2)
