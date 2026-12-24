import json,os,sys
from lib import *
from looks import LOOKS
from logos import logo
B={}
CH="font-family:'Inter',sans-serif;"
W=60*2+290+5*412+5*42;H=60*2+52+866
LG={1:('A','Bloom','Twelve petals in the app’s colors. Reads at any size and gives nothing away.'),2:('B','Horizon','Sun behind a wave. Calm and warm. Could pass for a weather app.'),3:('C','Open C','A bold C over the four phase colors. The most graphic.'),4:('D','Runs','Color bars from the calendar. Looks like a planner, very discreet.'),5:('E','Satin loop','The 3D ribbon. Rich up close, softer when small.')}
def board(w,h,b): return D(f'width:{w}px;height:{h}px;box-sizing:border-box;background:#ECE9F0;color:#14121f;{CH}padding:60px;display:flex;overflow:hidden',b)
def cell(t,p,sub='',n=''): return D('width:412px;flex-shrink:0;display:flex;flex-direction:column;gap:20px',D('font-size:25px;font-weight:700;line-height:32px;display:flex;gap:12px',D('color:#B8005C',str(n)) if n else '',t),p,D('font-size:20px;line-height:1.42;color:#3a3848',sub) if sub else '')
def looks():
    y=0
    row=D('display:flex;gap:44px;width:100%',*[D('flex:1;display:flex;flex-direction:column;gap:18px',logo(k,330),D('font-size:31px;font-weight:700;letter-spacing:-.02em',f'{v[0]}. {v[1]}'),D('font-size:20px;line-height:1.45;color:#3a3848;min-height:88px;padding-right:20px',v[2]),D('display:flex;gap:20px;align-items:flex-end',logo(k,120),logo(k,60),logo(k,29))) for k,v in LG.items()])
    B['Logos.dc.html']=('Five logos',W,790,board(W,790,row),'looks',y);y+=790+140
    for k,v in LOOKS.items():
        side=D('width:290px;flex-shrink:0;padding-top:52px;display:flex;flex-direction:column;gap:22px',D('font-size:112px;font-weight:700;line-height:.86;letter-spacing:-.04em',str(k)),D('font-size:38px;font-weight:700;line-height:1.08;letter-spacing:-.02em',v[0]),logo(k,190),D('font-size:20px;line-height:1.45;color:#3a3848;padding-right:22px',v[1]))
        ps=v[2]();B['Main.dc.html' if k==1 else f'Look{k}.dc.html']=(f'Look {k}: {v[0]}',W,H,board(W,H,D('display:flex;gap:42px',side,*[cell(t,p) for t,p in zip(('First open','Today','Calendar','Start and end dates','Paid screen'),ps)])),'looks',y);y+=H+140
def write(out):
    os.makedirs(out,exist_ok=True)
    for fn,(ti,w,h,b,pg,y) in B.items():
        open(f'{out}/{fn}','w').write(f'<!doctype html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n<title>{ti}</title>\n<script src="./support.js"></script>\n</head>\n<body>\n<x-dc>\n<helmet>\n{FONTS}\n<style>\nbody{{margin:0}}\na{{color:#B8005C}}a:hover{{color:#7a003d}}\n</style>\n</helmet>\n{b}\n</x-dc>\n<script type="text/x-dc" data-dc-script data-props=\'{{"$preview":{{"width":{w},"height":{h}}}}}\'>\nclass Component extends DCLogic {{\nrenderVals() {{\nreturn {{}};\n}}\n}}\n</script>\n</body>\n</html>')
    order=['Main.dc.html']+[k for k in B if k!='Main.dc.html']
    json.dump({"v":3,"createdOnFiles":{"v":1,"at":"2026-12-24T08:30:00Z"},"title":"Period tracker app: looks, logos and workflow","launch":{"view":"canvas","page":"looks"},"pages":[{"id":"looks","name":"Logos and looks"},{"id":"flow","name":"Full workflow"}],"boards":{k:dict(x=0,y=v[5],w=v[1],h=v[2],title=v[0],page=v[4]) for k,v in B.items()},"order":order,"notes":{},"designSystems":[]},open(f'{out}/canvas.json','w'),indent=1)
if __name__=='__main__':
    looks()
    if os.path.exists('flow.py'):
        import flow; flow.flow(B,cell,board)
    write('/tmp/p/root/project')
