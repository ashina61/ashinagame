# python gen.py jobs.json  — [{"out","w","h","seed","prompt","refs":[...]}]
import sys,os,json,time,gc,torch
from PIL import Image
from diffusers import Flux2KleinPipeline
MODEL=os.environ.get("KLEIN","k")
torch.set_num_threads(4)
jobs=json.load(open(sys.argv[1])); T=torch.bfloat16; t=time.time()
def say(*a): print(round(time.time()-t),*a,flush=True)
p=Flux2KleinPipeline.from_pretrained(MODEL,transformer=None,vae=None,torch_dtype=T)
with torch.inference_mode():
    e=[p.encode_prompt(prompt=j["prompt"],device="cpu")[0] for j in jobs]
say("encoded"); del p; gc.collect()
p=Flux2KleinPipeline.from_pretrained(MODEL,text_encoder=None,tokenizer=None,torch_dtype=T); say("loaded")
for j,x in zip(jobs,e):
    refs=[Image.open(r).convert("RGB") for r in j.get("refs",[])]
    im=p(prompt_embeds=x,image=refs or None,width=j["w"],height=j["h"],num_inference_steps=4,guidance_scale=1.0,generator=torch.Generator().manual_seed(j.get("seed",1))).images[0]
    im.save(j["out"]); say("done",j["out"])
