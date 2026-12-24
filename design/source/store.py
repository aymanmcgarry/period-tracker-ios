"""Draft App Store pictures, 1320 x 2868. Until the real screens exist, the drawings stand in for them."""
import os
from flow import *
from lib import FONTS
W,H=1320,2868
SHOTS=[(('Will your ','trip',' land on your period?'),lambda:plan(9,12,'Jan 9 to 12','Your period is likely then','Expected Jan 9 to 13.',('Jan 2 to 5','Jan 17 to 20')),MG,'#fff','#FFD166',''),
(('Your ','cycle',', drawn as petals'),a_today,PK,WN,MG,''),
(('Just ','two dates',' a month'),startd,'#FFB81C',WN,'#9B004F',''),
(('Your dates ','stay',' on your iPhone'),settings,WN,'#fff','#FF8FC0',''),
(('See ','12 months',' ahead'),year,PK,WN,MG,'Cyclamen Plus'),
(('A ','report',' after each cycle'),patt,MG,'#fff','#FFD166','Cyclamen Plus')]
os.makedirs('/tmp/p/store',exist_ok=True)
for i,((a,k,b),f,bg,ink,hot,tag) in enumerate(SHOTS,1):
    cap=f'<div style="{F1}font-size:112px;font-weight:800;line-height:1.08;letter-spacing:-.04em;color:{ink};text-align:center;text-wrap:balance">{a}<span style="font-size:150px;color:{hot}">{k}</span>{b}</div>'
    badge=f'<div style="{HG}font-size:42px;font-weight:700;color:{ink};border:4px solid {ink};border-radius:60px;padding:10px 36px;margin-bottom:22px">{tag}</div>' if tag else ''
    open(f'/tmp/p/store/{i}.html','w').write(f'<!doctype html><meta charset="utf-8">{FONTS}<body style="margin:0"><div style="width:{W}px;height:{H}px;background:{bg};position:relative;overflow:hidden"><div style="position:absolute;left:70px;right:70px;top:90px;height:470px;display:flex;flex-direction:column;align-items:center;justify-content:center">{badge}{cap}</div><div style="position:absolute;left:{(W-412*2.55)/2}px;top:610px;transform:scale(2.55);transform-origin:0 0">{f()}</div></div>')
