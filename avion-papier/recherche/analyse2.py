import json,glob,collections,datetime as dt,statistics as st,re,sys
exec(open('analyse.py').read().split("L=list(G.values())")[0])
L=list(G.values()); tot=sum(g['ccu'] for g in L)
def pct(x): return f"{100*x:.0f}%"
def short(s,n=46): return re.sub(r'\s+',' ',s)[:n]
m=sys.argv[1]
if m=='l2jeunes':
    for cible in [('Simulation','Tycoon'),('Simulation','Incremental Simulator'),('Survival','?'),('Simulation','?')]:
        js=sorted([g for g in L if (g['l1'],g['l2'])==cible and g['age'] is not None and g['age']<200],key=lambda g:-g['ccu'])
        print(f"\n== {cible} créés <200 j : {len(js)} ==")
        for g in js[:28]: print(f"{short(g['nom'])} | {g['ccu']:,} | {g['age']}j | {pct(g['like']) if g['like'] else '-'} | {g['visites']/1e6:,.1f}M | {g['maxp']}p")
if m=='earning':
    for sid in ('top-earning','top-revisited','top-rated'):
        seen={}
        for r in d['releves']:
            if r['sortId']==sid and r['appareil'] in ('computer','high_end_phone'):
                for i,g in enumerate(r['jeux']):
                    k=str(g['universeId']); seen.setdefault(k,i)
        gs=sorted(seen.items(),key=lambda kv:kv[1])
        c=collections.Counter(); cj=collections.Counter()
        for k,_ in gs:
            g=G[k]; c[(g['l1'],g['l2'])]+=1
            if g['age'] is not None and g['age']<365: cj[(g['l1'],g['l2'])]+=1
        print(f"\n== {sid} : {len(gs)} jeux — répartition (dont <365 j) ==")
        print(' ; '.join(f"{a}/{b} {n} ({cj[(a,b)]})" for (a,b),n in c.most_common(14)))
        print("Premiers :")
        for k,rang in gs[:30]:
            g=G[k]; print(f"  {rang+1} | {short(g['nom'],40)} | {g['l1']}/{g['l2']} | {g['ccu']:,} | {g['age']}j | {pct(g['like']) if g['like'] else '-'}")
if m=='appareils':
    for ap in ('computer','high_end_phone','low_end_phone','console'):
        c=collections.Counter();n=0
        for r in d['releves']:
            if r['sortId']=='top-playing-now' and r['appareil']==ap:
                for g in r['jeux'][:50]:
                    k=str(g['universeId']); c[G[k]['l1']+'/'+G[k]['l2']]+=1; n+=1
        print(ap, n, c.most_common(8))
if m=='ages':
    # distribution du like et CCU médian par tranche d'âge
    for a,b in ((0,30),(30,90),(90,180),(180,365),(365,1095),(1095,99999)):
        gs=[g for g in L if g['age'] is not None and a<=g['age']<b]
        s=sum(g['ccu'] for g in gs)
        print(f"{a}-{b} j : {len(gs)} jeux, {s:,} CCU ({pct(s/tot)}), médiane {int(st.median(g['ccu'] for g in gs)):,}, >=10k: {sum(1 for g in gs if g['ccu']>=10000)}, >=50k: {sum(1 for g in gs if g['ccu']>=50000)}")
    c=collections.Counter(g['maxp'] for g in L if g['age'] is not None and g['age']<180 and g['ccu']>=10000)
    print('taille serveur des jeunes >=10k CCU:',sorted(c.items()))
    c=collections.Counter(g['createur'] for g in L if g['age'] is not None and g['age']<180 and g['ccu']>=10000)
    print('créateurs avec plusieurs jeunes hits:',[x for x in c.most_common(15) if x[1]>1])
