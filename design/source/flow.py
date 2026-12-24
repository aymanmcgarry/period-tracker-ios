from looks import *
from logos import logo
P['face']='M4 8V5.500A1.500 1.500 0 0 1 5.500 4H8M16 4h2.500A1.500 1.500 0 0 1 20 5.500V8M20 16v2.500a1.500 1.500 0 0 1-1.500 1.500H16M8 20H5.500A1.500 1.500 0 0 1 4 18.500V16M9 9v1.500M15 9v1.500M12 9v4h-1M9 15.500c1.800 1.500 4.200 1.500 6 0'
Q='#7A2C52'
def h(t,s=33,c=WN): return tx(F1,s,700,t,c,1.08,'letter-spacing:-.035em')
def p(t,c=Q,s=18,ex=''): return tx(HG,s,500,t,c,1.42,ex)
def under(t,c): return tx(HG,16,700,t,c,1.4,'text-align:center;margin-top:14px')
def back(): return at(24,60,0,ib('back','Back',PK,WN,42))
def tog(on): return D(f'width:52px;height:32px;border-radius:16px;background:{MG if on else "#CDBAC5"};position:relative;flex-shrink:0',at(22 if on else 2,2,0,D('width:28px;height:28px;border-radius:50%;background:#fff')))
def row(a,b='',r_='',last=False): return D(f'display:flex;align-items:center;justify-content:space-between;gap:14px;padding:12px 0;{"" if last else "border-bottom:1.5px solid #F6D3E2"}',D('',tx(HG,17,650,a,WN,1.3),tx(HG,14.5,500,b,Q,1.35,'margin-top:2px') if b else ''),r_)
def length():
    return phone(back()+at(28,128,334,h('How long is your cycle, usually?'),p('From the first day of one period to the first day of the next.',ex='margin-top:12px'))+at(28,330,334,D('display:flex;align-items:center;justify-content:space-between',ib('minus','Shorter',PK,WN,64),D('text-align:center',tx(F1,104,700,'28',MG,1,'letter-spacing:-.06em'),tx(HG,18,650,'days',WN,1)),ib('plus','Longer',PK,WN,64)))+at(28,524,334,D(f'background:{PK};border-radius:20px;padding:16px 20px',p('After two periods, the app uses your own dates instead.',WN,16.5)))+at(28,714,334,btn('Continue',MG,'#fff'),under('I’m not sure',MG)),'#fff',WN)
def fert():
    def opt(t,s,on): return D(f'border-radius:24px;padding:20px;background:{MG if on else PK};color:{"#fff" if on else WN};display:flex;justify-content:space-between;align-items:center;gap:12px',D('',tx(F1,21,700,t,lh=1.2,ex='letter-spacing:-.02em'),tx(HG,16,500,s,lh=1.35,ex='margin-top:5px')),D(f'width:30px;height:30px;border-radius:50%;background:#fff;color:{MG};display:flex;align-items:center;justify-content:center;flex-shrink:0',ic('check',20,w=3)) if on else D(f'width:26px;height:26px;border-radius:50%;box-shadow:inset 0 0 0 2.5px {MG};flex-shrink:0'))
    return phone(back()+at(28,128,334,h('Show your fertile window?'))+at(28,226,334,D('display:flex;flex-direction:column;gap:12px',opt('Yes, show it','Six estimated days between two periods',True),opt('No, just my period','You can change this later',False)))+at(28,476,334,D(f'background:#FFF1CF;border-radius:24px;padding:20px',tx(F1,19,700,'It is an estimate',WN,1.2),p('It comes from your dates alone. Bodies vary, so don’t use it to prevent pregnancy.',WN,16.5,'margin-top:6px')))+at(28,738,334,btn('Show my cycle',MG,'#fff')),'#fff',WN)
def tod(day,title,sub,l,v,cta,date,foot=EST,bg=MG,dn=None,extra='',ask=False,**k):
    dk='#AE0058'
    return phone(at(28,68,250,tx(HG,17,600,date))+at(322,58,0,ib('gear','Settings',dk,'#fff',42))+at(5,112,0,flw(380,day,str(dn or day),'day',**k))+at(28,506,334,tx(F1,33,700,title,lh=1.1,ex='letter-spacing:-.03em'),tx(HG,18,500,sub,'#FFE3EE',1.35,'margin-top:4px'))+at(28,592,334,D('border-top:1.5px solid #F06BAC;padding-top:14px;display:flex;justify-content:space-between',tx(HG,18,600,l),tx(HG,18,700,v)))+at(28,636 if ask else 664,334,btn(cta,'#fff',MG),asklink() if ask else '',D(f'display:flex;justify-content:center;margin-top:{9 if ask else 16}px',tx(HG,14,500,foot,'#FFE3EE')))+extra+tabs(HG,'#fff','#FFB8D8',dk,0),bg)
def asklink(): return D('display:flex;justify-content:center;align-items:center;gap:7px;margin-top:11px',D(f'width:19px;height:19px;border-radius:50%;background:#fff;color:{MG};display:flex;align-items:center;justify-content:center',ic('plus',13,w=3.2)),tx(HG,16,700,'How was today?','#fff'))
def asked(): return tod(3,'Day 3 of your period','Started Saturday, January 9','Usually lasts','5 days','My period ended','Monday, January 11','Tap when it’s over. You can fix dates later.',ask=True)
def note():
    ch=lambda t,on=False:D(f'height:50px;border-radius:18px;display:flex;align-items:center;justify-content:center;background:{"#E5132B" if on else PK};color:{"#fff" if on else WN}',tx(HG,17,700,t))
    g=lambda n,*c:D(f'display:grid;grid-template-columns:repeat({n},1fr);gap:10px;margin:10px 0 18px',*c)
    return sheet(asked(),150,at(28,34,334,h('How was today?',31),p('Tap what fits, or nothing.',ex='margin-top:4px'))+at(28,122,334,tx(HG,17,700,'Flow',WN),g(3,ch('Light'),ch('Medium',True),ch('Heavy')),tx(HG,17,700,'Symptoms',WN),g(2,ch('Cramps',True),ch('Headache'),ch('Backache'),ch('Bloating'),ch('Tired',True),ch('Low mood')),tx(HG,14.5,500,'Kept on this iPhone, never in Apple Health or a widget.',Q,1.4))+at(28,560,334,btn('Save',MG,'#fff'),under('Cancel',MG)))
def docnotes():
    s=doc();a='Entered by the user. No name on this page.';assert a in s
    i=s.index(a);i=s.rindex('<div',0,i)
    s=s[:i]+tx(HG,13.5,600,'Days noted: light flow 8, medium flow 9, heavy flow 4, cramps 7, tired 5.','#1c1c1f',1.4,'margin-top:6px')+s[i:]
    j=s.index('<div style="position:absolute;left:28px;top:638px')
    return s[:j]+at(28,618,334,D('background:#fff;border-radius:20px;padding:4px 18px',row('Add flow and symptoms','',tog(True),True)))+s[j:].replace('top:638px','top:694px',1)
def remind():
    return phone(closeb(PK,WN)+at(28,128,320,h('Want a heads-up?'),p('A quiet note two days before your next period. It never says the word period.',ex='margin-top:12px'))+at(20,300,350,D('border-radius:26px;background:linear-gradient(150deg,#8E1BD1,#D6006C 60%,#FF9A00);padding:44px 14px',D(f'{SYS}background:rgba(255,255,255,.94);border-radius:22px;padding:13px;display:flex;gap:12px;align-items:center;color:#17131a',logo(1,42),D('flex:1',D('display:flex;justify-content:space-between;font-size:15px;font-weight:650',NAME,'<span style="font-weight:400;color:#5f5964">9:00 AM</span>'),D('font-size:15px;margin-top:2px','Two days to go.')))))+at(28,506,334,row('Tell me','',tx(HG,17,700,'2 days before',MG)),row('At','',tx(HG,17,700,'9:00 AM',MG),True))+at(28,714,334,btn('Turn on',MG,'#fff'),under('Not now',MG)),'#fff',WN)
def sysask():
    al=D(f'{SYS}width:300px;background:#F6F5F8;border-radius:30px;padding:22px 18px 16px;box-sizing:border-box;color:#111',D('font-size:18px;font-weight:650;line-height:1.25','“Cyclamen” Would Like to Send You Notifications'),D('font-size:15px;line-height:1.35;margin-top:8px;color:#3c3a42','Notifications may include alerts, sounds and icon badges. These can be configured in Settings.'),D('display:flex;gap:10px;margin-top:18px',*[D(f'flex:1;height:48px;border-radius:24px;display:flex;align-items:center;justify-content:center;font-size:17px;font-weight:600;background:#E2E0E8',t) for t in('Don’t Allow','Allow')]))
    return remind().replace('</div></div><div style="position:absolute;left:0;right:0;top:0;height:54px','</div></div>'+at(0,0,390,D('height:844px;background:rgba(20,0,12,.5);display:flex;align-items:center;justify-content:center',al))+'<div style="position:absolute;left:0;right:0;top:0;height:54px',1)
def sheet(under_,top,*c): return under_.replace('<div style="position:absolute;left:0;right:0;top:0;height:54px',D('position:absolute;inset:0;background:rgba(40,0,22,.55)')+D(f'position:absolute;left:0;right:0;top:{top}px;bottom:0;border-radius:36px 36px 0 0;background:#fff;color:{WN}',D('width:40px;height:5px;border-radius:3px;background:#E2B9CB;margin:10px auto 0'),*c)+'<div style="position:absolute;left:0;right:0;top:0;height:54px',1)
def due(): return tod(28,'Period due soon','Your best guess is tomorrow','Expected','about January 9','My period started','Friday, January 8')
def due2(): return tod(28,'Period due today','Could be a few days either way','Expected','about January 9','My period started','Saturday, January 9','Tap when it starts, today or later.',dn=29)
def startd():
    def ch(t,s,on): return D(f'flex:1;border-radius:20px;padding:14px 0;text-align:center;background:{"#E5132B" if on else PK};color:{"#fff" if on else WN}',tx(HG,15,600,t),tx(F1,21,700,s,lh=1.3))
    return sheet(due2(),470,at(28,34,300,h('When did it start?',29))+at(28,100,334,D('display:flex;gap:10px',ch('Friday','Jan 8',False),ch('Today','Jan 9',True),ch('Other','Pick',False)))+at(28,236,334,btn('Save start date',MG,'#fff'),under('Cancel',MG)))
def during(): return tod(3,'Day 3 of your period','Started Saturday, January 9','Usually lasts','5 days','My period ended','Monday, January 11','Tap when it’s over. You can fix dates later.')
def ended():
    return sheet(tod(5,'Day 5 of your period','Started Saturday, January 9','Usually lasts','5 days','My period ended','Wednesday, January 13',''),400,at(28,34,320,h('Saved. 5 days.',31))+at(28,96,334,row('Started','',tx(HG,17,700,'Sat, Jan 9',WN)),row('Ended','',tx(HG,17,700,'Wed, Jan 13',WN)),row('Next period','',tx(HG,17,700,'about Feb 6',WN),True))+at(28,308,334,btn('Done',MG,'#fff'),under('Change dates',MG)))
def late(): return tod(28,'3 days late','This is common. Cycles shift.','Expected','January 9','My period started','Tuesday, January 12','If you could be pregnant, a test can tell you.',dn=32)
def tl(): return ''
def ahead():
    s=a_cal()
    bar=at(0,672,390,D(f'height:88px;background:{WN};color:#fff;display:flex;align-items:center;justify-content:space-between;padding:0 24px 0 28px',D('',tx(HG,17,700,'February and later',lh=1.3),tx(HG,14.5,500,'See the next 12 months','#FFD0E4')),D(f'background:#FFB81C;color:{WN};border-radius:22px;height:44px;padding:0 18px;display:flex;align-items:center;{HG}font-size:16px;font-weight:700','Look ahead')))
    return s.replace(f'<div style="position:absolute;left:0;right:0;bottom:0;height:84px;background:#fff',bar+f'<div style="position:absolute;left:0;right:0;bottom:0;height:84px;background:#fff')
def older():
    def opt(i,t,s): return D(f'display:flex;gap:16px;align-items:center;background:{PK};border-radius:24px;padding:18px 18px',D(f'width:50px;height:50px;border-radius:16px;background:{MG};color:#fff;display:flex;align-items:center;justify-content:center;flex-shrink:0',ic(i,27)),D('',tx(F1,19,700,t,WN,1.2,'letter-spacing:-.02em'),tx(HG,15.5,500,s,Q,1.35,'margin-top:4px')))
    return phone(closeb(PK,WN)+at(28,128,320,h('Add older periods'),p('Two or three past periods make the estimates yours, not an average.',ex='margin-top:12px'))+at(28,290,334,D('display:flex;flex-direction:column;gap:12px',opt('heart','Read from Apple Health','Many period apps save dates there'),opt('cal','Tap them in','Scroll back and mark the days'),opt('note','Open a saved copy','A file from your old iPhone')))+at(28,650,334,D('background:#FFF1CF;border-radius:20px;padding:14px 18px',tx(HG,16,600,'Apple asks first, and you pick what to share.',WN,1.38)))+at(28,758,334,under('Skip for now',MG)),'#fff',WN)
def edit():
    return sheet(a_cal(),390,at(28,34,300,h('Dec 12 to 16',31),p('5 days',ex='margin-top:4px'))+at(28,140,334,D('display:flex;flex-direction:column;gap:10px',field(HG,'Started','Sat, Dec 12',PK,WN,Q),field(HG,'Ended','Wed, Dec 16',PK,WN,Q)))+at(28,306,334,btn('Save changes',MG,'#fff'),under('Delete this period','#B00020')))
def year():
    st=[[9],[6],[6],[3],[1,29],[26],[24],[21],[18],[16],[13],[11]];r=''
    for i,m in enumerate(MS):
        import calendar
        dl=calendar.monthrange(2027,i+1)[1];o=(calendar.monthrange(2027,i+1)[0]+1)%7
        ds={x+j for x in st[i] for j in range(5)};
        if i==5: ds|=set()
        if i>0:
            pl=calendar.monthrange(2027,i)[1]; ds|={x+j-pl for x in st[i-1] for j in range(5) if x+j>pl}
        soft=.95-.05*i
        g=''.join(D('width:14px;height:14px') for _ in range(o))+''.join(D(f'width:14px;height:14px;display:flex;align-items:center;justify-content:center',D(f'width:{12 if d in ds else 4}px;height:{12 if d in ds else 4}px;border-radius:50%;background:{"#FF3B4E" if d in ds else "#B5648C"};opacity:{soft if d in ds else 1:.2f}')) for d in range(1,dl+1))
        r+=D('width:98px',tx(HG,15,700,m,'#fff',1.3,'margin-bottom:4px'),D('display:flex;flex-wrap:wrap;width:98px;height:86px',g))
    return phone(at(28,64,334,tx(F1,33,700,'2027',lh=1.1,ex='letter-spacing:-.03em'),tx(HG,16,500,'Expected periods. Paler months are less certain.','#FFD0E4',1.4,'margin-top:4px'))+at(28,172,334,D('display:flex;flex-wrap:wrap;justify-content:space-between;row-gap:28px',r))+tabs(HG,'#fff','#D99BB9','#6B0A40',1),WN)
def patt():
    st=lambda a,l:D(f'flex:1;background:#fff;border-radius:22px;padding:15px 16px',tx(F1,30,700,a,MG,1.1,'letter-spacing:-.03em'),tx(HG,14.5,600,l,Q,1.3,'margin-top:3px'))
    fl=D('position:relative;width:116px;height:116px;flex-shrink:0',flower(116,0,per=5,f0=15,f1=14,mark=False,inner=.4),at(0,44,116,tx(F1,21,700,'28',WN,1.3,'text-align:center')))
    rep=D('background:#fff;border-radius:26px;padding:18px',D('display:flex;gap:16px;align-items:center;margin-bottom:12px',fl,D('',tx(F1,21,700,'Your last cycle',WN,1.2,'letter-spacing:-.02em'),tx(HG,15,600,'Nov 14 to Dec 11',Q,1.4,'margin-top:4px'),tx(HG,18,700,'28 days',MG,1.4))),*[tx(HG,16,500,t,WN,1.35,'margin-top:7px') for t in('The same as your usual.','Your period lasted 5 days, your usual.','Your next period came on the expected day.','Within your recent range of 27 to 29 days.')])
    v=[('Jul',27),('Aug',29),('Sep',29)]
    b=''.join(D('display:flex;align-items:center;gap:12px;height:38px',tx(HG,16,600,m,WN,1,'width:36px'),D(f'width:{(x-14)*14}px;height:26px;border-radius:13px;background:linear-gradient(90deg,#E5132B 0 {4.4*14*.75:.0f}px,#FF8FC0 0 100%)'),tx(HG,17,700,str(x),WN)) for m,x in v)
    return phone(at(28,64,334,h('Your patterns',31))+at(28,120,334,rep)+at(28,428,334,under('All 5 cycle reports',MG))+at(28,484,334,D('display:flex;gap:10px',st('27–29','days, cycle'),st('5','days, period')))+at(28,596,334,D('background:#fff;border-radius:26px;padding:18px',tx(HG,17,700,'Your last 5 cycles, in days',WN,1.3,'margin-bottom:8px'),b))+tabs(HG,MG,'#8A3560','#fff',2),PK,WN)
def newmonth():
    from fl import pal
    def r(n,d,on=False,last=False): return D(f'display:flex;align-items:center;gap:14px;padding:6px 0;{"" if last else "border-bottom:1.5px solid #F6D3E2"}',flower(58,0,mark=False,pal=pal(n)),D('flex:1',tx(HG,18,700,n,WN,1.3),tx(HG,15,500,d,Q,1.3) if d else ''),D(f'width:26px;height:26px;border-radius:50%;background:{MG};color:#fff;display:flex;align-items:center;justify-content:center',S(16,16,'<path d="M3 8.500l3.500 3.500L13 5" fill="none" stroke="#fff" stroke-width="2.400" stroke-linecap="round" stroke-linejoin="round"/>')) if on else '')
    c=lambda t,*x:tx(F1,21,700,t,WN,1.2,'letter-spacing:-.02em;margin:16px 8px 9px')+D('background:#fff;border-radius:24px;padding:2px 16px',*x)
    return phone(closeb('#fff',WN)+at(28,64,290,h('New each month',31))+at(20,114,350,tx(HG,16,500,'Each monthly update adds one flower color. A report comes after each cycle.',Q,1.4,'margin:0 8px'),c('Newest',r('Iris','',True,True)),c('Earlier',r('Cyclamen','',False,True))),PK,WN)
def doc():
    rows=[('Dec 12','Dec 16','5','Now'),('Nov 14','Nov 18','5','28'),('Oct 17','Oct 21','5','28'),('Sep 18','Sep 22','5','29'),('Aug 20','Aug 24','5','29'),('Jul 24','Jul 28','5','27')]
    t=''.join(D(f'display:flex;border-bottom:1px solid #ddd;padding:7px 0;{HG}font-size:13.5px;color:#1c1c1f;font-weight:{700 if i==0 else 500}',*[D('flex:1',c) for c in r_]) for i,r_ in enumerate([('Start','End','Days','Cycle')]+rows))
    pg=D('background:#fff;border-radius:6px;height:470px;padding:24px 22px;box-sizing:border-box;box-shadow:0 18px 40px -20px rgba(74,0,40,.5)',tx(F1,21,700,'Menstrual history',"#1c1c1f",1.2),tx(HG,13,500,'July 24 to December 24, 2026','#55525a',1.4,'margin-bottom:14px'),t,tx(HG,13.5,600,'Cycle length 27 to 29 days. Period 5 days.','#1c1c1f',1.4,'margin-top:16px'),tx(HG,12.5,500,'Entered by the user. No name on this page.','#55525a',1.4,'margin-top:4px'))
    return phone(closeb('#fff',WN)+at(28,64,280,h('For your doctor',31))+at(28,132,334,pg)+at(28,638,334,btn('Share or print',MG,'#fff'),p('The page is made on your iPhone. You choose where it goes.',Q,15,'text-align:center;margin-top:14px')),PK,WN)
def widgets():
    sm=wbox(158,158,MG,at(-24,28,0,flower(150,13,inner=.2)),at(96,14,54,tx(F1,30,700,'13','#fff',1,'text-align:right;letter-spacing:-.04em'),tx(HG,12,650,'day','#fff',1.2,'text-align:right')))
    md=wbox(338,158,PK,at(-16,-2,0,flower(162,13,inner=.2)),at(152,30,176,tx(F1,24,700,'Day 13',WN,1.1,'letter-spacing:-.03em'),tx(HG,15,600,'16 days to go',Q,1.35,'margin-top:4px'),tx(HG,15,600,'about January 9',Q,1.35)))
    return home('linear-gradient(160deg,#FF9A5C,#E0218A 45%,#5B1BB8)',md,sm,NAME)
def settings():
    chev=ic('chev',18,Q)
    c=lambda *r:D('background:#fff;border-radius:24px;padding:3px 18px',*r)
    return phone(closeb('#fff',WN)+at(28,64,280,h('Settings',31))+at(20,122,350,D('display:flex;flex-direction:column;gap:12px',c(row('Lock with Face ID','',tog(True)),row('Show fertile window','',tog(True)),row('Reminder','2 days before, 9:00 AM',tog(True),True)),c(row('Apple Health','Read and save period dates',tog(False)),row('Save a copy','A file you keep, to move phones',chev),row('Delete everything','Erases every date in this app',chev,True)),c(row('How estimates work','',chev),row('New each month','Flower colors and cycle reports',chev),row('Cyclamen Plus','12 months, widgets, patterns, reports',chev),row('Restore purchase','',chev,True)))),PK,WN)
def how():
    q=lambda t,s:D('margin-bottom:18px',tx(F1,19,700,t,WN,1.25,'letter-spacing:-.015em'),p(s,Q,16,'margin-top:4px'))
    return phone(back()+at(28,122,334,h('How estimates work',31))+at(28,186,334,q('Next period','Your last start date plus your average cycle, from up to six recent cycles.'),q('Fertile window','Six days, ending about 13 days before your next expected period. If your cycles vary, it gets wider.'),q('What it can’t know','It can’t see ovulation. Illness, stress, birth control and pregnancy all change the dates.'),q('See a doctor if','A period lasts over 8 days, cycles run under 24 or over 38 days, or your periods stop.'))+at(28,690,334,D('background:#FFF1CF;border-radius:20px;padding:14px 18px',tx(HG,16,650,'Not birth control, and not medical advice.',WN,1.35,'text-align:center'))),'#fff',WN)
def lock(): return phone(at(-95,130,0,flw(580,0,mark=False))+at(28,64,334,tx(F1,31,700,'Locked',lh=1.1,ex='text-align:center;letter-spacing:-.03em'))+at(171,396,0,D('width:48px;height:48px;color:#fff',ic('face',48,w=1.6)))+at(28,738,334,btn('Unlock with Face ID','#fff',MG)),MG)
def planrow(): return D('background:#fff;border-radius:24px;padding:14px;display:flex;align-items:center;gap:14px',D(f'width:46px;height:46px;border-radius:15px;background:{MG};color:#fff;display:flex;align-items:center;justify-content:center;flex-shrink:0',ic('bag',24)),D('flex:1',tx(HG,18,700,'Plan around it',WN,1.25),tx(HG,15,500,'Will a trip or a wedding land on your period?',Q,1.3)))
def calplan():
    s=a_cal();i=s.index('January</div>');j=s.rindex('<div style="position:absolute;left:28px;top:452px',0,i);k=s.index('<div style="position:absolute;left:0;right:0;bottom:84px',j)
    return s[:j]+at(20,430,350,planrow())+at(28,560,334,tx(F1,31,700,'January',WN,1.1,'letter-spacing:-.03em'))+at(27,604,336,grid(1,a_cell(),48,46,names=False))+s[k:]
def plan(a,b,rng,title,detail,others):
    def c(m,d):
        on=a<=d<=b;ex=9<=d<=13
        dot=D(f'width:37px;height:37px;border-radius:50%;box-sizing:border-box;display:flex;align-items:center;justify-content:center;background:{WN if on else "#FFC2C9" if ex else "transparent"};{"" if on or not ex else "border:1.2px dashed #B8324A;"}',str(d))
        return D(f'width:46px;height:44px;display:flex;align-items:center;justify-content:center;{HG}font-size:17px;font-weight:700;color:{"#fff" if on else "#8E1027" if ex else WN}',dot)
    cal=D('background:#fff;border-radius:26px;padding:16px;box-sizing:border-box;height:352px',D('display:flex;align-items:center;gap:10px;margin-bottom:10px',tx(F1,20,700,'January 2027',WN,1.2,'flex:1'),ib('back','Month before',PK,WN,40),D('transform:scaleX(-1)',ib('back','Month after',PK,WN,40))),grid(1,c,46,44,nst=f'{HG}font-size:13px;font-weight:700;color:#8A3560'))
    res=D('background:#fff;border-radius:26px;padding:20px;box-sizing:border-box',tx(HG,16,700,rng,MG,1.3),tx(F1,26,700,title,WN,1.15,'letter-spacing:-.027em;margin-top:6px'),tx(HG,16.5,500,detail,Q,1.35,'margin-top:6px'),*( [tx(HG,16,700,'Nearest dates that look clear',WN,1.3,'margin:12px 0 8px')]+[btn(o,WN,'#fff','margin-bottom:8px',h=50) for o in others] if others else []),tx(HG,14.5,600,'An estimate, not birth control.',Q,1.3,'margin-top:8px'))
    return phone(at(28,64,280,h('Plan around it',31))+closeb('#fff',WN)+at(28,114,334,tx(HG,16,500,'Tap the first and last day of a trip, a wedding or anything else.',Q,1.35))+at(18,170,354,cal)+at(18,536,354,res),PK,WN)
def flow(B,cell,board):
    R=[('Set up, once',[('First open','One button. No account, no questions about you.',a_open),('Last period','Tap the first and last day. Or say it hasn’t ended yet.',a_log),('Usual length','Starts at 28. “Not sure” is fine, the app learns.',length),('Fertile window, or not','A real choice, with the warning before the first estimate.',fert),('Today','The answer: day, fertile window, next period.',a_today)]),
    ('Reminder and calendar',[('Reminder offer','Asked only after they’ve seen the answer. Free.',remind),('iPhone asks','Apple’s own prompt, only if they tapped Turn on.',sysask),('Calendar','Past periods, this window and the next expected period. Free.',a_cal),('Add older periods','Optional. From Apple Health, by hand, or from a saved copy.',older),('Fix a past period','Tap any period to change or delete it.',edit)]),
    ('Every month: two taps',[('Period due','The button waits. Nothing is logged by itself.',due2),('If it’s late','Calm words, no alarm, no guess about why.',late),('Log the start','Today is already picked. Earlier days are one tap away.',startd),('During the period','The same button now says ended.',during),('Log the end','Both dates shown, with the next estimate.',ended)]),
    ('Cyclamen Plus, $4.99 a month',[('Look further ahead','The next period is free. The 12 months ahead are paid.',ahead),('Paid screen','Opens when they ask for something in the plan, and once by itself on a later visit.',a_paid),('Year ahead','Later months are paler because they are less certain.',year),('Patterns and cycle report','After each cycle, a report next to their own earlier ones.',patt),('Doctor page (free)','One page, no name on it, made on the phone. No plan needed.',doc)]),
    ('Around the app',[('Widgets (in Plus)','“16 days to go” and never the word period.',widgets),('Settings (free)','Lock, Health, copy, delete. Privacy is never paid.',settings),('How estimates work (free)','The method and its limits, in plain words.',how),('New each month','Each monthly update brings one more flower color.',newmonth),('Locked (free)','Face ID opens it. The petals show no dates.',lock)]),
    ('Plan around it (new)',[('From Calendar','One row under this month.',calplan),('A likely clash','The answer first, then the nearest dates that look clear.',lambda:plan(9,12,'Jan 9 to 12','Your period is likely then','Expected Jan 9 to 13.',('Jan 2 to 5','Jan 17 to 20'))),('Clear','Room is left for an early or late period.',lambda:plan(17,20,'Jan 17 to 20','Looks clear','No period is expected then, even if it comes a little early or late.',()))]),
    ('How was today? (new, free)',[('From Today','One line under the main button. Skipping it costs nothing.',asked),('Flow and symptoms','Flow is only asked during a period. The app counts, it never says what a symptom means.',note),('On the doctor page','The counts can be added with one switch, or left out.',docnotes)])]
    n=0;y=0;W=60*2+5*412+4*42;H=60*2+70+52+866+100
    for i,(t,ss) in enumerate(R):
        cs=[]
        for a,b_,f in ss: n+=1;cs.append(cell(a,f(),b_,n))
        B[f'Flow{i+1}.dc.html']=(f'{i+1}. {t}',W,H,board(W,H,D('display:flex;flex-direction:column;gap:30px',D('font-size:40px;line-height:40px;font-weight:700;letter-spacing:-.02em',t),D('display:flex;gap:42px',*cs))),'flow',y);y+=H+140
