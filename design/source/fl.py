import math
def flower(S,day=13,per=5,f0=11,f1=16,n=28,pal=None,mark=True,inner=.2,spread=1.0,future=1.0):
    p=pal or dict(per='#C4001A',per2='#FF3B3B',a='#FF8FC0',a2='#FFD0E4',f='#FF9A00',f2='#FFE14A',b='#8E1BD1',b2='#D98BFF',today='#fff',edge='rgba(70,0,40,.28)')
    c=S/2;o=[];u=f'f{S}{day}{abs(hash(str(p)))%9999}'
    defs=''.join(f'<linearGradient id="{u}{k}" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="{p[k]}"/><stop offset="1" stop-color="{p[k+"2"]}"/></linearGradient>' for k in('per','a','f','b'))
    R=S*.43;r0=S*inner*.5
    def petal(d):
        k='per' if d<=per else 'f' if f0<=d<=f1 else 'a' if d<f0 else 'b'
        L=R*(1.1 if d==day and mark else (.97 if k in('per','f') else .84));w=S*.078*28/n*spread
        path=f'M{c} {c-r0} C{c-w*.9} {c-r0-(L-r0)*.35} {c-w*1.25} {c-L*.86} {c-w*.15} {c-L} C{c+w*.95} {c-L*.98} {c+w*1.05} {c-r0-(L-r0)*.45} {c} {c-r0}Z'
        fill=p['today'] if d==day and mark else f'url(#{u}{k})'
        return f'<path d="{path}" fill="{fill}" stroke="{p["edge"]}" stroke-width="{S*.0022:.2f}" transform="rotate({(d-1)*360/n:.2f} {c} {c})"/>'
    o=[petal(d) for d in range(1,n+1)]
    if mark: o=o[:day-1]+o[day:]+[o[day-1]]
    return f'<svg width="{S}" height="{S}" viewBox="0 0 {S} {S}" style="display:block"><defs>{defs}</defs>{"".join(o)}</svg>'
# The app's colors, the same as Shared/Flower.swift: period, before, fertile, after, each from the middle out
COLORS=dict(Cyclamen='C4001A FF3B3B FF8FC0 FFD0E4 FF9A00 FFE14A 8E1BD1 D98BFF',Iris='2A1AA0 5A4BFF 9C8CFF D2C8FF FFB000 FFE66B 0068B8 4CC3FF',Camellia='8E0020 D91E38 FF8C7A FFC6B5 FFC23A FFEA9A FF4F2E FF9670',Daffodil='F04E00 FF8A1A FFD54A FFEFA0 00935C 6FE0A0 E89B00 FFC93A',Tulip='5410A8 9A48FF FF86BE FFC4DE FF6A00 FFC04D B312C9 F573F5',Poppy='C4001A FF4A2B FFA78C FFD6C4 1F9E60 92E8AC FF7200 FFB04A',Hydrangea='1A3CC0 4B80FF 7CCBF7 C4EAFF FFC91A FFF08A 5646D6 A096FF')
def pal(n): return dict(zip(('per','per2','a','a2','f','f2','b','b2'),['#'+c for c in COLORS[n].split()]),today='#fff',edge='rgba(70,0,40,.28)')
if __name__=='__main__':
    open('/tmp/p/f.html','w').write('<body style="margin:0;display:flex">'+''.join(f'<div style="background:{b};padding:20px">{flower(440,pal=None)}</div>' for b in('#D6006C','#FFE4EF','#3A0030'))+'</body>')
