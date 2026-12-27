import json,sys,urllib.request,urllib.parse,uuid,time
def lire(u):
    req=urllib.request.Request(u,headers={"User-Agent":"Mozilla/5.0","Accept":"application/json"})
    return json.loads(urllib.request.urlopen(req,timeout=30).read())
out={}
for q in sys.argv[1:]:
    try:
        d=lire("https://apis.roblox.com/search-api/omni-search?searchQuery=%s&sessionId=%s&pageType=all"%(urllib.parse.quote(q),uuid.uuid4()))
    except Exception as e:
        print(q,'ERR',e); continue
    res=[]
    for grp in d.get('searchResults',[]):
        for c in grp.get('contents',[]):
            if c.get('universeId'): res.append((c.get('name'),c.get('playerCount',0),c.get('totalUpVotes',0),c.get('totalDownVotes',0)))
    res=res[:40]
    tot=sum(r[1] for r in res)
    top=sorted(res,key=lambda r:-r[1])[:5]
    print(f"\n[{q}] {len(res)} résultats, CCU cumulé {tot:,}")
    for n,p,u,dn in top: print(f"   {n[:48]} | {p:,} | {100*u/(u+dn) if u+dn else 0:.0f}%")
    time.sleep(0.5)
