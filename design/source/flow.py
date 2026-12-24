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
    return phone(back()+at(28,128,334,h('Show your fertile window?'))+at(28,226,334,D('display:flex;flex-direction:column;gap:12px',opt('Yes, show it','The six days you’re most likely to get pregnant',True),opt('No, just my period','You can change this later',False)))+at(28,476,334,D(f'background:#FFF1CF;border-radius:24px;padding:20px',tx(F1,19,700,'It is an estimate',WN,1.2),p('It comes from your dates alone. Bodies vary, so don’t use it to prevent pregnancy.',WN,16.5,'margin-top:6px')))+at(28,738,334,btn('Show my cycle',MG,'#fff')),'#fff',WN)
def tod(day,title,sub,l,v,cta,date,foot=EST,bg=MG,dn=None,extra='',**k):
    dk='#AE0058'
    return phone(at(28,68,250,tx(HG,17,600,date))+at(322,58,0,ib('gear','Settings',dk,'#fff',42))+at(5,112,0,flw(380,day,str(dn or day),'day',**k))+at(28,506,334,tx(F1,33,700,title,lh=1.1,ex='letter-spacing:-.03em'),tx(HG,18,500,sub,'#FFE3EE',1.35,'margin-top:4px'))+at(28,592,334,D('border-top:1.5px solid #F06BAC;padding-top:14px;display:flex;justify-content:space-between',tx(HG,18,600,l),tx(HG,18,700,v)))+at(28,664,334,btn(cta,'#fff',MG),D('display:flex;justify-content:center;margin-top:16px',tx(HG,14,500,foot,'#FFE3EE')))+extra+tabs(HG,'#fff','#FFB8D8',dk,0),bg)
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
    v=[('Jul',27),('Aug',29),('Sep',29),('Oct',28),('Nov',28)]
    b=''.join(D('display:flex;align-items:center;gap:12px;height:42px',tx(HG,16,600,m,WN,1,'width:36px'),D(f'width:{(x-14)*15}px;height:26px;border-radius:13px;background:linear-gradient(90deg,#E5132B 0 {4.4*15*.75:.0f}px,#FF8FC0 0 100%)'),tx(HG,17,700,str(x),WN)) for m,x in v)
    st=lambda a,l:D(f'flex:1;background:#fff;border-radius:22px;padding:15px 16px',tx(F1,30,700,a,MG,1.1,'letter-spacing:-.03em'),tx(HG,14.5,600,l,Q,1.3,'margin-top:3px'))
    return phone(at(28,64,334,h('Your patterns',31))+at(28,124,334,D('display:flex;gap:10px',st('27–29','days, cycle'),st('5','days, period')))+at(28,240,334,D('background:#fff;border-radius:26px;padding:18px 18px 16px',tx(HG,17,700,'Your last five cycles, in days',WN,1.3,'margin-bottom:8px'),b))+at(28,526,334,D(f'background:#FFF1CF;border-radius:22px;padding:14px 18px',tx(HG,16,600,'Your cycles are close in length, so your estimates are steadier.',WN,1.38)))+at(28,656,334,btn('Page for my doctor',WN,'#fff'))+tabs(HG,MG,'#8A3560','#fff',2),PK,WN)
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
    return phone(closeb('#fff',WN)+at(28,64,280,h('Settings',31))+at(20,122,350,D('display:flex;flex-direction:column;gap:12px',c(row('Lock with Face ID','',tog(True)),row('Show fertile window','',tog(True)),row('Reminder','2 days before, 9:00 AM',tog(True),True)),c(row('Apple Health','Read and save period dates',tog(False)),row('Save a copy','A file you keep, to move phones',chev),row('Delete everything','Erases every date in this app',chev,True)),c(row('How estimates work','',chev),row('Restore purchase','',chev,True))))+at(28,744,334,tx(HG,15,600,'Your dates live on this iPhone. We never see them.',WN,1.4,'text-align:center')),PK,WN)
def how():
    q=lambda t,s:D('margin-bottom:18px',tx(F1,19,700,t,WN,1.25,'letter-spacing:-.015em'),p(s,Q,16,'margin-top:4px'))
    return phone(back()+at(28,122,334,h('How estimates work',31))+at(28,186,334,q('Next period','Your last start date plus your average cycle, from up to six recent cycles.'),q('Fertile window','Six days, ending about 13 days before your next expected period. If your cycles vary, it gets wider.'),q('What it can’t know','It can’t see ovulation. Illness, stress, birth control and pregnancy all change the dates.'),q('See a doctor if','A period lasts over 7 days, cycles run under 21 or over 35 days, or your periods stop.'))+at(28,690,334,D('background:#FFF1CF;border-radius:20px;padding:14px 18px',tx(HG,16,650,'Not birth control, and not medical advice.',WN,1.35,'text-align:center'))),'#fff',WN)
def lock(): return phone(at(-95,130,0,flw(580,0,mark=False))+at(28,64,334,tx(F1,31,700,'Locked',lh=1.1,ex='text-align:center;letter-spacing:-.03em'))+at(171,396,0,D('width:48px;height:48px;color:#fff',ic('face',48,w=1.6)))+at(28,738,334,btn('Unlock with Face ID','#fff',MG)),MG)
def flow(B,cell,board):
    R=[('Set up, once',[('First open','One button. No account, no questions about you.',a_open),('Last period','Tap the first and last day. Or say it hasn’t ended yet.',a_log),('Usual length','Starts at 28. “Not sure” is fine, the app learns.',length),('Fertile window, or not','A real choice, with the warning before the first estimate.',fert),('Today','The answer: day, fertile window, next period.',a_today)]),
    ('Reminder and calendar',[('Reminder offer','Asked only after they’ve seen the answer. Free.',remind),('iPhone asks','Apple’s own prompt, only if they tapped Turn on.',sysask),('Calendar','Past periods, this window and the next expected period. Free.',a_cal),('Add older periods','Optional. From Apple Health, by hand, or from a saved copy.',older),('Fix a past period','Tap any period to change or delete it.',edit)]),
    ('Every month: two taps',[('Period due','The button waits. Nothing is logged by itself.',due2),('If it’s late','Calm words, no alarm, no guess about why.',late),('Log the start','Today is already picked. Earlier days are one tap away.',startd),('During the period','The same button now says ended.',during),('Log the end','Both dates shown, with the next estimate.',ended)]),
    ('Paid, once',[('Look further ahead','The next period is free. The 12 months ahead are paid.',ahead),('Paid screen','Opens only when they ask for a paid thing.',a_paid),('Year ahead','Later months are paler because they are less certain.',year),('Patterns','Cycle and period length, in plain numbers.',patt),('Doctor page','One page, no name on it, made on the phone.',doc)]),
    ('Around the app',[('Widgets (paid)','“16 days to go” and never the word period.',widgets),('Settings (free)','Lock, Health, copy, delete. Privacy is never paid.',settings),('How estimates work (free)','The method and its limits, in plain words.',how),('Locked (free)','Face ID opens it. The petals show no dates.',lock)])]
    n=0;y=0;W=60*2+5*412+4*42;H=60*2+70+52+866+100
    for i,(t,ss) in enumerate(R):
        cs=[]
        for a,b_,f in ss: n+=1;cs.append(cell(a,f(),b_,n))
        B[f'Flow{i+1}.dc.html']=(f'{i+1}. {t}',W,H,board(W,H,D('display:flex;flex-direction:column;gap:30px',D('font-size:40px;line-height:40px;font-weight:700;letter-spacing:-.02em',t),D('display:flex;gap:42px',*cs))),'flow',y);y+=H+140
