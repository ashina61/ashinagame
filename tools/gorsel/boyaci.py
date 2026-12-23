# Painter that stays open: takes q/*.json (jobs like gen.py) in name order, int8 for processors without AMX.  touch q/dur to stop
import json,time,gc,os,glob,hashlib,warnings,torch
warnings.filterwarnings('ignore')
from torch import nn
from PIL import Image
from diffusers import Flux2KleinPipeline
torch.set_num_threads(4); T=torch.bfloat16; F=torch.float32; t0=time.time()
def say(*a): print(round(time.time()-t0),*a,flush=True)
class Cast(nn.Module):      # weights rest in 16 bit, arithmetic in 32
    def __init__(s,l): super().__init__(); s.weight=l.weight; s.bias=l.bias; s.in_features=l.in_features; s.out_features=l.out_features
    def forward(s,x): return nn.functional.linear(x.float(),s.weight.float(),None if s.bias is None else s.bias.float())
def swap(m,fn):
    for n,c in list(m.named_children()):
        if isinstance(c,nn.Linear): setattr(m,n,fn(c))
        else: swap(c,fn)
def tofloat(m):
    for q in m.modules():
        if not isinstance(q,Cast):
            for k,v in list(q._parameters.items()):
                if v is not None and v.dtype==T: q._parameters[k]=nn.Parameter(v.float(),requires_grad=False)
            for k,v in list(q._buffers.items()):
                if v is not None and v.dtype==T: q._buffers[k]=v.float()
torch.backends.quantized.engine='onednn'
import torch.ao.nn.quantized.dynamic as nqd
from torch.ao.quantization import per_channel_dynamic_qconfig as PC
CAL=torch.load('calib.pt') if os.path.exists('calib.pt') else None
class Watch(Cast):          # one exact run, to learn what flows through every layer
    def __init__(s,l): super().__init__(l); s.seen=[]
    def forward(s,x):
        y=x.reshape(-1,x.shape[-1]); s.seen.append(y[torch.randperm(len(y))[:72]].to(T).clone()); return super().forward(x)
class Q8(nn.Module):
    """8 bit product: columns evened out from the calibration, every token on its own scale."""
    def __init__(s,l,cal,alpha):
        super().__init__(); w=l.weight.data.float(); c=cal.float().abs(); c=c/c.amax(1,keepdim=True).clamp(min=1e-6); m=c.amax(0); k=m.clamp(min=m.max()*1e-4)**alpha; k=k/k.max()
        s.register_buffer('inv',1/k); f=nn.Linear(l.in_features,l.out_features,bias=False); f.weight.data=w*k; f.qconfig=PC; s.q=nqd.Linear.from_float(f); s.bias=None if l.bias is None else nn.Parameter(l.bias.data.float(),requires_grad=False)
    def forward(s,x):
        x=x.float()*s.inv; r=x.abs().amax(-1,keepdim=True).clamp(min=1e-9); y=s.q((x/r).contiguous())*r; return y if s.bias is None else y+s.bias
LOG=[]
def best(l,name):
    x=CAL[name].float(); y=nn.functional.linear(x,l.weight.float()); o=None
    for al in (0.,.5,.8):
        q=Q8(l,x,al); b=q.bias; q.bias=None; e=((q(x)-y).norm(dim=-1)/y.norm(dim=-1).clamp(min=1e-9)).mean().item(); q.bias=b
        if o is None or e<o[0]: o=(e,al,q)
    LOG.append((o[0],o[1],name)); return o[2] if o[0]<LIMIT else Cast(l)
LIMIT=float(os.environ.get('LIMIT','.035'))
def swapn(m,pre,fn):
    for n,c in list(m.named_children()):
        if isinstance(c,nn.Linear): setattr(m,n,fn(c,pre+n))
        else: swapn(c,pre+n+'.',fn)
MAXT=240
def h(p): return 'e/'+hashlib.md5((str(MAXT)+p).encode()).hexdigest()+'.pt'
def encode(ps):
    ps=[p for p in dict.fromkeys(ps) if not os.path.exists(h(p))]
    if not ps: return
    p=Flux2KleinPipeline.from_pretrained("k",transformer=None,vae=None,torch_dtype=T); L=p.text_encoder.model if hasattr(p.text_encoder,'model') else p.text_encoder; L.layers=L.layers[:28]; p.text_encoder.config.num_hidden_layers=28; swap(p.text_encoder,Cast); tofloat(p.text_encoder); say('reader')
    for q in ps: torch.save(p.encode_prompt(prompt=q,device="cpu",max_sequence_length=MAXT)[0].float(),h(q))
    say('encoded',len(ps)); del p; gc.collect()
pipe=None
def painter():
    global pipe
    if pipe: return
    if os.path.exists('k8.pt') and CAL is not None:
        pipe=Flux2KleinPipeline.from_pretrained("k",text_encoder=None,tokenizer=None,transformer=None,torch_dtype=T); pipe.register_modules(transformer=torch.load('k8.pt',weights_only=False)); tofloat(pipe.vae); say('ready again'); return
    pipe=Flux2KleinPipeline.from_pretrained("k",text_encoder=None,tokenizer=None,torch_dtype=T); say('read')
    for n,b in pipe.transformer.named_children(): 
        if 'transformer_blocks' in n: swapn(b,n+'.',best if CAL is not None else lambda l,k:Watch(l))
    swap(pipe.transformer,Cast); tofloat(pipe.transformer); tofloat(pipe.vae); gc.collect(); LOG.sort(); say('ready','8bit',sum(e<LIMIT for e,_,_ in LOG),'of',len(LOG),'err',[(round(e,3),a,n[-40:]) for e,a,n in LOG[::12]+LOG[-6:]])
    if CAL is not None:
        try: torch.save(pipe.transformer,'k8.pt'); say('kept')
        except Exception as e: say('not kept',e); os.path.exists('k8.pt') and os.remove('k8.pt')
with torch.inference_mode():
    while not os.path.exists('q/dur'):
        fs=sorted(glob.glob('q/*.json'))
        if not fs: time.sleep(3); continue
        allj=[j for f in fs for j in json.load(open(f))]
        if any(not os.path.exists(h(j['prompt'])) for j in allj):
            encode([j['prompt'] for j in allj]+[j['prompt'] for f in glob.glob('hazir/*.json') for j in json.load(open(f))])
        painter(); f=fs[0]; js=json.load(open(f))
        for j in js:
            if os.path.exists(j['out']) and not j.get('again'): continue
            refs=[Image.open(r).convert("RGB") for r in j.get("refs",[])]; t=time.time()
            im=pipe(prompt_embeds=torch.load(h(j['prompt'])),image=refs or None,width=j["w"],height=j["h"],num_inference_steps=4,guidance_scale=1.0,generator=torch.Generator().manual_seed(j.get("seed",1))).images[0]
            im.save(j["out"])
            if CAL is None:
                torch.save({n:torch.cat(m.seen) for n,m in pipe.transformer.named_modules() if isinstance(m,Watch)},'calib.pt'); say('calibrated'); raise SystemExit
            say("done",j["out"],round(time.time()-t))
            if sorted(glob.glob('q/*.json'))[0]!=f: break      # something more urgent came in
        else: os.replace(f,'q/bitti_'+os.path.basename(f)+'.ok')
say('stopped')
