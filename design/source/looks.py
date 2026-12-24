from lib import *
from fl import flower
import math
F1="font-family:'Epilogue',sans-serif;";F2="font-family:'Red Hat Display',sans-serif;";F3="font-family:'Big Shoulders Display',sans-serif;";HG="font-family:'Hanken Grotesk',sans-serif;";F4="font-family:'Outfit',sans-serif;";F5="font-family:'Urbanist',sans-serif;"
NAME='Cyclamen'
EST='An estimate, not birth control.'
def tx(font,s,w,t,c='',lh=1.4,ex=''): return D(f'{font}font-size:{s}px;font-weight:{w};line-height:{lh};{"color:"+c+";" if c else ""}{ex}',t)
def ph(d): return 'p' if d<=5 else 'a' if d<11 else 'f' if d<=16 else 'b'
# cycle day for a December date (period starts Nov 14, Dec 12, Jan 9)
def cd(m,d): 
    n={11:d-14,12:d+16,1:d+47,2:d+78}[m]  # days since Nov 14
    return n%28+1 if n>=0 else (n+28)%28+1
OFF={12:2,1:5,2:1};LEN={12:31,1:31,2:28};MN={12:'December',1:'January',2:'February'}
def grid(m,cell,cw,rh,st='',names=True,nst=''):
    h=''.join(D(f'width:{cw}px;text-align:center;{nst}',x) for x in 'SMTWTFS') if names else ''
    cs=[D(f'width:{cw}px;height:{rh}px') for _ in range(OFF[m])]+[cell(m,d) for d in range(1,LEN[m]+1)]
    rows=[cs[i:i+7] for i in range(0,len(cs),7)]
    return (D('display:flex;margin-bottom:6px',h) if names else '')+''.join(D(f'display:flex;{st}',*r) for r in rows)
def closeb(bg,fg): return at(328,60,0,ib('close','Close',bg,fg,42))
def field(font,l,v,bg,c,c2,r=20): return D(f'background:{bg};border-radius:{r}px;padding:15px 20px;box-sizing:border-box;display:flex;justify-content:space-between;align-items:center',tx(font,17,600,l,c2),tx(font,20,700,v,c))
# ============ 1 petals
MG='#D6006C';WN='#4A0028';PK='#FFE3EE'
def disc(S,k=.27): return S*k
def flw(S,day=13,big='',sm='',bg=MG,c='#fff',**k):
    r=S*.115
    return D(f'position:relative;width:{S}px;height:{S}px',flower(S,day,inner=.2,**k),at(S/2-r,S/2-r,0,D(f'width:{2*r}px;height:{2*r}px;border-radius:50%;background:{bg};color:{c};display:flex;flex-direction:column;align-items:center;justify-content:center;{F1}',D(f'font-size:{S*.095:.0f}px;font-weight:700;line-height:1;letter-spacing:-.03em;padding-top:{S*.012:.0f}px',big),D(f'font-size:{S*.036:.0f}px;font-weight:600;line-height:1',sm) if sm else '')))
def a_open(): return phone(at(-85,-14,0,flw(560,0,mark=False))+at(28,520,334,tx(F1,39,700,'Know where you are in your cycle',lh=1.06,ex='letter-spacing:-.035em'),tx(HG,18,500,'Log two dates a month. Everything stays on this iPhone.','#FFE3EE',1.4,'margin-top:16px'))+at(28,738,334,btn('Add my last period','#fff',MG)),MG)
def a_today(): return phone(at(28,68,250,tx(HG,17,600,'Thursday, December 24'))+at(322,58,0,ib('gear','Settings','#AE0058','#fff',42))+at(5,112,0,flw(380,13,'13','day'))+at(28,506,334,tx(F1,33,700,'Fertile window',lh=1.1,ex='letter-spacing:-.03em'),tx(HG,18,500,'Estimated Dec 22 to 27','#FFE3EE',1.35,'margin-top:4px'))+at(28,592,334,D('border-top:1.5px solid #F06BAC;padding-top:14px;display:flex;justify-content:space-between',tx(HG,18,600,'Next period'),tx(HG,18,700,'about January 9')))+at(28,664,334,btn('My period started','#fff',MG),D('display:flex;justify-content:center;margin-top:16px',tx(HG,14,500,EST,'#FFE3EE')))+tabs(HG,'#fff','#FFB8D8','#AE0058',0),MG)
AC=dict(p=('#E5132B','#fff'),a=('transparent',WN),f=('#FFB81C',WN),b=('transparent',WN))
def a_cell(cw=48,rh=48,s=17,hl=True):
    def f(m,d):
        k=ph(cd(m,d));bg,c=AC[k];fut=(m,d) not in [(12,x) for x in range(1,25)]
        if k=='p' and fut: bg,c='#FFC2C9','#8C0014'
        st='box-shadow:0 0 0 3px #fff,0 0 0 5.5px #4A0028;' if (m,d)==(12,24) and hl else ''
        return D(f'width:{cw}px;height:{rh}px;display:flex;align-items:center;justify-content:center',D(f'{HG}width:{cw-9}px;height:{cw-9}px;border-radius:50% 50% 50% 14%;transform:rotate(135deg);background:{bg};{st}',D(f'width:100%;height:100%;display:flex;align-items:center;justify-content:center;transform:rotate(-135deg);font-size:{s}px;font-weight:650;color:{c}',str(d))))
    return f
def tabs(font,c,c2,bg,on=1):
    return D(f'position:absolute;left:0;right:0;bottom:0;height:84px;background:{bg};display:flex;justify-content:space-around;padding:12px 30px 0;box-sizing:border-box',*[D(f'display:flex;flex-direction:column;align-items:center;gap:3px;color:{c if i==on else c2};{font}font-size:12px;font-weight:700',ic(p,25),n) for i,(p,n) in enumerate([('sun','Today'),('cal','Calendar'),('hist','Patterns')])])
def key(font,c,items): return D(f'display:flex;gap:18px;{font}font-size:14px;font-weight:600;color:{c}',*[D('display:flex;gap:7px;align-items:center',D(f'width:13px;height:13px;border-radius:50%;background:{b}'),t) for b,t in items])
def a_cal(): return phone(at(28,64,334,tx(F1,31,700,'December',WN,1.1,'letter-spacing:-.03em'))+at(27,116,336,grid(12,a_cell(),48,48,nst=f'{HG}font-size:13px;font-weight:700;color:#8A3560'))+at(28,452,334,tx(F1,31,700,'January',WN,1.1,'letter-spacing:-.03em'))+at(27,500,336,grid(1,a_cell(),48,46,names=False))+D(f'position:absolute;left:0;right:0;bottom:84px;background:{PK};padding:12px 28px',key(HG,WN,[('#E5132B','Period'),('#FFC2C9','Expected'),('#FFB81C','Fertile, est.')]))+tabs(HG,MG,'#8A3560','#fff'),PK,WN)
def a_log(): 
    def c(m,d):
        k=12<=d<=16;e=d in(12,16)
        return D(f'width:48px;height:44px;display:flex;align-items:center;justify-content:center;{HG}font-size:17px;font-weight:700;color:{"#fff" if k else WN if d<=24 else "#A86A8A"};',D(f'width:39px;height:39px;border-radius:50%;display:flex;align-items:center;justify-content:center;background:{"#E5132B" if k else "transparent"};',str(d)))
    return phone(closeb(PK,WN)+at(28,66,280,tx(F1,31,700,'Your last period',WN,1.1,'letter-spacing:-.03em'))+at(27,142,336,grid(12,c,48,44,nst=f'{HG}font-size:13px;font-weight:700;color:#8A3560'))+at(28,470,334,D('display:flex;flex-direction:column;gap:12px',field(HG,'Started','Sat, Dec 12',PK,WN,'#7A2C52'),field(HG,'Ended','Wed, Dec 16',PK,WN,'#7A2C52')),tx(HG,16,600,'5 days','#7A2C52',1.4,'margin-top:14px;text-align:center'))+at(28,714,334,btn('Save',MG,'#fff'),tx(HG,16,700,'It hasn’t ended yet',MG,1.4,'text-align:center;margin-top:14px')),'#fff',WN)
MS=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec']
def a_paid():
    from fl import pal
    MM=['Jan 9']+MS[1:]
    g=''.join(D('width:76px;display:flex;flex-direction:column;align-items:center',flower(76,0,mark=False,pal=dict(pal('Cyclamen'),edge=f'rgba(70,0,40,.{25+i})')),D(f'{HG}font-size:14px;font-weight:700;margin-top:-2px',m)) for i,m in enumerate(MM))
    li=lambda i,t:D('display:flex;gap:12px;align-items:flex-start',D('color:#FFB81C;margin-top:1px',ic(i,21,w=2.2)),tx(HG,16,550,t,'#fff',1.32))
    top=tx(HG,16,700,'Cyclamen Plus','#FFB81C',1.3,'margin-bottom:4px')+tx(F1,29,700,'Plan 12 months ahead',lh=1.07,ex='letter-spacing:-.03em')
    gains=[('cal','Every expected date, rougher further out'),('grid','Widgets, patterns and a doctor page'),('hist','A report after each cycle'),('sun','A new flower color each month, Iris in January')]
    offer=D('text-align:center',D('display:flex;justify-content:center;align-items:baseline;gap:6px',tx(F1,34,700,'$4.99',lh=1.1,ex='letter-spacing:-.03em'),tx(HG,18,700,'a month')),btn('Start Cyclamen Plus','#FFB81C',WN,'margin-top:6px'),tx(HG,13.5,600,'Renews every month until you cancel. Logging and privacy stay free.',ex='margin-top:9px',lh=1.35),D('margin-top:12px',links('#FFD0E4',HG,('Not now','Restore','Terms','Privacy'))))
    return phone(closeb('#6B0A40','#fff')+at(28,62,290,top)+at(28,142,334,D('display:flex;flex-wrap:wrap;justify-content:space-between;gap:9px 10px',g))+at(28,468,334,D('display:flex;flex-direction:column;gap:10px',*[li(*x) for x in gains]))+at(28,650,334,offer),WN)
# ============ 2 tide
def wh(d,amp=1): return amp*(math.exp(-((d-14)/4.2)**2)+.16*math.sin(d/28*2*math.pi+2.2))
def wave(W,H,base,amp,shift=0,col='#0067C7',day0=1,day1=29,op=1):
    pts=[(i/60*W,base-amp*wh((day0+(day1-day0)*i/60+shift))) for i in range(61)]
    return f'<path d="M0 {H} L'+' L'.join(f'{x:.1f} {y:.1f}' for x,y in pts)+f' L{W} {H}Z" fill="{col}" opacity="{op}"/>'
def sea(W,H,base,amp,day=None,sky=('#FF5A3C','#FFB36B'),u='s',seg=True,r=30):
    b=f'<defs><linearGradient id="{u}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{sky[0]}"/><stop offset="1" stop-color="{sky[1]}"/></linearGradient><linearGradient id="{u}w" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#0094C6"/><stop offset="1" stop-color="{NV if H>=600 else "#003E8A"}"/></linearGradient></defs><rect width="{W}" height="{H}" fill="url(#{u})"/>'
    if day is not None:
        x=(day-1)/28*W;y=base-amp*wh(day);b+=f'<circle cx="{x:.1f}" cy="{y-r*.35:.1f}" r="{r}" fill="#FFF3C9"/>'
    b+=wave(W,H,base-amp*.18,amp*.72,-2.6,'#0FB7B0')+wave(W,H,base,amp,0,f'url(#{u}w)')
    if seg:
        for d0,d1,c in((1,6,'#E8173D'),(11,17,'#FFE14A')):
            p=[((d0-1+(d1-d0)*i/20)/28*W,base-amp*wh(d0+(d1-d0)*i/20)) for i in range(21)]
            b+=f'<path d="M'+' L'.join(f'{x:.1f} {y:.1f}' for x,y in p)+f'" fill="none" stroke="{c}" stroke-width="{max(4,H*.013):.1f}" stroke-linecap="round"/>'
    b+=wave(W,H,base+amp*.42,amp*.55,1.8,'#002C6B',op=.55)
    return S(W,H,b,st='position:absolute;left:0;top:0')
NV='#00214F'
def b_open(): return phone(sea(390,844,520,230,20,('#FF3D57','#FFB04D'),'so',False,58)+at(28,78,334,tx(F2,42,800,'Your cycle has a rhythm',lh=1.04,ex='letter-spacing:-.035em'))+at(28,646,334,tx(HG,18,550,'Log when your period starts and ends. See what comes next.',lh=1.4))+at(28,738,334,btn('Add my last period','#fff',NV)),NV)
def b_today(): return phone(sea(390,640,390,170,13,('#FF4B4B','#FFB55C'),'st',True,27)+D(f'position:absolute;left:0;right:0;top:639px;bottom:0;background:{NV}')+at(28,68,280,tx(HG,17,650,'Thursday, December 24'))+at(322,58,0,ib('gear','Settings','rgba(110,0,30,.35)','#fff',42))+at(28,104,200,tx(F2,84,800,'13',lh=1,ex='letter-spacing:-.05em'),tx(HG,17,650,'day of your cycle',lh=1.1))+at(28,478,334,tx(F2,32,800,'Fertile window',lh=1.1,ex='letter-spacing:-.03em'),tx(HG,18,550,'Estimated Dec 22 to 27','#BFE6FF',1.35,'margin-top:4px'))+at(28,580,334,D('display:flex;justify-content:space-between;border-top:1.5px solid #2F5F9A;padding-top:14px',tx(HG,18,600,'Next period'),tx(HG,18,700,'about January 9')))+at(28,664,334,btn('My period started','#FF5A4D','#2B0010'),tx(HG,14,550,EST,'#BFE6FF',1.4,'text-align:center;margin-top:14px'))+tabs(HG,'#fff','#8DB4E0','#003372',0),NV)
def b_cal():
    r=''
    for i,(a,b_,n,s) in enumerate([('Dec 12','Jan 8','This cycle',13),('Jan 9','Feb 5','Expected',None),('Nov 14','Dec 11','28 days',None)]):
        r+=D('',D(f'display:flex;justify-content:space-between;margin-bottom:8px',tx(F2,19,800,f'{a} to {b_}',NV),tx(HG,16,600,n,'#3C5A86')),D(f'position:relative;height:146px;border-radius:22px;overflow:hidden;{"opacity:.62" if i==1 else ""}',sea(334,146,112,62,s,('#FF6A4D','#FFC27A'),f'sc{i}',True,13)))
    return phone(at(28,64,334,tx(F2,33,800,'Your cycles',NV,1.1,'letter-spacing:-.03em'))+at(28,124,334,D('display:flex;flex-direction:column;gap:22px',r))+at(28,722,334,key(HG,NV,[('#E8173D','Period'),('#FFD21F','Fertile, estimated')]))+tabs(HG,'#0067C7','#5B7395','#fff'),'#E9F5FF',NV)
def b_log():
    def drum(l,rows): 
        return D('',tx(HG,17,700,l,'#BFE6FF',1.3,'margin-bottom:10px'),D('border-radius:26px;overflow:hidden;background:#003B85',*[D(f'{F2}height:{62 if i==1 else 44}px;display:flex;align-items:center;justify-content:center;font-weight:800;font-size:{29 if i==1 else 19}px;color:{"#fff" if i==1 else "#9CC4F2"};background:{"#E8173D" if i==1 and l=="Started" else "#0094C6" if i==1 else "transparent"}',t) for i,t in enumerate(rows)]))
    return phone(closeb('#003B85','#fff')+at(28,66,280,tx(F2,33,800,'Your last period',lh=1.1,ex='letter-spacing:-.03em'))+at(28,146,334,D('display:flex;flex-direction:column;gap:28px',drum('Started',['Friday, Dec 11','Saturday, Dec 12','Sunday, Dec 13']),drum('Ended',['Tuesday, Dec 15','Wednesday, Dec 16','Thursday, Dec 17'])))+at(28,576,334,tx(F2,26,800,'5 days',lh=1.2,ex='text-align:center'))+at(28,714,334,btn('Save','#FF5A4D','#2B0010'),tx(HG,16,700,'It hasn’t ended yet','#fff',1.4,'text-align:center;margin-top:14px')),NV)
def b_paid(price='$14.99'):
    b='<defs><linearGradient id="bp" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FF3D57"/><stop offset="1" stop-color="#FFB04D"/></linearGradient></defs><rect width="390" height="560" fill="url(#bp)"/>'
    cs=['#FF8A5B','#FFB04D','#FFD166','#7ED6A5','#2CC7B5','#0FB7B0','#00A0C6','#0086C9','#006BC0','#0053A8','#003E8A','#00214F']
    for i,c in enumerate(cs): b+=wave(390,620,270+i*27,64,-3+i*2.3,c)
    return phone(S(390,620,b,st='position:absolute;left:0;top:0')+D(f'position:absolute;left:0;right:0;top:600px;bottom:0;background:{NV}')+closeb('rgba(110,0,30,.35)','#fff')+at(28,70,290,tx(F2,37,800,'Twelve cycles, out to the horizon',lh=1.06,ex='letter-spacing:-.035em'))+at(28,590,334,tx(HG,16.5,600,'Future dates, widgets, patterns and a page for your doctor.',lh=1.38))+at(28,656,334,btn(f'{price}, pay once','#FFE14A',NV))+at(28,728,334,tx(HG,14,600,'Not a subscription. Tracking stays free.','#BFE6FF',1.3,'text-align:center;margin-bottom:22px'),links('#fff',HG,('Not now','Restore','Terms','Privacy'))),NV)
# ============ 3 big day
C3=dict(p=('#E4002B','#FFC4D6'),a=('#FF8FBF','#7A0026'),f=('#1433FF','#FFE600'),b=('#00B796','#002E2A'))
def big(t,s,c,ex=''): return D(f'{F3}font-size:{s}px;font-weight:900;line-height:.8;letter-spacing:-.045em;color:{c};{ex}',t)
def c_open():
    r=''.join(at(0 if i%2==0 else 195,0 if i<2 else 250,195,D(f'height:250px;background:{C3[k][0]};display:flex;align-items:center;justify-content:center;overflow:hidden',big(n,205,C3[k][1]))) for i,(k,n) in enumerate([('p','2'),('a','8'),('f','14'),('b','23')]))
    return phone(r+at(28,530,334,tx(F3,52,900,'What day is it?',lh=.98,ex='letter-spacing:-.02em'),tx(HG,18,550,'Of your cycle, that is. Log two dates a month and you’ll always know.',lh=1.4,ex='margin-top:12px'))+at(28,738,334,btn('Add my last period','#fff','#111')),'#111114')
def c_today():
    b,c=C3['f']
    wk=''.join(D(f'flex:1;height:78px;background:{C3[ph(cd(12 if d<32 else 1,d if d<32 else d-31))][0]};color:{C3[ph(cd(12 if d<32 else 1,d if d<32 else d-31))][1]};{HG}font-size:18px;font-weight:750;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;'+(f'box-shadow:inset 0 -7px 0 {c}' if d==24 else ''),D('font-size:13px;font-weight:600',w),str(d)) for d,w in zip(range(21,28),'MTWTFSS'))
    return phone(at(28,68,280,tx(HG,17,650,'Thursday, December 24',c))+at(322,58,0,ib('gear','Settings','#0A1FB8',c,42))+at(0,132,390,big('13',405,c,'text-align:center;margin-left:-22px'))+at(28,474,334,tx(F3,46,900,'Fertile window',c,1,'letter-spacing:-.015em'),tx(HG,18,600,'Estimated Dec 22 to 27','#fff',1.35,'margin-top:4px'))+at(0,574,390,D('display:flex;border-top:2px solid #fff;border-bottom:2px solid #fff',wk))+at(28,670,334,btn('My period started','#fff','#1433FF',h=54),tx(HG,14,550,EST,'#fff',1.4,'text-align:center;margin-top:8px'))+tabs(HG,c,'#C9D0FF','#0A1FB8',0),b)
def c_cal():
    def f(m,d):
        k=ph(cd(m,d));b,c=C3[k]
        if k=='p' and m==1: b,c='#FFD3DF','#B00022'
        return D(f'width:55.72px;height:66px;background:{b};color:{c};{F3}font-size:31px;font-weight:800;display:flex;align-items:center;justify-content:center;'+('box-shadow:inset 0 0 0 5px #fff' if (m,d)==(12,24) else ''),str(d))
    lg=''.join(D(f'flex:{fl};background:{b};color:{c};height:46px;{HG}font-size:15px;font-weight:750;display:flex;align-items:center;justify-content:center',n) for b,c,n,fl in((*C3['p'],'Period',1),('#FFD3DF','#B00022','Expected',1),(*C3['f'],'Fertile, est.',1.2)))
    return phone(at(28,62,334,tx(F3,54,900,'December','#111114',1))+at(0,136,390,grid(12,f,55.72,66,names=True,nst=f'{HG}font-size:14px;font-weight:700;color:#111114'))+at(28,498,334,tx(F3,54,900,'January','#111114',1))+at(0,568,390,grid(1,f,55.72,66,names=False))+D('position:absolute;left:0;right:0;bottom:84px;display:flex',lg)+tabs(HG,'#1433FF','#5A5A66','#fff'),'#fff','#111114')
def c_log():
    def half(y,l,n,sub,b,c): return at(0,y,390,D(f'height:310px;background:{b};color:{c};position:relative;overflow:hidden',at(28,76 if y==0 else 28,0,tx(HG,20,750,l),tx(HG,17,600,sub,ex='margin-top:3px')),at(128 if y==0 else 168,80 if y==0 else 34,200,big(n,250 if y==0 else 265,c,'text-align:right')),at(26,232,0,D('display:flex;gap:10px',ib('minus','Earlier',c,b,48),ib('plus','Later',c,b,48)))))
    return phone(half(0,'Started','12','Saturday, Dec',*C3['p'])+half(310,'Ended','16','Wednesday, Dec',*C3['a'])+closeb('#9E001E','#fff')+at(28,650,334,tx(F3,30,900,'5 days','#111114',1,'text-align:center'))+at(28,706,334,btn('Save','#111114','#fff'),tx(HG,16,700,'It hasn’t ended yet','#111114',1.4,'text-align:center;margin-top:14px')),'#fff','#111114')
def c_paid(price='$14.99'):
    ks=['p','f','b','a'];ds=['9','6','6','3','1','26','24','21','18','16','13','11']
    g=''.join(D(f'width:97.5px;height:104px;background:{C3[ks[(i+i//4)%4]][0]};color:{C3[ks[(i+i//4)%4]][1]};position:relative',at(9,8,0,tx(HG,14,750,MS[i])),at(0,32,90,big(ds[i],74,C3[ks[(i+i//4)%4]][1],'text-align:right'))) for i in range(12))
    return phone(at(0,0,390,D('display:flex;flex-wrap:wrap;padding-top:112px;background:#111114',g))+closeb('#2A2A30','#fff')+at(28,66,280,tx(HG,18,700,'Expected period starts'))+at(28,452,334,tx(F3,46,900,'Plan the trip. Know the dates.'.replace('trip. ','trip.<br>'),lh=.98,ex='letter-spacing:-.015em'),tx(HG,16.5,550,'Your next 12 periods, plus widgets, patterns and a page for your doctor.','#D9D9E0',1.4,'margin-top:12px'))+at(28,644,334,btn(f'Get every date, {price}','#FFE600','#111'),tx(HG,14.5,600,'One payment, no subscription. Tracking stays free.',lh=1.3,ex='text-align:center;margin-top:16px'))+at(28,770,334,links('#D9D9E0',HG,('Not now','Restore','Terms','Privacy'))),'#111114')
# ============ 4 runs
CO=dict(p='#FF3B30',f='#5B2EFF',e='#FFD0CC')
def runs(m,cw,rh,ph_=38,s=18,today=True,ink='#14121F'):
    def f(mm,d):
        k=ph(cd(mm,d));kk=k if k in 'pf' else None
        col=(mm-1)%12;w=(OFF[mm]+d-1)%7
        L=not kk or ph(cd(mm,d))!=(ph(cd(mm,d-1)) if d>1 else ph((cd(mm,d)-2)%28+1)) or w==0
        R=not kk or k!=ph(cd(mm,d)%28+1) or w==6
        fut=mm!=12
        bg=(CO['e'] if fut else CO['p']) if k=='p' else CO['f'] if k=='f' else 'transparent'
        c='#8F0D05' if k=='p' and fut else '#fff' if kk else ink
        m_=(rh-ph_)/2;g=(cw-ph_)/2
        t=(mm,d)==(12,24) and today
        return D(f'width:{cw}px;height:{rh}px;position:relative;{F4}font-size:{s}px;font-weight:600;color:{ink if t else c}',at(g if L else -0.5,m_,0,D(f'width:{cw-(g if L else -.5)-(g if R else -.5)}px;height:{ph_}px;background:{bg};border-radius:{ph_ if L else 0}px {ph_ if R else 0}px {ph_ if R else 0}px {ph_ if L else 0}px')) if kk else '',at(g+3,m_+3,0,D(f'width:{ph_-6}px;height:{ph_-6}px;border-radius:50%;background:#FFD60A')) if t else '',D('position:absolute;inset:0;display:flex;align-items:center;justify-content:center',str(d)))
    return grid(m,f,cw,rh,nst=f'{F4}font-size:14px;font-weight:600;color:#5D5A70')
def d_open():
    p=[(-60,70,330,'#FF3B30'),(290,70,200,'#FFD0CC'),(-120,160,200,'#FFD60A'),(100,160,360,'#5B2EFF'),(-40,250,90,'#00B86B'),(70,250,250,'#FF3B30'),(340,250,150,'#FFD60A'),(-90,340,330,'#5B2EFF'),(260,340,220,'#00B86B'),(-40,430,150,'#FFD0CC'),(130,430,320,'#FF3B30')]
    return phone(''.join(at(x,y,0,D(f'width:{w}px;height:76px;border-radius:38px;background:{c}')) for x,y,w,c in p)+at(28,546,334,tx(F4,39,700,'Two taps a month',"#14121F",1.05,'letter-spacing:-.03em'),tx(HG,18,500,'Mark the first and last day of your period. The calendar does the rest.','#45425A',1.4,'margin-top:12px'))+at(28,738,334,btn('Add my last period','#14121F','#fff')),'#fff','#14121F')
def d_today(): return phone(at(28,62,334,tx(F4,33,700,'December','#14121F',1.1,'letter-spacing:-.025em'))+at(322,58,0,ib('gear','Settings','#F1EFF7','#14121F',42))+at(20,118,350,runs(12,50,54,44,19))+D(f'position:absolute;left:14px;right:14px;top:470px;height:276px;border-radius:34px;background:{CO["f"]};color:#fff;padding:22px 24px;box-sizing:border-box',D('display:flex;justify-content:space-between;align-items:flex-start',D('',tx(F4,29,700,'Fertile window',lh=1.1,ex='letter-spacing:-.02em'),tx(HG,17,550,'Estimated Dec 22 to 27',lh=1.4,ex='margin-top:4px')),D(f'{F4}background:#FFD60A;color:#14121F;border-radius:24px;padding:8px 15px;font-size:17px;font-weight:700','Day 13')),D('display:flex;justify-content:space-between;margin:18px 0 18px',tx(HG,17,550,'Next period'),tx(HG,17,700,'about January 9')),btn('My period started','#fff',CO['f']),tx(HG,14,550,EST,lh=1.4,ex='text-align:center;margin-top:13px'))+tabs(HG,CO['f'],'#5D5A70','#fff',0),'#fff','#14121F')
def d_cal():
    rows=''
    for m,n,off,ln in((11,'Nov',0,30),(12,'Dec',0,31),(1,'Jan',0,31),(2,'Feb',0,28)):
        per={11:[(14,18)],12:[(12,16)],1:[(9,13)],2:[(6,10)]}[m];fe={11:[(24,29)],12:[(22,27)],1:[(19,24)],2:[(16,21)]}[m]
        bar=''.join(at((a-1)*334/31,8,0,D(f'width:{(b-a+1)*334/31:.1f}px;height:46px;border-radius:23px;background:{(CO["e"] if m in(1,2) else CO["p"]) if k=="p" else CO["f"]};color:{"#8F0D05" if k=="p" and m in(1,2) else "#fff"};{F4}font-size:15px;font-weight:700;display:flex;align-items:center;justify-content:center;white-space:nowrap',f'{a}–{b}')) for k,l in(('p',per),('f',fe)) for a,b in l)
        rows+=D('',D('display:flex;justify-content:space-between',tx(F4,23,700,{11:'November',12:'December',1:'January',2:'February'}[m]),tx(HG,16,600,{11:'28-day cycle',12:'Now',1:'Expected',2:'Expected'}[m],'#5D5A70')),D('position:relative;height:62px;margin-top:6px',at(0,30,334,D('height:2px;background:#DEDBEA')),bar,at(23.5*334/31-9,-5,0,D('width:18px;height:18px;border-radius:50%;background:#FFD60A;box-shadow:0 0 0 3px #fff')) if m==12 else ''))
    return phone(at(28,64,334,tx(F4,33,700,'Your months',lh=1.1,ex='letter-spacing:-.025em'))+at(28,132,334,D('display:flex;flex-direction:column;gap:32px',rows))+at(28,704,334,key(HG,'#14121F',[(CO['p'],'Period'),(CO['e'],'Expected'),(CO['f'],'Fertile, est.')]))+tabs(HG,CO['f'],'#5D5A70','#F7F5FC'),'#fff','#14121F')
def d_log():
    def f(m,d):
        k=12<=d<=16;L=d==12 or (OFF[12]+d-1)%7==0;R=d==16 or (OFF[12]+d-1)%7==6
        return D(f'width:50px;height:54px;position:relative;{F4}font-size:19px;font-weight:600;color:{"#fff" if k else "#14121F" if d<25 else "#8C89A0"}',at(3 if L else -.5,5,0,D(f'width:{50-(3 if L else -.5)-(3 if R else -.5)}px;height:44px;background:{CO["p"]};border-radius:{44 if L else 0}px {44 if R else 0}px {44 if R else 0}px {44 if L else 0}px')) if k else '',D('position:absolute;inset:0;display:flex;align-items:center;justify-content:center',str(d)))
    return phone(closeb('#F1EFF7','#14121F')+at(28,64,290,tx(F4,33,700,'Tap the first day, then the last',lh=1.1,ex='letter-spacing:-.025em'))+at(20,170,350,grid(12,f,50,54,nst=f'{F4}font-size:14px;font-weight:600;color:#5D5A70'))+at(28,548,334,D('display:flex;gap:10px',*[D(f'flex:1;background:#FFECEA;border-radius:24px;padding:16px 18px',tx(HG,15,600,a,'#8F0D05'),tx(F4,22,700,b,lh=1.3)) for a,b in(('Started','Sat, Dec 12'),('Ended','Wed, Dec 16'))]))+at(28,714,334,btn('Save 5 days',CO['p'],'#2B0000'),tx(HG,16,700,'It hasn’t ended yet','#14121F',1.4,'text-align:center;margin-top:14px')),'#fff','#14121F')
def d_paid(price='$14.99'):
    st=[[9],[6],[6],[3],[1,29],[26],[24],[21],[18],[16],[13],[11]];r=''
    for i,s in enumerate(st):
        r+=D('display:flex;align-items:center;height:31px',D(f'{F4}width:44px;font-size:15px;font-weight:700',MS[i]),D('position:relative;width:290px;height:22px',at(0,10,290,D('height:2px;background:#8468FF')),*[at((x-1)*290/31,0,0,D(f'width:{min(5,32-x)*290/31:.0f}px;height:22px;border-radius:11px;background:#FFD60A')) for x in s]))
    return phone(closeb('#4319D8','#fff')+at(28,64,290,tx(F4,36,700,'All of 2027 on one page',lh=1.06,ex='letter-spacing:-.03em'))+at(28,164,334,r)+at(28,552,334,tx(HG,16.5,550,'Every expected period, plus widgets, your patterns and a page for your doctor.',lh=1.4))+at(28,640,334,btn(f'Fill in my year, {price}','#FFD60A','#14121F'),tx(HG,14.5,600,'Pay once. No subscription.',lh=1.3,ex='text-align:center;margin-top:14px'))+at(28,770,334,links('#fff',HG,('Not now','Restore','Terms','Privacy'))),CO['f'])
# ============ 5 ribbon
BL='#17105C';IM='./img/'
def img(n,s,x,y,ex=''): return at(x,y,0,f'<img alt="" src="{IM}{n}.png" style="display:block;width:{s}px;height:{s}px;{ex}">')
GR='linear-gradient(180deg,#FFF 0%,#F1EBFF 60%,#FFE3EC 100%)'
def e_open(): return phone(img('ring2',540,-75,16)+at(28,566,334,tx(F5,40,700,'One loop, always moving',lh=1.03,ex='letter-spacing:-.03em'),tx(HG,18,500,'Log two dates a month and see where you are on it.','#3D3680',1.4,'margin-top:12px'))+at(28,738,334,btn('Add my last period',BL,'#fff')),GR,BL)
def e_today(): return phone(at(28,68,280,tx(HG,17,600,'Thursday, December 24'))+at(322,58,0,ib('gear','Settings','#E6DEFF',BL,42))+img('ring',404,-7,108)+at(95,248,200,tx(F5,88,700,'13',lh=1,ex='text-align:center;letter-spacing:-.05em'),tx(HG,17,600,'day',lh=1,ex='text-align:center'))+at(28,530,334,tx(F5,33,700,'Fertile window',lh=1.1,ex='letter-spacing:-.025em;text-align:center'),tx(HG,18,500,'Estimated Dec 22 to 27<br>Next period about January 9','#3D3680',1.45,'text-align:center;margin-top:6px'))+at(28,658,334,btn('My period started',BL,'#fff'),tx(HG,14,550,EST,'#3D3680',1.4,'text-align:center;margin-top:12px'))+tabs(HG,'#5A25E0','#5E57A0','#fff',0),GR,BL)
GP='linear-gradient(120deg,#E4002B,#FF5A3C)';GF='linear-gradient(120deg,#007C9E,#1F4BFF)'
def e_cal():
    def f(m,d):
        k=ph(cd(m,d));bg=GP if k=='p' else GF if k=='f' else 'transparent'
        if k=='p' and m==1: bg='#FFC9D4'
        return D('width:48px;height:47px;display:flex;align-items:center;justify-content:center',D(f'width:39px;height:39px;border-radius:14px;background:{bg};{F5}font-size:18px;font-weight:700;color:{"#fff" if k in "pf" and not(k=="p" and m==1) else BL};display:flex;align-items:center;justify-content:center;'+('box-shadow:0 0 0 3px #fff,0 0 0 6px #17105C;' if (m,d)==(12,24) else ''),str(d)))
    ns=f'{HG}font-size:13px;font-weight:700;color:#5E57A0'
    return phone(at(28,64,334,tx(F5,34,700,'December',lh=1.1))+at(27,116,336,grid(12,f,48,47,nst=ns))+at(28,440,334,tx(F5,34,700,'January',lh=1.1))+at(27,490,336,grid(1,f,48,47,names=False))+D('position:absolute;left:0;right:0;bottom:84px;background:#FBEBF6;padding:12px 28px',key(HG,BL,[('#E4002B','Period'),('#FFA9BA','Expected'),('#1F6BFF','Fertile, est.')]))+tabs(HG,'#5A25E0','#5E57A0','#fff'),GR,BL)
def e_log():
    a=lambda d,l,v,bg:D(f'border-radius:30px;background:{bg};color:#fff;padding:22px 24px;display:flex;justify-content:space-between;align-items:center',D('',tx(HG,17,600,l),tx(F5,31,700,v,lh=1.2,ex='letter-spacing:-.02em')),D('display:flex;gap:8px',ib('minus','Earlier','#fff',BL,46),ib('plus','Later','#fff',BL,46)))
    return phone(closeb('#E6DEFF',BL)+at(28,64,290,tx(F5,35,700,'Your last period',lh=1.1,ex='letter-spacing:-.025em'))+img('ring0',280,55,126)+at(95,240,200,tx(F5,37,700,'5 days',lh=1.1,ex='text-align:center;letter-spacing:-.03em'))+at(20,440,350,D('display:flex;flex-direction:column;gap:12px',a(0,'Started','Sat, Dec 12','linear-gradient(120deg,#D10028,#E5312B)'),a(0,'Ended','Wed, Dec 16','linear-gradient(120deg,#B81FC0,#D1187E)')))+at(28,714,334,btn('Save',BL,'#fff'),tx(HG,16,700,'It hasn’t ended yet',BL,1.4,'text-align:center;margin-top:14px')),GR,BL)
def e_paid(price='$14.99'):
    r=''.join(img('ring0',s,x,y) for s,x,y in[(150,-20,60),(210,95,30),(150,270,90),(230,-60,190),(250,150,205),(120,335,250)])
    li=''.join(D('display:flex;align-items:center;gap:12px;height:36px',ic('check',21,'#FF9BC4',2.6),tx(HG,17,600,t)) for t in('12 cycles ahead on the calendar','Home and Lock Screen widgets','Patterns and a doctor page'))
    return phone(r+closeb('#30278A','#fff')+at(28,446,334,tx(F5,38,700,'Go around twelve more times',lh=1.04,ex='letter-spacing:-.03em'))+at(28,538,334,li)+at(28,668,334,D('display:flex;align-items:center;justify-content:space-between;background:#fff;border-radius:32px;padding:6px 6px 6px 24px',D('',tx(F5,22,800,price,BL,1.1),tx(HG,13,600,'once, for good','#3D3680',1.2)),D('width:176px',btn('Unlock','#E8005F','#fff',h=52))))+at(28,770,334,links('#D9D3FF',HG,('Not now','Restore','Terms','Privacy'))),BL)
LOOKS={1:('Petals','28 petals, one for each day. Today’s petal is white and longer. Botanical, bold and grown-up.',lambda:[a_open(),a_today(),a_cal(),a_log(),a_paid()]),
2:('Horizon','The month is a landscape. It rises toward the fertile window, and the sun marks today.',lambda:[b_open(),b_today(),b_cal(),b_log(),b_paid()]),
3:('Big day','A poster. The day number fills the screen and the color tells you the part of the cycle.',lambda:[c_open(),c_today(),c_cal(),c_log(),c_paid()]),
4:('Runs','The calendar is the app. Days join into solid color bars you can read at a glance.',lambda:[d_open(),d_today(),d_cal(),d_log(),d_paid()]),
5:('Ribbon','A satin loop in 3D. A white bead travels around it, one day at a time.',lambda:[e_open(),e_today(),e_cal(),e_log(),e_paid()])}
P['minus']='M5 12h14'
