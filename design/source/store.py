"""App Store pictures, 1320 x 2868, from the app's real screens.

    python3 store.py <folder with the pictures of the last Mac run>
"""
import base64,io,os,sys
from PIL import Image
from flow import *
from lib import FONTS
W,H=1320,2868
def real(name,ink):
    """A real screen in our drawn phone. Only the clock and battery are drawn again, because the simulator shows a charging battery and no signal."""
    im=Image.open(f'{sys.argv[1]}/{name}.jpeg').convert('RGB')
    top='#%02x%02x%02x'%im.getpixel((20,60))
    b=io.BytesIO();im.save(b,'JPEG',quality=95)
    src='data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode()
    return phone(f'<img alt="" src="{src}" style="position:absolute;left:0;top:0;width:390px;height:848px"><div style="position:absolute;left:0;top:0;width:390px;height:54px;background:{top}"></div>',top,ink)
SHOTS=[(('Will your ','trip',' land on your period?'),'28-plan-around-it-whole',WN,MG,'#fff','#FFD166',''),
(('Your ','cycle',', drawn as petals'),'05-today','#fff',PK,WN,MG,''),
(('Just ','two dates',' a month'),'02-last-period','#fff','#FFB81C',WN,'#9B004F',''),
(('Your dates ','stay',' on your iPhone'),'22-settings',WN,WN,'#fff','#FF8FC0',''),
(('See ','12 months',' ahead'),'18-year-ahead','#fff',PK,WN,MG,'Cyclamen Plus'),
(('A ','report',' after each cycle'),'19-patterns',WN,MG,'#fff','#FFD166','Cyclamen Plus')]
os.makedirs('/tmp/p/store',exist_ok=True)
for i,((a,k,b),f,bar,bg,ink,hot,tag) in enumerate(SHOTS,1):
    cap=f'<div style="{F1}font-size:112px;font-weight:800;line-height:1.08;letter-spacing:-.04em;color:{ink};text-align:center;text-wrap:balance">{a}<span style="font-size:136px;white-space:nowrap;color:{hot}">{k}</span>{b}</div>'
    badge=f'<div style="{HG}font-size:42px;font-weight:700;color:{ink};border:4px solid {ink};border-radius:60px;padding:10px 36px;margin-bottom:22px">{tag}</div>' if tag else ''
    open(f'/tmp/p/store/{i}.html','w').write(f'<!doctype html><meta charset="utf-8">{FONTS}<body style="margin:0"><div style="width:{W}px;height:{H}px;background:{bg};position:relative;overflow:hidden"><div style="position:absolute;left:70px;right:70px;top:90px;height:470px;display:flex;flex-direction:column;align-items:center;justify-content:center">{badge}{cap}</div><div style="position:absolute;left:{(W-412*2.55)/2}px;top:610px;transform:scale(2.55);transform-origin:0 0">{real(f,bar)}</div></div>')
