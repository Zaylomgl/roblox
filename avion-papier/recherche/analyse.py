import json,glob,gzip,collections,datetime as dt,statistics as st,re,sys
# Lit la photo la plus récente de donnees/ (.json ou .json.gz), produite par collecte.py
_p=sorted(glob.glob('donnees/*-all.json*'))[-1]
d=json.load(gzip.open(_p,'rt') if _p.endswith('.gz') else open(_p))
pris=dt.datetime.fromisoformat(d['pris'])
F=d['fiches'];V=d['votes']
def age(f):
    c=dt.datetime.fromisoformat(f['created'].replace('Z','+00:00')[:19]+'+00:00') if f.get('created') else None
    return (pris-c).days if c else None
G={}
for k,f in F.items():
    v=V.get(k,{});u=v.get('upVotes',0);dn=v.get('downVotes',0)
    G[k]=dict(id=k,nom=f['name'],l1=f.get('genre_l1') or '?',l2=f.get('genre_l2') or '?',ccu=f.get('playing',0),visites=f.get('visits',0),fav=f.get('favoritedCount',0),age=age(f),like=(u/(u+dn) if u+dn>200 else None),votes=u+dn,maxp=f.get('maxPlayers'),createur=f['creator']['name'],sorts=set())
for r in d['releves']:
    for g in r['jeux']:
        k=str(g['universeId'])
        if k in G and not g.get('isSponsored'): G[k]['sorts'].add(r['sortId'])
L=list(G.values()); tot=sum(g['ccu'] for g in L)
def pct(x): return f"{100*x:.0f}%"
def short(s,n=44): 
    s=re.sub(r'\s+',' ',s); return s[:n]
if 'genres' in sys.argv or len(sys.argv)==1:
    print(f"Photo {d['pris'][:16]} UTC — {len(L)} jeux uniques, {tot:,} joueurs connectés (somme)")
    print("\n== GENRE L1 ==\nGenre | jeux | CCU | part | part du n°1 | médiane CCU | like médian | <180j | <180j&CCU>=5k | dans top-earning | dans revisités")
    for l1,gs in sorted(collections.defaultdict(list,{k:[g for g in L if g['l1']==k] for k in set(g['l1'] for g in L)}).items(), key=lambda kv:-sum(g['ccu'] for g in kv[1])):
        s=sum(g['ccu'] for g in gs); likes=[g['like'] for g in gs if g['like']]
        print(f"{l1} | {len(gs)} | {s:,} | {pct(s/tot)} | {pct(max(g['ccu'] for g in gs)/s) if s else '-'} | {int(st.median(g['ccu'] for g in gs)):,} | {pct(st.median(likes)) if likes else '-'} | {sum(1 for g in gs if g['age'] is not None and g['age']<180)} | {sum(1 for g in gs if g['age'] is not None and g['age']<180 and g['ccu']>=5000)} | {sum(1 for g in gs if 'top-earning' in g['sorts'])} | {sum(1 for g in gs if 'top-revisited' in g['sorts'])}")
if 'l2' in sys.argv or len(sys.argv)==1:
    print("\n== SOUS-GENRE L2 (>=6 jeux) ==\nL1 / L2 | jeux | CCU | part | part n°1 | médiane CCU | like médian | <180j | <180j&>=5k | earning | revisités")
    grp=collections.defaultdict(list)
    for g in L: grp[(g['l1'],g['l2'])].append(g)
    for (l1,l2),gs in sorted(grp.items(), key=lambda kv:-sum(g['ccu'] for g in kv[1])):
        if len(gs)<6: continue
        s=sum(g['ccu'] for g in gs); likes=[g['like'] for g in gs if g['like']]
        print(f"{l1} / {l2} | {len(gs)} | {s:,} | {pct(s/tot)} | {pct(max(g['ccu'] for g in gs)/s) if s else '-'} | {int(st.median(g['ccu'] for g in gs)):,} | {pct(st.median(likes)) if likes else '-'} | {sum(1 for g in gs if g['age'] is not None and g['age']<180)} | {sum(1 for g in gs if g['age'] is not None and g['age']<180 and g['ccu']>=5000)} | {sum(1 for g in gs if 'top-earning' in g['sorts'])} | {sum(1 for g in gs if 'top-revisited' in g['sorts'])}")
if 'top' in sys.argv or len(sys.argv)==1:
    print("\n== TOP 45 CCU ==\n# | jeu | L1/L2 | CCU | âge j | like | visites")
    for i,g in enumerate(sorted(L,key=lambda g:-g['ccu'])[:45],1):
        print(f"{i} | {short(g['nom'])} | {g['l1']}/{g['l2']} | {g['ccu']:,} | {g['age']} | {pct(g['like']) if g['like'] else '-'} | {g['visites']/1e6:,.0f}M")
if 'jeunes' in sys.argv or len(sys.argv)==1:
    for lim in (90,365):
        js=sorted([g for g in L if g['age'] is not None and g['age']<lim],key=lambda g:-g['ccu'])
        print(f"\n== JEUX CRÉÉS IL Y A MOINS DE {lim} JOURS : {len(js)} jeux, {sum(g['ccu'] for g in js):,} CCU ({pct(sum(g['ccu'] for g in js)/tot)}) ==\n# | jeu | L1/L2 | CCU | âge j | like | visites | max joueurs/serveur")
        for i,g in enumerate(js[:60 if lim==90 else 45],1):
            print(f"{i} | {short(g['nom'])} | {g['l1']}/{g['l2']} | {g['ccu']:,} | {g['age']} | {pct(g['like']) if g['like'] else '-'} | {g['visites']/1e6:,.1f}M | {g['maxp']}")
