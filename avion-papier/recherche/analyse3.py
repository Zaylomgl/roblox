import json,glob,collections,datetime as dt,statistics as st,re,sys
exec(open('analyse.py').read().split("L=list(G.values())")[0])
L=list(G.values()); tot=sum(g['ccu'] for g in L)
def pct(x): return f"{100*x:.0f}%"
VIDES=set("a an the of to and or in on for with my your is be x vs new update upd beta alpha release event free de la le xmas christmas winter snow 2x 3x 4x 10x 15x 1 2 3 4 5 chapter ch pvp world big sale gift weekend game".split())
def mots(n): 
    n=re.sub(r'\[[^\]]*\]|\([^)]*\)','',n)
    return [w for w in re.findall(r"[a-zA-Z+][a-zA-Z0-9+']*",n.lower()) if w not in VIDES and len(w)>1]
# mots des jeunes jeux Simulation pondérés
for titre,filt in (("Simulation <120 j",lambda g:g['l1']=='Simulation' and g['age'] is not None and g['age']<120),("Tous genres <60 j",lambda g:g['age'] is not None and g['age']<60)):
    c=collections.Counter();n=collections.Counter();lk=collections.defaultdict(list)
    for g in L:
        if filt(g):
            for w in set(mots(g['nom'])): c[w]+=g['ccu']; n[w]+=1; 
            for w in set(mots(g['nom'])): 
                if g['like']: lk[w].append(g['like'])
    print(f"\n== Mots des titres — {titre} (mot | jeux | CCU cumulé | like médian) ==")
    print(' ; '.join(f"{w} {n[w]} {c[w]//1000}k {pct(st.median(lk[w])) if lk[w] else '-'}" for w,_ in c.most_common(45) if n[w]>=3))
# composition up-and-coming / top-trending
for sid in ('up-and-coming','top-trending','trending-in-simulation'):
    seen=collections.OrderedDict()
    for r in d['releves']:
        if r['sortId']==sid:
            for g in r['jeux']:
                if not g.get('isSponsored'): seen[str(g['universeId'])]=1
    c=collections.Counter(G[k]['l1']+'/'+G[k]['l2'] for k in seen)
    ages=[G[k]['age'] for k in seen if G[k]['age'] is not None]
    print(f"\n== {sid} : {len(seen)} jeux, âge médian {int(st.median(ages))} j ==")
    print(' ; '.join(f"{a} {b}" for a,b in c.most_common(12)))
# saturation tycoon : par tranche d'âge
print("\n== Tycoon par âge ==")
for a,b in ((0,15),(15,30),(30,60),(60,120),(120,365),(365,9999)):
    gs=[g for g in L if g['l2']=='Tycoon' and g['age'] is not None and a<=g['age']<b]
    if gs: print(f"{a}-{b} j : {len(gs)} jeux, CCU {sum(g['ccu'] for g in gs):,}, médiane {int(st.median(g['ccu'] for g in gs)):,}, like médian {pct(st.median([g['like'] for g in gs if g['like']]))}, >=5k {sum(1 for g in gs if g['ccu']>=5000)}, >=20k {sum(1 for g in gs if g['ccu']>=20000)}")
# like vs CCU : corrélation simple chez les jeunes
js=[g for g in L if g['age'] is not None and g['age']<120 and g['like']]
for a,b in ((0,.75),(.75,.85),(.85,.92),(.92,1.01)):
    gs=[g for g in js if a<=g['like']<b]
    print(f"like {a:.2f}-{b:.2f} (jeunes <120 j) : {len(gs)} jeux, CCU médian {int(st.median(g['ccu'] for g in gs)):,}, >=20k: {sum(1 for g in gs if g['ccu']>=20000)}")
