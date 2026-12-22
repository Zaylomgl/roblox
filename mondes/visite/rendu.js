// Matières de la visite. Même éclairage que les aperçus (mondes/apercu/page.js), allégé pour un
// téléphone : le grain vient d'une petite image répétée, le ciel est dessiné une fois pour toutes.
import * as THREE from "three";
import { LIRE_MATIERE, textureMatieres } from "./matieres.js";

export const lineaire = (c) => new THREE.Vector3(...c.map((v) => Math.pow(v / 255, 2.2)));

// Image de grain répétable : R = valeur, G et B = pente, A = second grain indépendant.
export function grain() {
	const N = 256, h = [];
	const val = (x, y, s) => { const v = Math.sin(x * 127.1 + y * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
	const bruit = (x, y, p, s) => { // p cases par côté, recollées au bord
		const i = Math.floor(x), j = Math.floor(y), f = x - i, g = y - j, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g), m = (a) => ((a % p) + p) % p;
		const a = val(m(i), m(j), s), b = val(m(i + 1), m(j), s), c = val(m(i), m(j + 1), s), d = val(m(i + 1), m(j + 1), s);
		return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
	};
	for (const s of [1, 9]) {
		const t = new Float32Array(N * N);
		for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
			let a = 0.5, v = 0;
			for (let p = 8; p <= 128; p *= 2) { v += a * bruit((x / N) * p, (y / N) * p, p, s + p); a *= 0.5; }
			t[y * N + x] = v;
		}
		h.push(t);
	}
	const d = new Uint8Array(N * N * 4), o = (v) => Math.max(0, Math.min(255, Math.round(v * 255)));
	for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
		const q = y * N + x, t = h[0];
		d[q * 4] = o(t[q]); d[q * 4 + 3] = o(h[1][q]);
		d[q * 4 + 1] = o(0.5 + (t[y * N + ((x + 1) % N)] - t[y * N + ((x + N - 1) % N)]) * 2.2);
		d[q * 4 + 2] = o(0.5 + (t[((y + 1) % N) * N + x] - t[((y + N - 1) % N) * N + x]) * 2.2);
	}
	const image = new THREE.DataTexture(d, N, N, THREE.RGBAFormat);
	image.wrapS = image.wrapT = THREE.RepeatWrapping;
	image.magFilter = THREE.LinearFilter; image.minFilter = THREE.LinearMipmapLinearFilter;
	image.generateMipmaps = true; image.anisotropy = 4; image.needsUpdate = true;
	return image;
}

// Lumière du monde, de jour ou de nuit. `nuit` change les couleurs, pas la direction du soleil :
// les ombres du relief sont calculées d'avance.
export function eclairer(U, E, nuit) {
	const l = E.lumiere, A = l.atmosphere, C = l.etalonnage, inverse = nuit !== E.nuit;
	U.S.value.set(...E.S);
	U.nuit.value = nuit ? 1 : 0;
	U.brume.value.copy(inverse ? (nuit ? lineaire([58, 76, 112]) : lineaire([188, 206, 222])) : lineaire(A.couleur));
	U.declin.value.copy(inverse ? (nuit ? lineaire([40, 52, 88]) : lineaire([206, 196, 176])) : lineaire(A.declin));
	U.densite.value = 0.00006 + A.densite * A.densite * 0.0021 + A.brume * 0.00006;
	U.eblouissement.value = A.eblouissement;
	U.amb.value.copy(inverse ? (nuit ? lineaire([92, 108, 150]) : lineaire([138, 146, 158])) : lineaire(l.exterieur)).multiplyScalar(1.9);
	const clarte = U.amb.value.dot(new THREE.Vector3(0.3, 0.59, 0.11)); // une ombre reste lisible, même sur la roche noire
	if (!nuit && clarte < 1) U.amb.value.multiplyScalar(1 / clarte);
	U.haut.value = Math.max(inverse && !nuit ? 0.5 : 0, E.S[1]);
	U.force.value = (inverse ? 2.6 : l.luminosite) * (nuit ? 0.2 : 0.36);
	U.nuage.value = l.nuages.couverture;
	U.cNuage.value.copy(lineaire(l.nuages.couleur));
	U.expo.value = (l.exposition ?? 1) * (inverse && nuit ? 1.25 : 1);
	if (!nuit) U.expo.value *= Math.min(1, (1.55 / (Math.max(1, clarte) + 2.6 * U.force.value * U.haut.value)) ** 0.85); // comme l'œil, qui se ferme au grand soleil
	U.sat.value = 1 + C.saturation; U.contraste.value = 1 + C.contraste; U.teinte.value.copy(lineaire(C.teinte));
}
export function uniformes() {
	const v3 = () => ({ value: new THREE.Vector3() }), f = (v = 0) => ({ value: v });
	return { S: v3(), brume: v3(), declin: v3(), amb: v3(), cNuage: v3(), teinte: v3(), densite: f(), eblouissement: f(), nuit: f(), haut: f(), force: f(), nuage: f(), expo: f(1), sat: f(1), contraste: f(1),
		grain: f(null), matieres: f(textureMatieres()), leger: f(0), cielCube: f(null), carte1: f(null), carte2: f(null), foret: f(null), contact: f(null), taille: f(1), temps: f(), pres: { value: 4 }, loinArbres: f(500), ombres: f(null), versOmbre: f(new THREE.Matrix4()), avecOmbre: f(), pas: f(1 / 1024), lampe: v3(), foyer: { value: new THREE.Vector4() } };
}

export const OUTILS = `
precision highp float; precision highp sampler2D; uniform float leger;
uniform sampler2D contact, grain, carte1, carte2, foret, ombres; uniform samplerCube cielCube; uniform mat4 versOmbre;
uniform vec3 S, brume, declin, amb, cNuage, teinte, lampe; uniform vec4 foyer;
uniform float densite, eblouissement, nuit, haut, force, nuage, expo, sat, contraste, taille, temps, loinArbres, avecOmbre, pas;
float ha(vec3 p){ p=fract(p*.3183099+.1); p*=17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
vec3 teinteSoleil(){ return mix(vec3(1.,.62,.36),vec3(1.,.95,.86),smoothstep(.12,.6,haut))*mix(1.,.55,nuit)*mix(vec3(1.),vec3(.6,.75,1.2),nuit); }
vec3 fondCiel(vec3 d){ float h=max(d.y,0.);
	vec3 z=mix(vec3(.10,.26,.58),vec3(.004,.008,.022),nuit); z=mix(z,z*vec3(1.1,.8,.8)+declin*.12*(1.-nuit),1.-smoothstep(.1,.5,haut));
	vec3 c=mix(mix(brume,declin,.35)*mix(1.,.12,nuit),z,1.-exp(-h*3.6)); float s=max(dot(d,S),0.);
	return c+teinteSoleil()*(pow(s,24.)*.32*(.5+eblouissement)+pow(s,5.)*.13*(.5+eblouissement)); }
vec3 cielVu(vec3 d){ vec3 s=textureCube(cielCube,vec3(d.x,max(d.y,.004),d.z)).rgb; return s*s*4.; }
vec3 voiler(vec3 c, vec3 p){ vec3 v=p-cameraPosition; float dist=length(v); float f=1.-exp(-pow(dist*densite*mix(.55,1.,exp(-max(p.y,0.)*.0016)),1.15)); v/=dist; vec3 b=mix(fondCiel(normalize(vec3(v.x,.03+max(v.y,0.)*.4,v.z))),brume*mix(1.,.1,nuit),.4); return mix(c,b,clamp(f,0.,.985)); }
vec3 finir(vec3 c){ c*=expo; c*=teinte; c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14); float l=dot(c,vec3(.3,.59,.11)); c=mix(vec3(l),c,sat*.78); c=pow(clamp(c,0.,1.),vec3(1./2.2)); return clamp((c-.5)*contraste+.5,0.,1.); }
vec3 sage(vec3 a){ return a*mix(1.,.54,smoothstep(.16,.8,dot(a,vec3(.3,.59,.11)))); } // un sol clair en plein soleil n'est pas une ampoule
vec2 surCarte(vec3 p){ return p.xz/taille+.5; }
float appuis(vec3 p){ float a=texture2D(contact,surCarte(p),1.).r*.5+texture2D(contact,surCarte(p),2.5).r*.5; return 1.-.62*a; } // sous les murs et les objets, le ciel éclaire moins
float un(vec3 q){ return step(q.z,texture2D(ombres,q.xy).r); }
float portee(vec3 p){ if(avecOmbre<.5) return 1.; vec3 q=(versOmbre*vec4(p,1.)).xyz; vec2 e=min(q.xy,1.-q.xy); float bord=min(e.x,e.y); if(bord<0.||q.z>1.) return 1.; q.z-=.0012;
	float a=fract(52.98*fract(dot(floor(gl_FragCoord.xy),vec2(.0671,.00584))))*6.283, l=0.; int nb=leger>.5?4:9; for(int i=0;i<nb;i++){ float r=sqrt((float(i)+.5)/float(nb))*2.3*pas, t=a+float(i)*2.4; l+=un(q+vec3(cos(t)*r,sin(t)*r,0.)); }
	return mix(1.,l/float(nb),smoothstep(0.,.1,bord)); }
vec4 gr(vec3 p, vec3 n, float e){ vec3 a=abs(n); vec2 u=a.y>.62?p.xz:(a.x>a.z?p.zy:p.xy); return texture2D(grain,u*e); }
vec3 feuVu(vec3 p, vec3 n){ vec3 v=foyer.xyz-p; float d=length(v); return nuit*vec3(1.,.58,.24)*(.45+.55*max(dot(n,v/max(d,.01)),0.))*2.2*(1.-smoothstep(foyer.w*.55,foyer.w,d))*(1.+.06*sin(temps*9.)+.04*sin(temps*23.)); }
vec3 veilleuse(vec3 p, vec3 n){ vec3 v=lampe-p; float d=length(v); return nuit*vec3(1.,.72,.42)*max(.25+.75*dot(n,v/max(d,.01)),0.)*.9*exp(-d*.075)+(foyer.w>0.?feuVu(p,n):vec3(0.)); }
${LIRE_MATIERE}`;
const OCTA = "vec3 octa(vec2 e){ e/=127.; vec3 n=vec3(e.x,1.-abs(e.x)-abs(e.y),e.y); if(n.y<0.) n.xz=(1.-abs(n.zx))*vec2(n.x>=0.?1.:-1.,n.z>=0.?1.:-1.); return normalize(n); }";
const projeter = "gl_Position=projectionMatrix*viewMatrix*vec4(vp,1.);";
export const matiere = (U, vertexShader, fragmentShader, plus = {}) => new THREE.ShaderMaterial({ uniforms: { ...U, ...(plus.uniforms ?? {}) }, vertexShader, fragmentShader: OUTILS + fragmentShader, ...plus.options });

// ------------------------------------------------------------------ sol
// genres : 0 roche, 1 herbe, 2 neige, 3 litière, 4 lave, 5 pavés, 6 sable, 7 terre, 8 bitume
export const sol = (U, E) => matiere(U,
	`${OCTA} uniform float taille; attribute vec4 couleur; attribute vec2 oct; varying vec3 vp, vn, vc; varying vec4 vg, vh;
	void main(){ vp=position/16.+vec3(-taille*.5,${E.y0.toFixed(1)},-taille*.5); vn=octa(oct); vc=couleur.rgb/255.; float g=floor(couleur.a+.5); vg=vec4(g==1.,g==2.,g==3.,g==4.); vh=vec4(g==5.,g==6.,g==7.,g==8.); ${projeter} }`,
	`varying vec3 vp, vn, vc; varying vec4 vg, vh;
	const float COUCHE[9]=float[9](0.,1.,2.,3.,0.,9.,4.,5.,6.), TAILLE[9]=float[9](.05,.12,.055,.075,.05,.1,.075,.085,.09), RELIEF[9]=float[9](1.1,.75,.5,.8,1.1,.5,.65,.9,.6);
	void main(){ vec3 n=normalize(vn); float dist=length(vp-cameraPosition), pres=exp(-dist*.006); vec2 uv=surCarte(vp);
		float plat=smoothstep(.35,.7,n.y); vec3 a=pow(mix(vc,texture2D(carte1,uv).rgb,plat),vec3(2.2)); vec3 dc=texture2D(carte2,uv+n.xz*(1.-plat)*8./taille).rgb;
		float w[9]; w[1]=vg.x; w[2]=vg.y; w[3]=vg.z; w[4]=vg.w; w[5]=vh.x; w[6]=vh.y; w[7]=vh.z; w[8]=vh.w; w[0]=max(0.,1.-vg.x-vg.y-vg.z-vg.w-vh.x-vh.y-vh.z-vh.w);
		// les deux matières les plus présentes ; la plus haute recouvre l'autre, comme l'herbe au bord d'un chemin
		int i1=0, i2=0; float p1=-1., p2=-1.; for(int i=0;i<9;i++){ if(w[i]>p1){ p2=p1; i2=i1; p1=w[i]; i1=i; } else if(w[i]>p2){ p2=w[i]; i2=i; } }
		float dune=texture2D(grain,vp.xz*.0017).r, large=texture2D(grain,vp.xz*.011).a;
		Mat m=enveloppe(vp,n,TAILLE[i1],COUCHE[i1]); float fort=RELIEF[i1];
		if(p2>.06&&dist<(leger>.5?60.:420.)){ Mat q=enveloppe(vp,n,TAILLE[i2],COUCHE[i2]); float t=smoothstep(-.14,.14,(p2-p1)*.9+(q.haut-m.haut)*.55); m.pente=mix(m.pente,q.pente,t); m.clair=mix(m.clair,q.clair,t); fort=mix(fort,RELIEF[i2],t); }
		float roche=w[0]+w[4];
		vec4 g1=gr(vp,n,.021); vec3 h=abs(n.y)>.62?vec3(g1.g-.5,0.,g1.b-.5):(abs(n.x)>abs(n.z)?vec3(0.,g1.b-.5,g1.g-.5):vec3(g1.g-.5,g1.b-.5,0.));
		n=normalize(n-h*1.1*roche-m.pente*fort*mix(.35,1.,pres));
		a*=mix(1.,m.clair,mix(.85,1.,pres))*(.74+.52*dune)*(.86+.3*large);
		if(roche>.2){ a*=mix(1.,.76+.48*texture2D(grain,vec2((vp.x+vp.z)*.003,vp.y*.035+g1.r*.12)).r,roche*(1.-plat*.6)); }
		if(w[5]>.5&&dist<170.){ vec2 g=vp.xz*.95, gi=floor(g), vers=vec2(0.); float d1=9., d2=9., id=0.; for(int i=-1;i<2;i++) for(int j=-1;j<2;j++){ vec2 c=gi+vec2(float(i),float(j)); vec2 q=g-(c+.5+.32*(vec2(ha(vec3(c,1.)),ha(vec3(c,7.)))*2.-1.)); float l=length(q); if(l<d1){d2=d1;d1=l;vers=q;id=ha(vec3(c,3.));} else if(l<d2) d2=l; } float net=exp(-dist*.014), joint=smoothstep(.03,.2,d2-d1); a*=mix(1.,mix(.42,.84+.36*id,joint),net); n=normalize(n+vec3(vers.x,0.,vers.y)*.55*(1.-smoothstep(.12,.4,d2-d1))*net); }
		vec4 bois=texture2D(foret,uv); float loin=smoothstep(loinArbres*.75,loinArbres,dist); a=mix(a,bois.rgb*bois.rgb*(.5+.8*g1.r),bois.a*loin*.9*step(.2,vn.y));
		a=sage(a); float o=dc.r*portee(vp+vn*.3)*(1.-.35*bois.a*(1.-loin)*(1.-avecOmbre)), pied=appuis(vp);
		vec3 lum=teinteSoleil()*force*max(dot(n,S),0.)*o*2.6+amb*dc.g*pied*mix(.74,1.,o)*(.62+.38*n.y)*mix(1.,.35,nuit)+vec3(.05,.045,.035)*(1.-nuit)*dc.g*(1.-n.y)+veilleuse(vp,n);
		vec3 c=a*lum; c+=w[4]*vec3(2.6,.55,.08)*smoothstep(.45,.75,texture2D(grain,vp.xz*.02+temps*.002).r)*1.6;
		float mouille=w[2]*.12+(w[6]+w[7])*.02; c+=mouille*teinteSoleil()*pow(max(dot(reflect(-S,n),normalize(cameraPosition-vp)),0.),18.)*o;
		gl_FragColor=vec4(finir(voiler(c,vp)),1.); }`, { options: { side: THREE.DoubleSide } });

// ------------------------------------------------------------------ eau
export const eau = (U, E) => matiere(U,
	`varying vec3 vp; void main(){ vp=position; ${projeter} }`,
	`uniform vec3 cEau; uniform float reflet, transp; varying vec3 vp;
	void main(){ vec3 v=normalize(vp-cameraPosition); float d=length(vp-cameraPosition), pres=exp(-d*.0045); vec2 uv=surCarte(vp); bool dedans=uv.x>0.&&uv.x<1.&&uv.y>0.&&uv.y<1.; float prof=dedans?texture2D(carte2,uv).b*42.5:60.;
		vec2 q=vp.xz; vec4 a=texture2D(grain,q*.012+temps*vec2(.006,.004)), b=texture2D(grain,q*.05-temps*vec2(.013,-.009)); vec2 p=(a.gb-.5)*.22+(b.gb-.5)*.3*pres+(texture2D(grain,q*.19+temps*vec2(-.03,.021)).gb-.5)*.26*exp(-d*.03); vec3 n=normalize(vec3(p.x,1.,p.y)); if(v.y>0.) n=-n;
		float fr=.03+.97*pow(1.-max(dot(-v,n),0.),5.); vec3 rf=reflect(v,n); rf.y=abs(rf.y); float o=dedans?texture2D(carte2,uv).r:1.;
		vec3 c=cEau*(amb*.9+teinteSoleil()*force*.55*(.4+.6*o))*mix(1.,.3,nuit); c=mix(c,cielVu(rf),clamp(fr*(.55+reflet*.6),0.,1.)); c+=teinteSoleil()*pow(max(dot(rf,S),0.),220.)*2.2*o;
		float ecume=smoothstep(3.4,.3,prof+sin(temps*.9+a.r*9.)*.5)*smoothstep(.42,.62,b.a); c=mix(c,vec3(.85)*(amb+teinteSoleil()*force*.5),ecume*.6*(1.-nuit*.8));
		gl_FragColor=vec4(finir(voiler(c,vp)),max(clamp(1.-transp*exp(-prof*.09)*1.3,.3,1.),fr)); }`,
	{ uniforms: { cEau: { value: lineaire(E.eauCouleur?.couleur ?? [40, 90, 110]) }, reflet: { value: E.eauCouleur?.reflet ?? 0.5 }, transp: { value: E.eauCouleur?.transparence ?? 0.4 } }, options: { transparent: true, side: THREE.DoubleSide } });

// ------------------------------------------------------------------ ciel (dessiné dans un cube, puis relu)
const CIEL_V = "varying vec3 d; void main(){ d=position; vec4 p=projectionMatrix*mat4(mat3(viewMatrix))*vec4(position,1.); gl_Position=p.xyww; }";
export const cielSource = (U) => matiere(U, CIEL_V, `varying vec3 d;
	float fb(vec2 p){ return texture2D(grain,p*.06).r*.62+texture2D(grain,p*.17+.3).a*.38; }
	void main(){ vec3 v=normalize(d), c=fondCiel(v); if(v.y>.004){ vec2 q=v.xz/(v.y+.09)*1.2; float n=fb(q), n2=fb(q+S.xz*.35), m=smoothstep(.72-nuage*.42,.86-nuage*.3,n);
		vec3 cn=mix(cNuage*.5,cNuage*1.05+teinteSoleil()*.25,clamp(.6+(n-n2)*4.,0.,1.))*mix(1.,.07,nuit); c=mix(c,cn,m*smoothstep(.004,.17,v.y)*.88); }
		gl_FragColor=vec4(sqrt(clamp(c/4.,0.,1.)),1.); }`, { options: { side: THREE.DoubleSide, depthWrite: false, depthTest: false } });
export const ciel = (U) => matiere(U, CIEL_V, `varying vec3 d; void main(){ vec3 v=normalize(d), c=cielVu(v); float s=max(dot(v,S),0.); c+=teinteSoleil()*(smoothstep(.99965,.99985,s)*12.+pow(s,900.)*4.)*(1.-nuit*.75);
	vec3 e=floor(v*210.); float h=ha(e); c+=nuit*step(.9965,h)*smoothstep(.04,.2,v.y)*(.5+.5*sin(temps*2.+h*900.))*.8*smoothstep(.5,.1,length(fract(v*210.)-.5)); gl_FragColor=vec4(finir(c),1.); }`, { options: { side: THREE.DoubleSide, depthWrite: false } });

// ------------------------------------------------------------------ constructions
const PIECE_V = `attribute vec3 iP, iT; attribute vec4 iQ, iC; attribute vec2 iM; varying vec3 vp, vn, vc, vl, vq; varying vec2 vm, vt; varying mat3 tourne;
	vec3 tourner(vec3 v){ return v+2.*cross(iQ.xyz,cross(iQ.xyz,v)+iQ.w*v); }
	void main(){ vl=position*iT; vq=normal; vp=tourner(vl)+iP; vn=normalize(tourner(normal/iT)); vc=iC.rgb; vm=iM; vec3 an=abs(normal); vt=an.y>.6?iT.xz:an.x>an.z?iT.zy:iT.xy; tourne=mat3(tourner(vec3(1.,0.,0.)),tourner(vec3(0.,1.,0.)),tourner(vec3(0.,0.,1.))); ${projeter} }`;
export const piece = (U, verre) => matiere(U, PIECE_V, `varying vec3 vp, vn, vc, vl, vq; varying vec2 vm, vt; varying mat3 tourne;
	void main(){ vec3 n=normalize(vn), v=cameraPosition-vp; float dist=length(v); if(dot(n,v)<0.) n=-n; vec3 aq=abs(vq); vec2 f=aq.y>.6?vl.xz:aq.x>aq.z?vl.zy:vl.xy; float k=1., m=vm.x;
		vec4 g=gr(vp,n,.11); float net=exp(-dist*.012), couche=-1.; vec2 u2=f; float releve=.5; // matière vue de près
		if(m<.5){ k=.8+.4*g.r; couche=9.; u2=f*.12; }
		else if(m<1.5){ vec2 w=vt.x>vt.y?f.yx:f; k=.83+.34*texture2D(grain,w*vec2(.5,.04)+floor(vp.xz*.2)*.13).r; couche=7.; u2=w*.22; } // le fil suit la longueur
		else if(m<2.5){ float r=floor(f.y/1.1+.5), id=ha(vec3(r,floor(vp.x*.1),3.)), j=abs(fract(f.y/1.1+.5)-.5)*2.; k=(.74+.5*texture2D(grain,vec2(f.x*.04+id,f.y*.5)).r)*(.88+.24*id)*(1.-.6*net*smoothstep(.86,.97,j)); couche=7.; u2=vec2(f.y*.24+id*7.,f.x*.17+id*3.); k=.45+.55*k; }
		else if(m<4.5){ float pas=m<3.5?.75:.95, lar=m<3.5?.62:.9, r=floor(f.y/pas); vec2 u=vec2(f.x/lar+.5*mod(r,2.),f.y/pas), q=fract(u); float id=ha(vec3(floor(u.x),r,7.)); float j=smoothstep(0.,.2,q.y)*mix(1.,.8+.2*sin(q.x*3.14159),m<3.5?1.:.35)*smoothstep(0.,.07,min(q.x,1.-q.x)+.02); k=(.5+.5*mix(.8,j,net))*(.78+.44*id*net+.22*(1.-net))*(.8+.4*g.r); couche=9.; u2=f*.2; releve=.4; }
		else if(m<5.5){ float r=floor(f.y/.62); vec2 u=vec2(f.x/1.5+.5*mod(r,2.),f.y/.62), q=fract(u); float id=ha(vec3(floor(u.x),r,9.)), j=smoothstep(0.,.12,min(q.y,1.-q.y))*smoothstep(0.,.05,min(q.x,1.-q.x)); k=mix(.95,mix(1.25,.72+.4*id,j),net)*(.85+.3*g.r); couche=9.; u2=f*.25; }
		else if(m<6.5){ k=.68+.36*g.r+.3*g.a; couche=9.; u2=f*.12; }
		if((m<.5||m>5.5&&m<6.5)&&min(vt.x,vt.y)>3.6){ vec2 u=f/vec2(4.6,2.4); float r=floor(u.y); u.x+=.5*mod(r,2.)+.18*ha(vec3(r,2.,4.)); vec2 q=abs(fract(u)-.5)*vec2(4.6,2.4); float id=ha(vec3(floor(u.x),r,11.)), j=smoothstep(.0,.13,min(2.3-q.x,1.2-q.y)+.05*(g.r-.5)); k*=mix(1.,mix(.45,.84+.3*id,j),net); }
		if(m>6.5&&m<7.5){ k=.88+.18*g.r; couche=8.; u2=f*.1; releve=.35; }
		else if(m>7.5&&m<8.5){ k=.94+.1*g.r; }
		else if(m>8.5&&m<9.5){ couche=11.; u2=f*.11; releve=.3; }
		else if(m>12.5&&m<13.5){ couche=10.; u2=f*.4; releve=.4; }
		else if(m>13.5&&m<14.5){ vec2 u=f/3.2; float r=floor(u.y); u.x+=.5*mod(r,2.); vec2 q=abs(fract(u)-.5); float id=ha(vec3(floor(u.x),r,5.)), j=1.-smoothstep(.465,.49,max(q.x,q.y)); k=mix(.9,mix(.5,.84+.26*id,j),net)*(.9+.2*g.r); couche=9.; u2=f*.13+id*5.; releve=.3; }
		else if(m>14.5&&m<18.5){ k=.85+.3*g.r; couche=m<15.5?6.:m<16.5?5.:m<17.5?1.:3.; u2=f*.1; releve=.7;
			if(m>16.5&&m<17.5&&vc.r>vc.g*1.08){ vec2 w=vt.x>vt.y?f:f.yx; float r=floor(w.y/1.3+.35*texture2D(grain,vec2(w.x*.05,.2)).r); k=(.62+.42*texture2D(grain,vec2(w.x*.55+r*.31,w.y*.035)).r+.3*texture2D(grain,vec2(w.x*.21,w.y*.02+r*.17)).a)*(1.-.4*net*smoothstep(.75,1.,fract(w.y/1.3+.35*texture2D(grain,vec2(w.x*.05,.2)).r))); couche=7.; u2=vec2(w.x*.5,w.y*.13); releve=.6; } } // chaume
		else if(m>9.5) k=.94+.1*g.r;
		if(couche>=0.&&dist<260.){ vec4 t=fine(u2,couche); k*=mix(1.,t.b,.8); if(m>.5&&m<1.5&&vt.x>vt.y) t.rg=t.gr; vec3 e1=aq.x>.6&&aq.x>aq.z?vec3(0.,0.,1.):vec3(1.,0.,0.), e2=aq.y>.6?vec3(0.,0.,1.):vec3(0.,1.,0.); vec2 r=couche>6.5&&couche<7.5&&m>1.5?t.gr:t.rg; n=normalize(n-(tourne*(e1*r.x+e2*r.y))*releve*exp(-dist*.01)); }
		vec3 a=sage(vc*vc*k); float o=portee(vp+n*.15)*texture2D(carte2,surCarte(vp)).r;
		vec3 c=a*(teinteSoleil()*force*max(dot(n,S),0.)*2.4*o+amb*mix(.72,1.,o)*(.62+.38*n.y)*mix(1.,.35,nuit)+vec3(.03)*(1.-nuit)+veilleuse(vp,n));
		if(m>11.&&m<12.5) c=vc*vc*mix(1.6,2.6,nuit)+pow(vc,vec3(6.))*.6; // néon
		float al=1.; ${verre ? "al=1.-vm.y; vec3 r=reflect(-v/dist,n); float fr=.05+.95*pow(1.-max(dot(v/dist,n),0.),5.); c=mix(c,cielVu(vec3(r.x,abs(r.y),r.z)),m>11.&&m<12.5?0.:clamp(fr+.12,0.,1.)); al=max(al,fr);" : ""}
		if(m>9.5&&m<10.5&&nuit>.5){ float h=ha(floor(vp*.12)); c+=vec3(1.,.62,.26)*step(.45,h)*(.5+.5*h)*1.3; al=max(al,.85); }
		gl_FragColor=vec4(finir(voiler(c,vp)),al); }`, { options: { side: THREE.DoubleSide, transparent: verre, depthWrite: !verre } });

// ------------------------------------------------------------------ habitants, animaux, objets
export const MAX_OS = 40;
const PEAU_V = (os) => `${OCTA} uniform float ech; ${os ? `uniform mat4 os[${os}]; uniform mat4 place;` : "attribute vec4 iA, iB, iC;"} attribute vec4 couleur, divers; attribute vec2 oct; varying vec3 vp, vn, vc${os ? "" : ", vl, vq; varying mat3 tour"}; varying float ve;
	void main(){ vec4 p=vec4(position*ech,1.); vec3 n=octa(oct); ${os ? "" : "vl=p.xyz; vq=n; tour=transpose(mat3(normalize(iA.xyz),normalize(iB.xyz),normalize(iC.xyz)));"} vc=couleur.rgb/255.; ve=couleur.a;
	${os ? "mat4 m=place*os[int(divers.x+.5)]; vp=(m*p).xyz; vn=mat3(m)*n;" : "vp=vec3(dot(iA,p),dot(iB,p),dot(iC,p)); vn=vec3(dot(iA.xyz,n),dot(iB.xyz,n),dot(iC.xyz,n));"} ${projeter} }`;
export const peau = (U, { os = 0, verre = false, ech = 1, opaque = 1 } = {}) => matiere(U, PEAU_V(os), `uniform float opaque; varying vec3 vp, vn, vc${os ? "" : ", vl, vq; varying mat3 tour"}; varying float ve;
	void main(){ vec3 n=normalize(vn), v=normalize(cameraPosition-vp); if(dot(n,v)<0.) n=-n; float e=floor(ve+.5);
		vec2 bg=e<.5?vec2(.07,.24):e<1.5?vec2(.9,.1):e<2.5?vec2(1.2,0.):e<3.5?vec2(0.):e<4.5?vec2(.07,.3):e<5.5?vec2(.05,.34):e<6.5?vec2(.03,.16):e<7.5?vec2(0.,.4):e<8.5?vec2(.14,.2):vec2(.5,.04); // éclat, grain
		// feuilles qui se recouvrent : chacune a son sens, sa teinte et sa nervure ; entre elles, l'ombre
		float feuille=1.; if(e>6.5&&e<7.5){ float pres=1.-smoothstep(35.,80.,distance(vp,cameraPosition)); if(pres>0.){ vec3 q=vp*3., b=floor(q-.5), pli=vec3(0.); float haut=-1., teinte=.34; for(int i=0;i<8;i++){ vec3 k=b+vec3(mod(float(i),2.),mod(floor(float(i)*.5),2.),floor(float(i)*.25)), r=vec3(ha(k),ha(k+7.),ha(k+13.)), w=q-(k+.2+.6*r);
			w-=n*dot(w,n); vec3 s=normalize(r.zxy-.5+vec3(.01)); s=normalize(s-n*dot(s,n)+vec3(1e-4)); vec3 t=cross(n,s); float u=dot(w,s)/.78, v=dot(w,t)/(.36*(1.-.45*u)), l=u*u+v*v, p=ha(k+3.); if(l<1.&&p>haut){ haut=p; teinte=(.72+.62*p)*(1.-.35*l*l)*(1.+.22*(1.-smoothstep(.03,.12,abs(v)))); pli=t*(v>0.?.38:-.38)+s*(p-.5)*.7; } }
			feuille=mix(1.,teinte,pres); n=normalize(n+pli*pres); } }
		${os ? "" : "float couche=e>3.5&&e<4.5?7.:e>4.5&&e<5.5?9.:e>5.5&&e<6.5?10.:-1.; if(couche>0.&&distance(vp,cameraPosition)<130.){ Mat t=enveloppe(vl,normalize(vq),couche<7.5?.3:couche<9.5?.14:.42,couche); feuille=mix(1.,t.clair,couche<7.5?.42:.8); n=normalize(n-tour*t.pente*(couche<7.5?.25:.45)); }"}
		float o=portee(vp+n*.12)*texture2D(carte2,surCarte(vp)).r; vec3 a=vc*vc*feuille*(1.-bg.y*.5+bg.y*gr(vp,n,.4).r);
		vec3 c=a*(teinteSoleil()*force*max(dot(n,S)*.88+.12,0.)*2.5*o+amb*mix(.72,1.,o)*(.66+.34*n.y)*mix(1.,.35,nuit)+veilleuse(vp,n));
		c+=teinteSoleil()*force*o*pow(max(dot(normalize(v+S),n),0.),24.+bg.x*60.)*bg.x; vec3 r=reflect(-v,n); float fr=.04+.96*pow(1.-max(dot(v,n),0.),5.); c+=cielVu(vec3(r.x,abs(r.y),r.z))*bg.x*(.1+fr*.6);
		if(e>2.5&&e<3.5) c=vc*vc*mix(1.8,2.6,nuit);
		gl_FragColor=vec4(finir(voiler(c,vp)),${verre ? "min(1.,opaque+fr*.5)" : "1."}); }`,
	{ uniforms: { ech: { value: ech }, opaque: { value: opaque }, ...(os ? { os: { value: Array.from({ length: os }, () => new THREE.Matrix4()) }, place: { value: new THREE.Matrix4() } } : {}) }, options: { side: verre ? THREE.FrontSide : THREE.DoubleSide, transparent: verre, depthWrite: !verre } });

// ------------------------------------------------------------------ nature
const NATURE_V = `${OCTA} uniform float ech, echUv, temps, vent; attribute vec4 iA; attribute vec2 iE, oct; attribute float clair; varying vec3 vp, vn; varying vec2 vu; varying float vk;
	void main(){ vec3 p=position*ech; float c=cos(iA.w), s=sin(iA.w); vec3 n=octa(oct); vu=uv*echUv; vk=clair/255.;
		float b=vent*min(p.y*.012,.8)*(sin(temps*1.3+iA.x*.05+iA.z*.04)+.4*sin(temps*3.1+iA.x*.4+p.y*.2)); p*=vec3(iE.x,iE.y,iE.x);
		vp=vec3(p.x*c-p.z*s,p.y,p.x*s+p.z*c)+iA.xyz; vp.xz+=b; vn=vec3(n.x*c-n.z*s,n.y,n.x*s+n.z*c); ${projeter} }`;
const TROU = "if(texture2D(carte,vu,-.8).a<.42) discard;";
export function plante(U, t) {
	const uniforms = { carte: { value: t.image }, ech: { value: t.e }, echUv: { value: t.uv }, vent: { value: t.vent } };
	return {
		vue: matiere(U, NATURE_V, `uniform sampler2D carte; varying vec3 vp, vn; varying vec2 vu; varying float vk; uniform float pres;
			void main(){ ${t.decoupe ? "if(distance(vp,cameraPosition)<pres*(.6+.4*fract(52.98*fract(dot(floor(gl_FragCoord.xy),vec2(.0671,.00584)))))) discard;" : ""} ${t.decoupe ? TROU : ""} vec3 n=dot(vn,vn)>1e-6?normalize(vn):vec3(0.,1.,0.); vec3 a=pow(texture2D(carte,vu).rgb,vec3(2.2))*mix(.42,1.,vk); ${t.nom === "herbe" ? "n=vec3(0.,1.,0.); a*=1.7;" : ""} float o=portee(vp+n*.25)*texture2D(carte2,surCarte(vp)).r;
			float dif=max(dot(n,S),0.); ${t.decoupe ? "dif=dif*.85+.1;" : ""} vec3 c=a*(teinteSoleil()*force*dif*o*2.6+amb*mix(.62,1.,o)*mix(.75,1.,vk)*(.66+.34*n.y)*mix(1.,.35,nuit)+veilleuse(vp,n)); gl_FragColor=vec4(finir(voiler(c,vp)),1.); }`, { uniforms }),
		ombre: new THREE.ShaderMaterial({ uniforms: { temps: U.temps, ...uniforms }, side: THREE.DoubleSide, vertexShader: NATURE_V, fragmentShader: `precision highp float; uniform sampler2D carte; varying vec2 vu; void main(){ ${t.decoupe ? TROU : ""} gl_FragColor=vec4(1.); }` }),
	};
}
// Brins d'herbe dressés, à la couleur du sol qui les porte.
export const brins = (U) => matiere(U, `uniform sampler2D carte1; uniform float temps, taille; attribute vec4 iA; attribute vec2 iE; attribute vec4 brin; varying vec3 vp, va; varying float vh;
	void main(){ vh=position.y; float c=cos(iA.w), s=sin(iA.w); vec3 p=position; p.xz*=iE.x; p.y*=iE.y; vp=vec3(p.x*c-p.z*s,p.y,p.x*s+p.z*c)+iA.xyz;
		float v=vh*vh*iE.y*(.10*sin(temps*1.7+iA.x*.11+iA.z*.07)+.05*sin(temps*4.3+iA.x*.9+brin.x*9.)); vp.x+=v; vp.z+=v*.6;
		vec3 sol=texture2D(carte1,iA.xz/taille+.5).rgb; va=pow(sol,vec3(2.2))*(.75+.6*brin.x)*mix(vec3(1.),vec3(1.14,1.05,.72),brin.y*.8); ${projeter} }`,
	`varying vec3 vp, va; varying float vh;
	void main(){ float o=portee(vp+vec3(0.,.3,0.))*texture2D(carte2,surCarte(vp)).r; vec3 v=normalize(cameraPosition-vp), n=vec3(0.,1.,0.); vec3 a=sage(va*mix(.42,1.5,vh));
		float travers=pow(max(dot(-v,S),0.),3.)*vh; // le soleil passe à travers la pointe
		vec3 c=a*(teinteSoleil()*force*o*(max(S.y,0.)*2.4+travers*2.2)+amb*mix(.72,1.,o)*mix(.55,1.,vh)*mix(1.,.35,nuit)+veilleuse(vp,n)); gl_FragColor=vec4(finir(voiler(c,vp)),1.); }`, { options: { side: THREE.DoubleSide } });
export function touffeDeBrins(nb = 9) {
	const p = [], b = [], t = [];
	for (let k = 0; k < nb; k++) {
		const a = k * 2.4, r = 0.62 * Math.sqrt((k + 0.4) / nb), cap = a * 1.7, h = 0.6 + 0.4 * ((k * 0.618) % 1), l = 0.045, plie = 0.16 + 0.3 * ((k * 0.37) % 1), x = Math.cos(a) * r, z = Math.sin(a) * r, v = p.length / 3, g = [(k * 0.618) % 1, (k * 0.271) % 1, 0, 0];
		for (const [u, w] of [[0, 1], [0.55, 0.75]]) for (const e of [-1, 1]) { p.push(x + Math.cos(cap) * plie * u * u + Math.sin(cap) * l * w * e, h * u, z + Math.sin(cap) * plie * u * u - Math.cos(cap) * l * w * e); b.push(...g); }
		p.push(x + Math.cos(cap) * plie, h, z + Math.sin(cap) * plie); b.push(...g);
		t.push(v, v + 1, v + 2, v + 2, v + 1, v + 3, v + 2, v + 3, v + 4);
	}
	const g = new THREE.BufferGeometry(); g.setAttribute("position", new THREE.Float32BufferAttribute(p, 3)); g.setAttribute("brin", new THREE.Float32BufferAttribute(b, 4)); g.setIndex(t);
	return g;
}
// Mots peints sur les panneaux.
export const ecrit = (U, image) => matiere(U, `varying vec3 vp, vn; varying vec2 vu; void main(){ vp=position; vn=normal; vu=uv; ${projeter} }`, `uniform sampler2D mots; varying vec3 vp, vn; varying vec2 vu;
	void main(){ vec4 t=texture2D(mots,vu); if(t.a<.02) discard; vec3 a=pow(t.rgb/max(t.a,.01),vec3(2.2)); float o=portee(vp+vn*.2); gl_FragColor=vec4(finir(voiler(a*(teinteSoleil()*force*max(dot(vn,S),0.)*1.6*o+amb*.7+.25*nuit),vp)),t.a); }`, { uniforms: { mots: { value: image } }, options: { transparent: true, depthWrite: false, side: THREE.DoubleSide } });
// Ombre seule (dessinée depuis le soleil)
export const ombrePiece = () => new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: PIECE_V, fragmentShader: "precision highp float; void main(){ gl_FragColor=vec4(1.); }" });
export const ombrePeau = (ech) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { ech: { value: ech } }, vertexShader: PEAU_V(0), fragmentShader: "precision highp float; void main(){ gl_FragColor=vec4(1.); }" });
export const rond = (U) => new THREE.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: U, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2, vertexShader: "varying vec2 q; void main(){ q=position.xz; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }", fragmentShader: "precision highp float; varying vec2 q; void main(){ gl_FragColor=vec4(0.,0.,0.,.42*smoothstep(1.,.25,length(q))); }" });
