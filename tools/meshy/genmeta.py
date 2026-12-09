import json,re,sys
S="/tmp/claude-0/-home-user-Shadowrend/22e539d5-6142-5eff-b1dd-f14597d13526/scratchpad"
P="/home/user/Shadowrend/godot/assets/models/models_meta.json"
def A(clip,f,t,r,step=.3,**k):
    d={"clip":clip,"from":f,"to":t,"release":r,"step":step}; d.update(k); return d
T={
'RHS':A('Right_Hand_Sword_Slash',.1,1.35,.55,.4,sweep=1),
'CS':A('Charged_Slash',.92,2.05,1.18,.4,sweep=-1),
'HHS':A('Heavy_Hammer_Swing',.5,1.83,1.55,.3),
'AXS':A('Axe_Spin_Attack',.15,1.6,.9,.4,sweep=-1),
'RS1':A('Reaping_Swing',2.2,2.95,2.56,.4),
'RS2':A('Reaping_Swing',3.85,4.6,4.12,.4,sweep=-1),
'CUS':A('Charged_Upward_Slash',.5,1.75,1.03,.4),
'TS':A('Thrust_Slash',.35,1.3,.76,.5),
'C7':A('mage_soell_cast_7',.35,2.3,.86,.35,cut=[1.05,1.5]),
'C4':A('mage_soell_cast_4',.1,1.2,.55,.3),
'CSC1':A('Charged_Spell_Cast_1',1.5,3.75,1.95,.3,cut=[2.1,2.85]),
'C3':A('mage_soell_cast_3',.7,3.15,.97,.3,cut=[1.1,2.6]),
'CSC':A('Charged_Spell_Cast',.2,1.5,.62,.3,cut=[.85,1.35]),
'C6':A('mage_soell_cast_6',.15,2.1,.88,.3,cut=[1.15,1.35]),
'C2':A('mage_soell_cast_2',.2,1.9,1.25,.3),
'C5a':A('mage_soell_cast_5',3.6,4.7,4.2,.2),
'C5b':A('mage_soell_cast_5',9.2,10.9,10.0,.2),
'GS':A('Charged_Ground_Slam',.15,2.6,1.67,.2,cut=[.5,1.25]),
'OST':A('Over_Shoulder_Throw',.3,1.3,.88,.3),
'BP':A('baseball_pitching',.8,2.3,1.55,.3),
'GTD':A('Grip_and_Throw_Down',.4,4.2,3.45,.3,cut=[1.0,3.1]),
'DSL':A('Draw_and_Shoot_Left',.2,2.8,1.4,.2,cut=[1.65,2.5],yaw=-80),
'CQD':A('Cowboy_Quick_Draw_Shooting',1.9,4.6,2.5,.2,cut=[2.7,3.9]),
'ARC':A('Archery_Shot_1',0,1.0,1.27,0,then=['Archery_Shot_3',0,.67],yaw=-85),
'ARCq':A('Archery_Shot_1',.45,1.0,.82,0,then=['Archery_Shot_3',0,.67],yaw=-85),
'AIM':A('Archery_Shot_2',0,.35,.62,0,then=['Archery_Shot_3',0,.67],yaw=-85),
'SL':A('Archery_Shot_3',0,.67,.27,0,yaw=-85),
'SK3':A('Skill_03',.4,1.6,.62,.4),
}
GUN=[0,5,2,-90,0,0,0.6]
UP=lambda s:[0,6,0,180,0,0,s]
SW=[-3.5,3.8,3.5,0,45,0,0.55]; HV=[-3.5,3.8,3.5,0,45,0,0.6]
H={ # idle, attacks, extra
'savasci':('Idle',['RHS','CS'],{'handWeapon':'pala','handXf':[-3.5,3.8,3.5,0,45,0,0.7],'handRest':[165, 8, 0, 0]}),
'kralice':('Idle_9',['RHS','CS'],{'handWeapon':'tackilic','handXf':SW,'handRest':[170, 6, 0, 0]}),
'sovalye':('Idle_9',['RHS','CS'],{'handWeapon':'yemin','handXf':SW,'handRest':[170, 6, 0, 0]}),
'ejder':('Idle',['RHS','CS'],{'handWeapon':'ejderkilic','handXf':SW,'handRest':[168, 6, 0, 0]}),
'cellat':('Idle',['HHS','RHS'],{'handWeapon':'satir','handXf':HV,'handRest':[160, 8, 0, 0]}),
'demirhan':('Idle',['HHS','CUS'],{'handWeapon':'cekic','handXf':HV,'handRest':[168, 6, 0, 0]}),
'baltaci':('Idle',['HHS','CUS'],{'handWeapon':'balta','handXf':HV,'handRest':[165, 6, 0, 0]}),
'mezarci':('Idle',['HHS','CS'],{'handWeapon':'kurek','handXf':HV,'handRest':[168, 4, 0, 0]}),
'tirpanci':('Idle',['RS1','RS2','HHS'],{'handWeapon':'tirpan','handXf':[-15,3.8,15,0,45,0,0.85],'handRest':[14, -4, 0, -90]}),
'mizrakci':('Idle_9',['TS','CUS'],{'handWeapon':'mizrak','handXf':[-18,3.8,18,0,45,0,0.85],'handRest':[16, -6, -10, 0]}),
'kamci':('Idle_9',['RHS','CUS'],{'handWeapon':'kamci','handModel':'kamci_el','handXf':[0,5,0,0,0,0,1.15],'handUpright':True,'handOut':22}),
'okcu':('Idle_9',['ARC','ARCq'],{'handWeapon':'yay','handSide':'L','srcBone':'LeftHand','handXf':[0,4,5,90,0,0,1]}),
'avci':('Idle_9',['AIM'],{'handWeapon':'arbalet','handXf':[0,6,0,90,0,0,0.6],'handSide':'L','srcBone':'LeftHand'}),
'sapanci':('Idle_9',['SL','OST'],{'handWeapon':'sapan','handXf':[0,6,0,-90,0,0,1],'handSide':'L','srcBone':'LeftHand'}),
'bumerang':('Idle_9',['OST','BP'],{'handWeapon':'bumerang','handModel':'bumerang_el','handXf':[0,5,0,0,0,0,0.65],'handUpright':True,'handThrow':True,'handOut':12}),
'barutcu':('Idle_9',['CQD','DSL'],{'handWeapon':'barut','handXf':[0,5,2,-90,0,0,0.6],'handRest':[-90, 40, -2, 25]}),
'korsan':('Idle_9',['C4','DSL'],{'handWeapon':'topatar','handModel':'barut','handXf':[0,5,2,-90,0,0,0.6]}),
'simyaci':('Idle_9',['OST','GTD'],{'handWeapon':'iksir','handXf':[0,6,0,180,0,0,0.6],'handThrow':True}),
'tuzakci':('Idle_9',['GTD','OST'],{'handWeapon':'tuzak','handModel':'tuzak_el','handXf':[0,5,0,0,0,0,0.7],'handUpright':True,'handOut':0,'handThrow':True}),
'zincirci':('Idle_9',['OST','BP'],{'handWeapon':'zincir','handModel':'zincir_el','handXf':[0,5,0,0,0,0,1.15],'handUpright':True,'handThrow':True}),
'falci':('Idle_9',['C4','DSL'],{'handWeapon':'tarot','handModel':'tarot_el','handXf':[0,5,0,0,0,0,1.2],'handUpright':True,'handSide':'L','srcBone':'LeftHand'}),
'gulcadi':('Idle_9',['C4','C7'],{'handWeapon':'gul','handXf':[0,5,0,0,0,0,0.55],'handUpright':True}),
'gokalev':('Idle_9',['C7','CSC'],{}),
'fenerci':('Idle_9',['C3','C4'],{'handWeapon':'fener','handXf':[0,6,0,180,0,0,0.8],'handSide':'L','srcBone':'LeftHand'}),
'zehra':('Idle_9',['CSC1','C5a'],{'handWeapon':'kazan','handXf':[0,6,0,0,0,0,0.8],'handSide':'L','srcBone':'LeftHand'}),
'prizma':('Idle_9',['C7','C6'],{'handWeapon':'prizma','handXf':[0,5,0,0,0,0,0.6],'handUpright':True}),
'zaman':('Idle_9',['C5a','C5b'],{}),
'kuzgun':('Idle_9',['CSC','C4'],{'handWeapon':'kuzgun','handXf':[0,5,0,0,0,0,0.6],'handUpright':True}),
'kukla':('Idle_9',['C5a','C3'],{'handWeapon':'ip','handXf':[0,6,0,180,0,0,1]}),
'karadelik':('Idle_9',['CSC1','C3'],{}),
'kemik':('Idle_9',['GS','C7'],{'handWeapon':'kemik','handXf':[0,5,0,0,0,0,0.6],'handUpright':True}),
'ayaz':('Idle_9',['C7','C4'],{}),
'totem':('Idle_9',['GS','C2'],{'handWeapon':'totem','handXf':[0,5,0,0,0,0,0.7],'handUpright':True}),
'yildiz':('Idle_9',['C6'],{}),
'siren':('Idle_9',['C5a','C2'],{'handWeapon':'siren','handXf':[0,5,0,0,0,0,0.6],'handUpright':True}),
'golge':('Idle_9',['C4','SK3'],{}),
}
ROBE={'kamci','kemik','kuzgun','falci','karadelik','avci','zehra','gulcadi','ayaz','siren','simyaci','fenerci','tirpanci','yildiz','prizma','gokalev','korsan','tuzakci','kukla'}
probe={}
for f in ['probe1.txt','probe2.txt']+sys.argv[1:]:
    for l in open(S+'/'+f):
        m=re.search(r'heroes/(\w+)\.glb aabb .* hips \(([-\d.e]+), ([-\d.e]+), ([-\d.e]+)\)',l)
        if m: probe[m.group(1)]=(float(m.group(2)),float(m.group(4)))
M=json.load(open(P)); HE=M['heroes']
DROP=['scale','pos','walkClip','clips','armFix','sink','rigidPart','walkAmp','holdArms','pose']
for h,(idle,atks,extra) in H.items():
    if h not in probe: print('probe yok',h); continue
    d=HE[h]; old=dict(d)
    for k in DROP: d.pop(k,None)
    ht=float(d.get('height',91.2)); ht=ht if 85<ht<100 else 91.2
    d['height']=ht; d['baseScale']=ht/1.8
    hx,hz=probe[h]; d['rigPos']=[round(-hx,4),0.0,round(-hz,4)]
    d['topY']=round(ht-0.5,1); d['src']='meshy'; d['hasBones']=True; d['poseClip']=idle
    for k in ['handWeapon','handXf','keepFloat','handThrow','handSide','srcBone','handModel','handUpright','handRest','handOut']: d.pop(k,None)
    d.update(extra)
    an=old.get('anims',{}) if isinstance(old.get('anims'),dict) else {}
    na={k:an[k] for k in ['legAmp','leanAmp','armAmp','armMax','runRate','headFix','armDown'] if k in an}
    if h in ROBE:
        na['legAmp']=min(na.get('legAmp',1),0.45); na['leanAmp']=min(na.get('leanAmp',1),0.45); na['armAmp']=min(na.get('armAmp',1),0.5)
        d.setdefault('skirt',{'r0':0.09,'r1':0.22,'amt':0.85})
    na.update({'idle':idle,'run':'Run_02','attacks':[T[a] for a in atks]})
    d['anims']=na
json.dump(M,open(P,'w'),indent=1,ensure_ascii=False)
print('ok',len(H))
