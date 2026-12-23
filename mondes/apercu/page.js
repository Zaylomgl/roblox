// Dessin de l'aperçu, dans le navigateur (three.js). Chargé par rendre.mjs.
// Imite Roblox : relief et constructions d'un côté, modèles de Nature.luau de l'autre.
import * as THREE from "three";
const T0 = performance.now();
const I = await (await fetch("/config.json")).json();
const lire = async (u, T) => new T(await (await fetch(u)).arrayBuffer());
const [pos, nor, col, gen, tri, eau] = await Promise.all([lire("/pos", Float32Array), lire("/nor", Float32Array), lire("/col", Float32Array), lire("/gen", Float32Array), lire("/tri", Uint32Array), lire("/eau", Float32Array)]);
const pieces = await (await fetch("/pieces")).json();
const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, logarithmicDepthBuffer: false });
r.setSize(innerWidth, innerHeight); r.setPixelRatio(I.finesse); r.autoClear = false; r.setScissorTest(true);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
document.body.appendChild(r.domElement);
const c3 = (c) => new THREE.Vector3(...c.map((v) => Math.pow(v / 255, 2.2)));
const A = I.lumiere.atmosphere;
const E = I.lumiere.etalonnage;
const communs = {
	S: { value: new THREE.Vector3(...I.S) }, brume: { value: c3(A.couleur) }, declin: { value: c3(A.declin) },
	densite: { value: 0.00006 + A.densite * A.densite * 0.0021 + A.brume * 0.00006 }, eblouissement: { value: A.eblouissement },
	amb: { value: c3(I.lumiere.exterieur).multiplyScalar(1.9) }, nuit: { value: I.nuit ? 1 : 0 }, haut: { value: Math.max(0, I.S[1]) },
	force: { value: I.lumiere.luminosite * (I.nuit ? 0.2 : 0.36) }, nuage: { value: I.lumiere.nuages.couverture }, cNuage: { value: c3(I.lumiere.nuages.couleur) },
	expo: { value: I.lumiere.exposition ?? 1 }, sat: { value: 1 + E.saturation }, contraste: { value: 1 + E.contraste }, teinte: { value: c3(E.teinte) },
};
const OMBRE = innerWidth > 1500 ? 4096 : 2048;
const lum = [0, 1].map(() => { const t = new THREE.WebGLRenderTarget(OMBRE, OMBRE, { depthTexture: new THREE.DepthTexture(OMBRE, OMBRE, THREE.UnsignedIntType) }); return { t, cam: new THREE.OrthographicCamera() }; });
Object.assign(communs, { om0: { value: null }, om1: { value: null }, mo0: { value: new THREE.Matrix4() }, mo1: { value: new THREE.Matrix4() }, avecOmbre: { value: 0 }, biais: { value: new THREE.Vector2() } });
const OUTILS = `
uniform sampler2D om0, om1; uniform mat4 mo0, mo1; uniform float avecOmbre; uniform vec2 biais;
float un(sampler2D t, vec3 q, float b, float r){ float s=0.; float a0=fract(sin(dot(gl_FragCoord.xy,vec2(12.98,78.23)))*43758.5)*6.283; for(int i=0;i<12;i++){ float a=a0+float(i)*2.39996, d=sqrt((float(i)+.5)/12.)*r; s+=step(q.z-b, texture2D(t, q.xy+vec2(cos(a),sin(a))*d/${OMBRE}.).r); } return s/12.; }
float portee(vec3 p){ if (avecOmbre<.5) return 1.; vec3 q=(mo0*vec4(p,1.)).xyz; if (all(greaterThan(q,vec3(.01)))&&all(lessThan(q,vec3(.99)))) return un(om0,q,biais.x,2.6);
	q=(mo1*vec4(p,1.)).xyz; if (all(greaterThan(q,vec3(.0)))&&all(lessThan(q,vec3(1.)))) { float s=un(om1,q,biais.y,2.); vec2 e=min(q.xy,1.-q.xy); return mix(1.,s,smoothstep(0.,.08,min(e.x,e.y))); } return 1.; }
uniform vec3 S, brume, declin, amb, cNuage, teinte; uniform float densite, eblouissement, nuit, haut, force, nuage, expo, sat, contraste;
float ha(vec3 p){ p = fract(p * .3183099 + .1); p *= 17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float br(vec3 x){ vec3 i=floor(x), f=fract(x); f=f*f*(3.-2.*f); return mix(mix(mix(ha(i),ha(i+vec3(1,0,0)),f.x),mix(ha(i+vec3(0,1,0)),ha(i+vec3(1,1,0)),f.x),f.y),mix(mix(ha(i+vec3(0,0,1)),ha(i+vec3(1,0,1)),f.x),mix(ha(i+vec3(0,1,1)),ha(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fb(vec3 p){ float t=0., a=.5; for(int i=0;i<5;i++){ t+=br(p)*a; p=p*2.03+1.7; a*=.5; } return t; }
vec3 teinteSoleil(){ return mix(vec3(1.,.62,.36), vec3(1.,.95,.86), smoothstep(.12,.6,haut)) * mix(1., .55, nuit) * mix(vec3(1.), vec3(.6,.75,1.2), nuit); }
vec3 fondCiel(vec3 d){
	float h = max(d.y, 0.);
	vec3 zenith = mix(vec3(.10,.26,.58), vec3(.004,.008,.022), nuit);
	zenith = mix(zenith, zenith * vec3(1.1,.8,.8) + declin*.12, 1.-smoothstep(.1,.5,haut));
	vec3 bas = mix(brume, declin, .35) * mix(1., .12, nuit);
	vec3 c = mix(bas, zenith, 1.-exp(-h*3.6));
	float s = max(dot(d,S),0.);
	c += teinteSoleil() * (pow(s, 900.)*14.*(1.-nuit*.7) + pow(s, 24.)*.32*(.5+eblouissement) + pow(s,5.)*.13*(.5+eblouissement));
	return c; }
vec3 ciel(vec3 d){ vec3 c = fondCiel(d);
	if (d.y > .015) { vec2 q = d.xz/(d.y+.08)*1.5; float n = fb(vec3(q,3.)); float n2 = fb(vec3(q+S.xz*.16,3.)); float m = smoothstep(1.-nuage*.86, 1.12-nuage*.5, n+.28); vec3 cn = mix(cNuage*.5, cNuage*1.05+teinteSoleil()*.25, clamp(.6+(n-n2)*5.,0.,1.)) * mix(1.,.07,nuit); c = mix(c, cn, m*smoothstep(.015,.16,d.y)*.9); 
		c += nuit*step(.9975, ha(floor(d*320.)))*(1.-m)*.8; }
	return c; }
vec3 voiler(vec3 c, vec3 p, vec3 o){ float dist = length(p-o); float bas = exp(-max(p.y,0.)*.0016); float f = 1.-exp(-pow(dist*densite*mix(.55,1.,bas),1.15)); vec3 d = normalize(p-o); vec3 b = mix(fondCiel(normalize(vec3(d.x, .03+max(d.y,0.)*.4, d.z))), brume*mix(1.,.1,nuit), .4); return mix(c, b, clamp(f,0.,.985)); }
vec3 finir(vec3 c){ c *= expo; c = c*teinte; c = (c*(2.51*c+.03))/(c*(2.43*c+.59)+.14); float l = dot(c, vec3(.3,.59,.11)); c = mix(vec3(l), c, sat*.78); c = pow(clamp(c,0.,1.), vec3(1./2.2)); return clamp((c-.5)*contraste+.5, 0., 1.); }
`;
const scene = new THREE.Scene();
const g = new THREE.BufferGeometry();
g.setAttribute("position", new THREE.BufferAttribute(pos, 3)); g.setAttribute("normal", new THREE.BufferAttribute(nor, 3));
g.setAttribute("col", new THREE.BufferAttribute(col, 4)); g.setAttribute("gen", new THREE.BufferAttribute(gen, 2)); g.setIndex(new THREE.BufferAttribute(tri, 1));
const terrain = new THREE.ShaderMaterial({ uniforms: communs, side: THREE.DoubleSide,
	vertexShader: "attribute vec4 col; attribute vec2 gen; varying vec4 vc; varying vec2 vg; varying vec3 vp, vn; void main(){ vc=col; vg=gen; vp=position; vn=normal; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }",
	fragmentShader: OUTILS + `varying vec4 vc; varying vec2 vg; varying vec3 vp, vn;
	void main(){ vec3 n = normalize(vn); float dist = length(vp-cameraPosition); float pres = exp(-dist*.004); vec3 a = vc.rgb; float ge = vg.x;
		float e = .22; vec3 q = vp*(ge>2.5&&ge<3.5 ? .85 : ge>.5&&ge<1.5 ? 1.5 : .42);
		float t = fb(q); vec3 grad = vec3(br(q+vec3(e,0,0))-br(q-vec3(e,0,0)), br(q+vec3(0,e,0))-br(q-vec3(0,e,0)), br(q+vec3(0,0,e))-br(q-vec3(0,0,e)));
		float gros = fb(vp*.035);
		float relief = ge<.5 ? .9 : ge<1.5 ? .55 : ge<2.5 ? .16 : ge<3.5 ? 1.5 : .6;
		n = normalize(n - grad*relief*(.25+.75*pres));
		if (pres>.05) { float fin=fb(vp*3.7), fin2=br(vp*13.); a *= mix(1., (ge<.5?.55:.5)+.7*fin+.32*fin2, pres*(ge>1.5&&ge<2.5?.35:.8)); }
		a *= mix(1., .55+.9*t, (ge<.5?.8:ge<1.5?.6:ge<2.5?.18:.9)*(.35+.65*pres)) * (.78+.44*gros);
		if (ge<-.5) { vec2 g=vp.xz*.95, gi=floor(g); float d1=9., d2=9., id=0.; for(int i=-1;i<2;i++) for(int j=-1;j<2;j++){ vec2 c=gi+vec2(i,j); vec2 w=c+.5+.32*(vec2(ha(vec3(c,1.)),ha(vec3(c,7.)))*2.-1.); float l=length(g-w); if(l<d1){d2=d1;d1=l;id=ha(vec3(c,3.));} else if(l<d2) d2=l; } float joint=smoothstep(.04,.17,d2-d1); a *= mix(1., mix(.48,.82+.4*id,joint), exp(-dist*.012)); }
		if (ge<.5) { float str = br(vec3(vp.x*.012, vp.y*.16+br(vp*.02)*3., vp.z*.012)); a *= .8+.42*str; }
		float dif = max(dot(n,S),0.); if (ge>2.5&&ge<3.5) dif = dif*.8; float po = portee(vp+n*.25); float o = vc.a*po;
		vec3 lum = teinteSoleil()*force*dif*o*2.6 + amb*vg.y*mix(.72,1.,po)*(.62+.38*n.y)*mix(1.,.35,nuit) + mix(vec3(.05,.045,.035),vec3(0.),nuit)*vg.y*(1.-n.y);
		vec3 c = a*lum;
		if (ge>3.5) c += vec3(2.6,.55,.08)*smoothstep(.5,.72,fb(vp*.13))*1.4;
		if (ge>1.5&&ge<2.5) c += teinteSoleil()*pow(max(dot(reflect(-S,n),normalize(cameraPosition-vp)),0.),18.)*.12*o;
		gl_FragColor = vec4(finir(voiler(c, vp, cameraPosition)), 1.); }` });
const maille = new THREE.Mesh(g, terrain); maille.frustumCulled = false; scene.add(maille);
// eau
{ const n = eau.length/4, p = new Float32Array(n*12), pr = new Float32Array(n*4), ix = new Uint32Array(n*6);
	for (let k=0;k<n;k++){ const [x,y,z,d]=eau.subarray(k*4,k*4+4); p.set([x,y,z,x+4,y,z,x+4,y,z+4,x,y,z+4],k*12); pr.fill(d,k*4,k*4+4); const v=k*4; ix.set([v,v+2,v+1,v,v+3,v+2],k*6); }
	const ge = new THREE.BufferGeometry(); ge.setAttribute("position", new THREE.BufferAttribute(p,3)); ge.setAttribute("pr", new THREE.BufferAttribute(pr,1)); ge.setIndex(new THREE.BufferAttribute(ix,1));
	const loin = new THREE.PlaneGeometry(60000,60000); loin.rotateX(-Math.PI/2);
	const m = new THREE.ShaderMaterial({ transparent: true, side: THREE.DoubleSide, uniforms: { ...communs, cEau: { value: c3(I.eau?.couleur ?? [40,90,110]) }, reflet: { value: I.eau?.reflet ?? .5 }, transp: { value: I.eau?.transparence ?? .4 } },
		vertexShader: "attribute float pr; varying float vpr; varying vec3 vp; void main(){ vpr=pr; vp=position; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }",
		fragmentShader: OUTILS + `uniform vec3 cEau; uniform float reflet, transp; varying float vpr; varying vec3 vp;
		void main(){ vec3 v = normalize(vp-cameraPosition); float d = length(vp-cameraPosition); float f1=exp(-d*.0022); vec2 q=vp.xz; vec3 n = normalize(vec3((br(vec3(q*.11,1.))-.5)*.16+(br(vec3(q*.5,2.))-.5)*.14*f1, 1., (br(vec3(q*.11,7.))-.5)*.16+(br(vec3(q*.5,9.))-.5)*.14*f1));
			float fr = .03+.97*pow(1.-max(dot(-v,n),0.),5.); vec3 rf = reflect(v,n); rf.y=abs(rf.y); vec3 c = cEau*(amb*.9+teinteSoleil()*force*.55)*mix(1.,.3,nuit);
			c = mix(c, ciel(rf), clamp(fr*(.55+reflet*.6),0.,1.)); c += teinteSoleil()*pow(max(dot(rf,S),0.),220.)*2.2;
			float ecume = smoothstep(3.2,.4,vpr)*smoothstep(.42,.62,fb(vec3(q*.22,4.))); c = mix(c, vec3(.85)*(amb+teinteSoleil()*force*.5), ecume*.55*(1.-nuit*.8));
			float al = clamp(1.-transp*exp(-vpr*.09)*1.3, .25, 1.); gl_FragColor = vec4(finir(voiler(c, vp, cameraPosition)), max(al, fr)); }` });
	const me = new THREE.Mesh(ge, m); me.frustumCulled=false; scene.add(me);
	if (I.mer !== undefined && I.mer !== null) { const T=I.taille/2; for (const [x,z,w,h] of [[0,-T-10000,60000,20000],[0,T+10000,60000,20000],[-T-10000,0,20000,I.taille],[T+10000,0,20000,I.taille]]) { const pl=new THREE.PlaneGeometry(w,h); pl.rotateX(-Math.PI/2); pl.translate(x,I.mer,z); pl.setAttribute("pr", new THREE.BufferAttribute(new Float32Array(4).fill(60),1)); const mm=new THREE.Mesh(pl,m); mm.frustumCulled=false; scene.add(mm);} } }
// ciel
{ const m = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, uniforms: communs, vertexShader: "varying vec3 d; void main(){ d=position; vec4 p=projectionMatrix*mat4(mat3(modelViewMatrix))*vec4(position,1.); gl_Position=p.xyww; }", fragmentShader: OUTILS + "varying vec3 d; void main(){ gl_FragColor=vec4(finir(ciel(normalize(d))),1.); }" });
	const me = new THREE.Mesh(new THREE.SphereGeometry(10, 48, 32), m); me.frustumCulled=false; me.renderOrder=-1; scene.add(me); }
// constructions
{ const cles = new Map(); const P = [];
	const coins = (f, s) => { const [x,y,z]=s.map(v=>v/2); const F = f==="CornerWedge" ? (([A,B,C,D,S])=>[[A,B,C],[A,C,D],[S,A,B],[S,D,A],[S,B,C],[S,C,D]])([[x,-y,-z],[x,-y,z],[-x,-y,z],[-x,-y,-z],[x,y,-z]]) : (([A,B,C,D,H1,H2])=>[[A,B,C],[A,C,D],[B,H1,H2],[B,H2,C],[A,H1,B],[D,C,H2],[A,D,H2],[A,H2,H1]])([[x,-y,-z],[x,-y,z],[-x,-y,z],[-x,-y,-z],[x,y,z],[-x,y,z]]); const g=new THREE.BufferGeometry(); g.setAttribute("position", new THREE.Float32BufferAttribute(F.flat(2),3)); g.computeVertexNormals(); return g; };
	for (const p of pieces) { if (p.m === "Neon" && p.t > 0.8) continue; const k = p.f + (p.f==="Wedge"||p.f==="CornerWedge" ? "" : ""); if (!cles.has(k)) cles.set(k, []); cles.get(k).push(p); }
	const m = new THREE.ShaderMaterial({ uniforms: communs, side: THREE.DoubleSide, transparent: true,
		vertexShader: "attribute vec3 ic; attribute vec4 im; varying vec3 vc, vp, vn, vl, vq; varying vec4 vm; void main(){ vc=ic; vm=im; vl=position*vec3(length(instanceMatrix[0].xyz),length(instanceMatrix[1].xyz),length(instanceMatrix[2].xyz)); vq=normal; vec4 p=instanceMatrix*vec4(position,1.); vp=p.xyz; vn=normalize(transpose(inverse(mat3(instanceMatrix)))*normal); gl_Position=projectionMatrix*viewMatrix*p; }",
		fragmentShader: OUTILS + `varying vec3 vc, vp, vn, vl, vq; varying vec4 vm; void main(){ vec3 n=normalize(vn); if (dot(n, cameraPosition-vp)<0.) n=-n; float po=portee(vp+n*.12);
		vec3 aq=abs(vq); vec2 f = aq.y>.6 ? vl.xz : aq.x>aq.z ? vl.zy : vl.xy; float t; float k=1.;
		if (vm.y>1.5) { float r=floor(f.y/1.1+.5); float id=ha(vec3(r,floor(vp.x*.1),3.)); float fil=fb(vec3(f.x*.5+id*9.,f.y*7.,id*5.)); float j=abs(fract(f.y/1.1+.5)-.5)*2.; k=(.72+.5*fil)*(.88+.24*id)*(1.-.62*smoothstep(.86,.97,j)); }
		else if (vm.y>.5) { float fil=fb(vec3(f*vec2(6.,.7),1.)); float fil2=fb(vec3(f*vec2(.7,6.),1.)); k=.62+.72*mix(fil,fil2,.5); }
		else if (vm.y<-.5) { float g=-vm.y; vec2 u; float j;
			if (g<2.5) { float pas=g<1.5?.75:.95, lar=g<1.5?.62:.9; float r=floor(f.y/pas); u=vec2(f.x/lar+.5*mod(r,2.),f.y/pas); float id=ha(vec3(floor(u.x),r,7.)); vec2 q=fract(u); j=smoothstep(.0,.2,q.y)*mix(1.,.8+.2*sin(q.x*3.14159),g<1.5?1.:.35)*smoothstep(0.,.07,min(q.x,1.-q.x)+.02); k=(.5+.5*j)*(.78+.44*id)*(.8+.4*fb(vp*2.)); }
			else if (g<3.5) { float r=floor(f.y/.62); u=vec2(f.x/1.5+.5*mod(r,2.),f.y/.62); vec2 q=fract(u); float id=ha(vec3(floor(u.x),r,9.)); j=smoothstep(0.,.12,min(q.y,1.-q.y))*smoothstep(0.,.05,min(q.x,1.-q.x)); k=mix(1.25,.72+.4*id,j)*(.85+.3*fb(vp*4.)); }
			else if (g<4.5) { vec2 c0=f/1.25, ci=floor(c0); float d1=9.,d2=9.,id=0.; for(int a=-1;a<=1;a++) for(int b=-1;b<=1;b++){ vec2 e=vec2(float(a),float(b)); vec2 h2=vec2(ha(vec3(ci+e,1.)),ha(vec3(ci+e,2.))); float d=length(e+h2-fract(c0)); if(d<d1){d2=d1;d1=d;id=ha(vec3(ci+e,3.));} else if(d<d2) d2=d; } k=mix(.45,.76+.44*id,smoothstep(.03,.16,d2-d1))*(.85+.3*fb(vp*3.)); }
			else { float gros=fb(vp*.35), fin=fb(vp*7.); float bas=smoothstep(3.,0.,vl.y+0.*vm.w); k=.8+.26*gros+.12*fin; } }
		else { t=fb(vp*1.1); float fin=fb(vp*5.); k=mix(1.,.5+.6*t+.42*fin,vm.w); }
		vec3 a=vc*k; vec3 c=a*(teinteSoleil()*force*max(dot(n,S),0.)*2.6*.92*po+amb*mix(.7,1.,po)*(.62+.38*n.y)*mix(1.,.35,nuit)+vec3(.03)); if (vm.x>.5) c=vc*mix(1.6,2.6,nuit)+pow(vc,vec3(3.))*.6; gl_FragColor=vec4(finir(voiler(c,vp,cameraPosition)), vm.x<0.?-vm.x*.999:1.); }` });
	const bois = /Wood|Planks/, MOTIFS = { WoodPlanks: 2, ClayRoofTiles: -1, RoofShingles: -2, Slate: 0, Brick: -3, Cobblestone: -4, Plaster: -5 };
	for (const [f, l] of cles) { const g = f==="Ball" ? new THREE.SphereGeometry(.5,14,10) : f==="Cylinder" ? (()=>{const c=new THREE.CylinderGeometry(.5,.5,1,16); c.rotateZ(Math.PI/2); return c;})() : f==="Block" ? new THREE.BoxGeometry(1,1,1) : coins(f,[1,1,1]);
		const im = new THREE.InstancedMesh(g, m, l.length); const ic=new Float32Array(l.length*3), iq=new Float32Array(l.length*4); const M=new THREE.Matrix4(), e=new THREE.Matrix4();
		l.sort((a,b)=>(a.t??0)-(b.t??0)); l.forEach((p,i)=>{ const c=p.c; M.set(c[3],c[4],c[5],c[0],c[6],c[7],c[8],c[1],c[9],c[10],c[11],c[2],0,0,0,1); e.makeScale(...p.s); M.multiply(e); im.setMatrixAt(i,M); ic.set(p.k.map(v=>Math.pow(v/255,2.2)),i*3); const neon=p.m==="Neon"; iq.set([neon?1:p.t>0?-(1-p.t):0, MOTIFS[p.m] ?? (bois.test(p.m)?1:0), 1, neon||p.m==="SmoothPlastic"||p.m==="Glass"||p.m==="Carpet"?.12:.75],i*4); });
		g.setAttribute("ic", new THREE.InstancedBufferAttribute(ic,3)); g.setAttribute("im", new THREE.InstancedBufferAttribute(iq,4)); im.frustumCulled=false; im.userData.ombre=true; im.renderOrder=0; scene.add(im); } }
// créatures et personnages : les mêmes peaux que dans le jeu (moteur/Chair)
{ const genres = new Map(); const genre = (matiere, transparence) => { const cle = matiere + "|" + transparence; if (genres.has(cle)) return genres.get(cle);
	// éclat du métal et du verre, grain du bois et de la pierre, duvet des bêtes
	const [brille, grain] = { Metal: [.9, .1], Glass: [1.2, 0], Neon: [0, 0], Wood: [.07, .3], Slate: [.05, .34], Carpet: [.03, .16], Grass: [0, .4], Leather: [.14, .2], SmoothPlastic: [.55, .04], lisse: [.55, .04] }[matiere] ?? [.07, .28];
	const m = new THREE.ShaderMaterial({ uniforms: { ...communs, brille: { value: brille }, grain: { value: grain }, neon: { value: matiere === "Neon" ? 1 : 0 }, opaque: { value: 1 - (transparence ?? 0) } }, side: transparence ? THREE.FrontSide : THREE.DoubleSide, transparent: !!transparence, depthWrite: !transparence,
		vertexShader: "attribute vec3 teinteP; varying vec3 vc, vp, vn; void main(){ vc=teinteP; vp=position; vn=normal; gl_Position=projectionMatrix*viewMatrix*vec4(position,1.); }",
		fragmentShader: OUTILS + "uniform float brille, grain, neon, opaque; varying vec3 vc, vp, vn; void main(){ vec3 n=normalize(vn); if (dot(n,cameraPosition-vp)<0.) n=-n; float po=portee(vp+n*.1); float poil=1.-grain*.5+grain*fb(vp*vec3(9.,5.,9.)); vec3 v=normalize(cameraPosition-vp); vec3 c=vc*poil*(teinteSoleil()*force*max(dot(n,S)*.88+.12,0.)*2.5*po+amb*mix(.7,1.,po)*(.66+.34*n.y)*mix(1.,.35,nuit)); c+=teinteSoleil()*force*po*pow(max(dot(normalize(v+S),n),0.),24.+brille*60.)*brille; vec3 r=reflect(-v,n); float fr=.04+.96*pow(1.-max(dot(v,n),0.),5.); c+=amb*(.35+.65*smoothstep(-.2,.5,r.y))*brille*(.18+fr*.8); c=mix(c,vc*mix(1.6,2.6,nuit)+pow(vc,vec3(3.))*.6,neon); gl_FragColor=vec4(finir(voiler(c,vp,cameraPosition)),min(1.,opaque+fr*.5)); }" }); genres.set(cle, m); return m; };
	for (const p of await (await fetch("/peaux")).json()) { const g = new THREE.BufferGeometry(); g.setAttribute("position", new THREE.Float32BufferAttribute(p.p,3)); g.setAttribute("normal", new THREE.Float32BufferAttribute(p.n,3)); g.setAttribute("teinteP", new THREE.Float32BufferAttribute(p.k.map((v)=>Math.pow(v,2.2)),3)); g.setIndex(p.t.map((v)=>v-1));
		const im = new THREE.InstancedMesh(g, genre(p.m, p.a), 1); im.setMatrixAt(0, new THREE.Matrix4()); if (p.a) im.renderOrder=5; im.frustumCulled=false; im.userData.ombre=p.m!=="Neon"; scene.add(im); } }
// nature
const NI = await (await fetch("/nature.json")).json(), NB = await (await fetch("/nature.bin")).arrayBuffer();
const image = (debut, cote, srgb) => { const t = new THREE.DataTexture(new Uint8Array(NB, debut, cote*cote*4), cote, cote, THREE.RGBAFormat); t.wrapS=t.wrapT=THREE.RepeatWrapping; t.magFilter=THREE.LinearFilter; t.minFilter=THREE.LinearMipmapLinearFilter; t.generateMipmaps=true; t.anisotropy=8; t.needsUpdate=true; return t; };
const matieres = new Map();
// même découpe dans toutes les passes ; plus large au loin, où l'image réduite devient floue
const DECOUPE = "{ vec2 gx=dFdx(vu), gy=dFdy(vu); float lod=max(0.,.5*log2(max(dot(gx,gx),dot(gy,gy))*262144.)); if (texture2D(carte,vu,-1.).a*(1.+min(lod,5.)*.42)<.5) discard; }";
const SOMMET = "attribute float clair; varying vec3 vp, vn; varying vec2 vu; varying float vk; void main(){ vu=uv; vk=clair; vec4 p=instanceMatrix*vec4(position,1.); vp=p.xyz; vn=normalize(mat3(instanceMatrix)*normal); gl_Position=projectionMatrix*viewMatrix*p; }";
for (const [cle, t] of Object.entries(NI.textures)) {
	const u = { ...communs, carte: { value: image(t.couleur, t.cote) }, relief: { value: t.normale !== undefined ? image(t.normale, t.cote) : null } };
	const def = t.normale !== undefined ? "#define RELIEF\n" : "";
	const lire = def + "varying vec3 vp, vn; varying vec2 vu; varying float vk; uniform sampler2D carte, relief;";
	const visible = new THREE.ShaderMaterial({ uniforms: u, side: THREE.FrontSide,
		vertexShader: SOMMET, fragmentShader: OUTILS + lire + `
		void main(){ vec4 t=texture2D(carte,vu); float al=1.; vec3 n0=dot(vn,vn)>1e-6?normalize(vn):vec3(0.,1.,0.), n=n0; float dist=length(vp-cameraPosition);
		${t.decoupe ? DECOUPE : ""}
		#ifdef RELIEF
		vec3 dp1=dFdx(vp), dp2=dFdy(vp); vec2 d1=dFdx(vu), d2=dFdy(vu); vec3 p2=cross(dp2,n), p1=cross(n,dp1); vec3 T=p2*d1.x+p1*d2.x, B=p2*d1.y+p1*d2.y; float it=max(dot(T,T),dot(B,B)); if (it>1e-14) { float im=inversesqrt(it); vec3 m=texture2D(relief,vu).xyz*2.-1.; n=normalize(T*im*m.x-B*im*m.y+n*max(m.z,.2)); }
		#endif
		vec3 a=pow(t.rgb,vec3(2.2))*mix(.42,1.,vk); float po=portee(vp+n0*.2);
		if (!(dot(n,n)>.5)) n=vec3(0.,1.,0.); float dif=max(dot(n,S),0.); ${t.decoupe ? "dif=dif*.85+.1;" : ""}
		vec3 c=a*(teinteSoleil()*force*dif*po*2.6+amb*mix(.6,1.,po)*mix(.75,1.,vk)*(.66+.34*n.y)*mix(1.,.35,nuit));
		gl_FragColor=vec4(finir(voiler(c,vp,cameraPosition)),al); }` });
	const sombre = new THREE.ShaderMaterial({ uniforms: u, side: THREE.DoubleSide, vertexShader: SOMMET, fragmentShader: lire + "void main(){ " + (t.decoupe ? DECOUPE : "") + " gl_FragColor=vec4(1.); }" });
	matieres.set(cle, { visible, sombre });
}
const geos = new Map();
const geo = (nomM, d) => { const k = nomM + d; if (!geos.has(k)) geos.set(k, NI.modeles[nomM][d-1].map((p) => { const g = new THREE.BufferGeometry(); const F = (q) => new Float32Array(NB, q.debut, q.nb); g.setAttribute("position", new THREE.BufferAttribute(F(p.p),3)); g.setAttribute("normal", new THREE.BufferAttribute(F(p.n),3)); g.setAttribute("uv", new THREE.BufferAttribute(F(p.u),2)); g.setAttribute("clair", new THREE.BufferAttribute(F(p.c),1)); g.setIndex(new THREE.BufferAttribute(new Uint32Array(NB, p.t.debut, p.t.nb),1)); return { g, texture: p.texture }; })); return geos.get(k); };
let triangles = 0;
function planter(cam) { // instances autour d'une caméra, au bon niveau de détail
	const G = new THREE.Group(), lots = new Map(), f = new THREE.Frustum().setFromProjectionMatrix(new THREE.Matrix4().multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse)), sph = new THREE.Sphere();
	for (const q of NI.instances) { const d = Math.hypot(q[1]-cam.position.x, q[2]-cam.position.y, q[3]-cam.position.z); const petit = /^(touffe|fleurs|fougere|rocher|buisson|souche)/.test(q[0]);
		if (d > 230) { sph.center.set(q[1],q[2]+20,q[3]); sph.radius=60; if (!f.intersectsSphere(sph)) continue; }
		const n = petit ? (d < 60 ? 1 : 2) : d < NI.distances[0] ? 1 : d < NI.distances[1] ? 2 : 3; const k = q[0]+"|"+n; if (!lots.has(k)) lots.set(k, []); lots.get(k).push(q); }
	const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), Q2 = new THREE.Quaternion(), V = new THREE.Vector3(), E = new THREE.Vector3(), Y = new THREE.Vector3(0,1,0), Nn = new THREE.Vector3();
	for (const [k, l] of lots) { const [m, n] = k.split("|"); for (const p of geo(m, +n)) { triangles += p.g.index.count/3*l.length; const im = new THREE.InstancedMesh(p.g, matieres.get(p.texture).visible, l.length); l.forEach((q, i) => { Q.setFromAxisAngle(Y, -q[4]); Nn.set(q[7],q[8],q[9]); Nn.lerp(Y, .35).normalize(); Q2.setFromUnitVectors(Y, Nn); Q2.multiply(Q); M.compose(V.set(q[1],q[2],q[3]), Q2, E.set(q[5],q[6],q[5])); im.setMatrixAt(i, M); }); im.frustumCulled = false; im.userData = { ombre: true, sombre: matieres.get(p.texture).sombre, sousBois: /^(touffe|fleurs)/.test(m) }; G.add(im); } }
	return G; }
const plein = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: "void main(){ gl_Position=projectionMatrix*viewMatrix*instanceMatrix*vec4(position,1.); }", fragmentShader: "void main(){ gl_FragColor=vec4(1.); }" });
const pleinSol = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: "void main(){ gl_Position=projectionMatrix*viewMatrix*vec4(position,1.); }", fragmentShader: "void main(){ gl_FragColor=vec4(1.); }" });
function ombrer(cam) {
	const avant = new THREE.Vector3(); cam.getWorldDirection(avant); const plat = avant.clone().setY(0).normalize(); const soleil = new THREE.Vector3(...I.S);
	const garde = new Map(); scene.traverse((o) => { if (o.isMesh) garde.set(o, [o.material, o.visible]); });
	communs.avecOmbre.value = 0;
	[[95, 78], [760, 560]].forEach(([r, devant], k) => { const c = lum[k].cam; const centre = cam.position.clone().addScaledVector(plat, devant); centre.y = cam.position.y - (k ? 40 : 12);
		Object.assign(c, { left: -r, right: r, top: r, bottom: -r, near: 1, far: k ? 3200 : 900 }); c.position.copy(centre).addScaledVector(soleil, k ? 1600 : 450); c.lookAt(centre); c.updateProjectionMatrix(); c.updateMatrixWorld();
		for (const [o] of garde) { const u = o.userData; if (u.ombre) { o.visible = !(k && u.sousBois); o.material = u.sombre ?? plein; } else if (o === maille) o.material = pleinSol; else o.visible = false; }
		r0(lum[k].t, c); const m = new THREE.Matrix4().set(.5,0,0,.5, 0,.5,0,.5, 0,0,.5,.5, 0,0,0,1).multiply(c.projectionMatrix).multiply(c.matrixWorldInverse); communs["mo"+k].value.copy(m); });
	for (const [o, [m, v]] of garde) { o.material = m; o.visible = v; }
	communs.om0.value = lum[0].t.depthTexture; communs.om1.value = lum[1].t.depthTexture; communs.biais.value.set(.35/900, 2.2/3200); communs.avecOmbre.value = 1; }
function profondeur(cam) { const garde = new Map(); scene.traverse((o) => { if (o.isMesh) garde.set(o, [o.material, o.visible]); });
	for (const [o] of garde) { const u = o.userData; if (o === maille) o.material = pleinSol; else if (u.sombre) o.material = u.sombre; else o.visible = false; if (o.visible) o.material.colorWrite = false; }
	r.render(scene, cam);
	for (const [o, [m, v]] of garde) { o.material.colorWrite = true; o.material = m; o.visible = v; } }
function r0(cible, c) { r.setScissorTest(false); r.setRenderTarget(cible); r.clear(); r.render(scene, c); r.setRenderTarget(null); r.setScissorTest(true); }
const seule = I.vues.length === 1; const W = innerWidth/(seule?1:2), Hh = innerHeight/(seule?1:2);
for (const [i, v] of I.vues.slice(0,4).entries()) { const cam=new THREE.PerspectiveCamera(v.champ, W/Hh, .6, 14000); cam.position.set(...v.de); cam.lookAt(...v.vers); cam.updateMatrixWorld(); cam.matrixWorldInverse.copy(cam.matrixWorld).invert();
	const G = planter(cam); scene.add(G); ombrer(cam); const x=seule?0:(i%2)*W, y=seule?0:(i<2?1:0)*Hh; r.setViewport(x,y,W,Hh); r.setScissor(x,y,W,Hh); r.clear(); profondeur(cam); r.render(scene,cam); scene.remove(G); }
console.info(Math.round(triangles/1e3) + " k triangles de nature, " + ((performance.now()-T0)/1000).toFixed(1) + " s");
document.title="fini";
