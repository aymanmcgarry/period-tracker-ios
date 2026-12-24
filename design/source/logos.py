from lib import *
from fl import flower
import math,re
def inner(s): return re.sub(r'^<svg[^>]*>|</svg>$','',s)
def logo(k,s):
    if k==1: b=f'<rect width="100" height="100" fill="#D6006C"/><g transform="translate(-6 -6) scale(1.12)">{inner(flower(100,0,per=2,f0=5,f1=7,n=12,mark=False,inner=.0,spread=.92,pal=dict(per="#C4001A",per2="#FF3B3B",a="#FF8FC0",a2="#FFE0EC",f="#FF9A00",f2="#FFE14A",b="#7A12C4",b2="#D98BFF",today="#fff",edge="rgba(70,0,40,.35)")))}</g>'
    elif k==2:
        from looks import sea
        b=inner(sea(100,100,70,34,17,('#FF3D57','#FFB04D'),'lg2',False,15))
    elif k==3: b='<rect width="50" height="50" fill="#E4002B"/><rect x="50" width="50" height="50" fill="#FF8FBF"/><rect y="50" width="50" height="50" fill="#00B796"/><rect x="50" y="50" width="50" height="50" fill="#1433FF"/><path d="M71.500 37.500A24.500 24.500 0 1 0 71.500 62.500" fill="none" stroke="#fff" stroke-width="16"/>'
    elif k==4: b='<rect width="100" height="100" fill="#5B2EFF"/><rect x="16" y="19" width="44" height="17" rx="8.500" fill="#FF5147"/><rect x="66" y="19" width="18" height="17" rx="8.500" fill="#fff"/><rect x="16" y="41.500" width="18" height="17" rx="8.500" fill="#fff"/><rect x="40" y="41.500" width="44" height="17" rx="8.500" fill="#FFD60A"/><rect x="16" y="64" width="44" height="17" rx="8.500" fill="#fff"/><rect x="66" y="64" width="18" height="17" rx="8.500" fill="#fff"/>'
    else: return D(f'width:{s}px;height:{s}px;border-radius:{s*.225:.1f}px;overflow:hidden;flex-shrink:0;background:#17105C;display:flex;align-items:center;justify-content:center',f'<img alt="" src="./img/ring2.png" style="width:{s*.88:.0f}px;height:{s*.88:.0f}px;display:block;flex-shrink:0">')
    return D(f'width:{s}px;height:{s}px;border-radius:{s*.225:.1f}px;overflow:hidden;flex-shrink:0',S(s,s,b,'0 0 100 100'))
