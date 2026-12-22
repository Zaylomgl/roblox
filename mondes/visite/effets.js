// Ce qui bouge dans l'air : pluie, neige, cendres, étincelles, flammes, lucioles, colonne de lumière.
import * as THREE from "three";
import { matiere } from "./rendu.js";

const borne = (v, a, b) => Math.max(a, Math.min(b, v));
// chute, vent, taille (px à 10 studs), couleur, force, trait (longueur d'une goutte), gris du ciel, brume
export const TEMPS = {
	clair: null,
	nuageux: { gris: 0.55 },
	brume: { gris: 0.35, voile: 4.5 },
	pluie: { chute: 95, vent: 8, trait: 2.6, couleur: [0.72, 0.8, 0.88], force: 0.4, gris: 0.7, voile: 1.7, pluie: 0.8 },
	orage: { chute: 120, vent: 22, trait: 3.6, couleur: [0.7, 0.78, 0.9], force: 0.5, gris: 1, voile: 2.1, pluie: 1, eclairs: true },
	neige: { chute: 9, vent: 4, taille: 26, couleur: [1, 1, 1], force: 0.9, gris: 0.45, voile: 2 },
	cendres: { chute: 6, vent: 6, taille: 22, couleur: [0.24, 0.23, 0.24], force: 0.8, gris: 0.6, voile: 2 },
	sable: { chute: 3, vent: 60, taille: 16, couleur: [0.9, 0.72, 0.48], force: 0.55, gris: 0.35, voile: 4 },
	feuilles: { chute: 7, vent: 13, taille: 48, couleur: [0.86, 0.4, 0.12], force: 1, feuille: true },
};
const BOITE = 70;
const CHUTE = `attribute vec4 hasard; uniform vec3 oeil, vent; uniform float t, taille, trait, ecran; varying float vf; varying float vh;
	void main(){ vec3 b=vec3(${BOITE.toFixed(1)}); vec3 p=hasard.xyz*b+vent*t*(.8+.4*hasard.w); p.xz+=vec2(sin(t*1.1+hasard.w*40.),cos(t*.9+hasard.w*50.))*(trait>0.?0.:1.6); vec3 r=mod(p-oeil,b)-b*.5;
	r+=normalize(vent)*trait*uv.x; vec4 m=viewMatrix*vec4(r+oeil,1.); gl_Position=projectionMatrix*m; vf=smoothstep(35.,20.,length(r))*smoothstep(1.,4.,length(r)); vh=hasard.w; gl_PointSize=min(40.,taille*ecran*(.6+.8*hasard.w)/max(1.,-m.z)*10.); }`;

export class Meteo {
	constructor(monde, choix) {
		Object.assign(this, { monde, choix, nom: "clair", part: 0, reste: 60 + Math.random() * 60, t: 0, eclair: 0, prochain: 6 });
		const N = 1400, h = new Float32Array(N * 8), uv = new Float32Array(N * 4);
		for (let k = 0; k < N; k++) for (let e = 0; e < 4; e++) h[k * 8 + e] = h[k * 8 + 4 + e] = Math.random();
		for (let k = 0; k < N; k++) uv[k * 4 + 2] = 1;
		const g = new THREE.BufferGeometry(); g.setAttribute("position", new THREE.BufferAttribute(new Float32Array(N * 6), 3)); g.setAttribute("hasard", new THREE.BufferAttribute(h, 4)); g.setAttribute("uv", new THREE.BufferAttribute(uv, 2));
		this.uniforms = { oeil: { value: new THREE.Vector3() }, vent: { value: new THREE.Vector3(0, -1, 0) }, t: { value: 0 }, taille: { value: 1 }, trait: { value: 0 }, ecran: { value: 1 }, couleur: { value: new THREE.Vector3() }, force: { value: 0 }, feuille: { value: 0 } };
		const mat = (point) => new THREE.ShaderMaterial({ uniforms: this.uniforms, transparent: true, depthWrite: false, vertexShader: CHUTE, fragmentShader: `precision highp float; uniform vec3 couleur; uniform float force, feuille; varying float vf, vh;
			void main(){ float a=1.; vec3 c=couleur; ${point ? "vec2 q=gl_PointCoord*2.-1.; if(feuille>.5){ float s=sin(vh*50.),k=cos(vh*50.); q=vec2(q.x*k-q.y*s,q.x*s+q.y*k); a=step(abs(q.x)*1.9,1.-q.y*q.y); c*=vec3(.7+.6*vh,.6+1.*fract(vh*7.),1.); } else a=smoothstep(1.,.2,length(q));" : ""} a*=vf*force; if(a<.01) discard; gl_FragColor=vec4(c,a); }` });
		this.lignes = new THREE.LineSegments(g, mat(false)); this.points = new THREE.Points(g, mat(true));
		for (const o of [this.lignes, this.points]) { o.frustumCulled = false; o.visible = false; o.renderOrder = 6; monde.scene.add(o); }
	}
	// Retient la lumière du monde par beau temps : la météo la voile ensuite.
	retenir() { const U = this.monde.U; this.base = { densite: U.densite.value, force: U.force.value, sat: U.sat.value, nuage: U.nuage.value }; }
	changer(nom) { if (nom !== this.nom) { this.vieux = this.part > 0.05 ? this.nom : null; this.nom = nom; this.part = 0; this.reste = 70 + Math.random() * 80; this.nouveau = true; } }
	tirer() { const l = this.choix, total = l.reduce((s, t) => s + t.poids, 0); let v = Math.random() * total; for (const t of l) { v -= t.poids; if (v < 0) return t.cle; } return "clair"; }
	get pluie() { return (TEMPS[this.nom]?.pluie ?? 0) * this.part; }
	avancer(dt, oeil, q, hauteur, abri) { // → "tonnerre" quand l'éclair est passé
		this.t += dt; this.part = Math.min(1, this.part + dt / 5);
		const T = TEMPS[this.nom] ?? {}, U = this.monde.U, B = this.base, p = this.part, V = this.vieux ? TEMPS[this.vieux] ?? {} : {}, mix = (k, vide) => (V[k] ?? vide) * (1 - p) + (T[k] ?? vide) * p;
		const gris = mix("gris", 0); this.gris = gris;
		U.densite.value = B.densite * mix("voile", 1); U.force.value = B.force * (1 - 0.62 * gris) + this.eclair * 2; U.sat.value = B.sat * (1 - 0.25 * gris); U.nuage.value = B.nuage + (0.95 - B.nuage) * gris;
		const u = this.uniforms, trait = T.trait ?? 0, o = trait ? this.lignes : this.points;
		this.lignes.visible = this.points.visible = false; o.visible = !!T.chute && !abri;
		if (o.visible) { u.oeil.value.copy(oeil); u.vent.value.set(T.vent, -T.chute, T.vent * 0.35); u.t.value = this.t; u.taille.value = (T.taille ?? 1) / 10; u.trait.value = trait; u.ecran.value = hauteur / 800; u.couleur.value.set(...T.couleur).multiplyScalar(U.nuit.value ? 0.45 : 1); u.force.value = T.force * p; u.feuille.value = T.feuille ? 1 : 0; o.geometry.setDrawRange(0, q.herbe ? 2800 : 1200); }
		this.eclair = Math.max(0, this.eclair - dt * 4);
		if (T.eclairs && p > 0.6) { this.prochain -= dt; if (this.prochain <= 0) { this.prochain = 7 + Math.random() * 12; this.eclair = 1; this.gronde = 0.5 + Math.random() * 1.8; } }
		if (this.gronde > 0) { this.gronde -= dt; if (this.gronde <= 0) return "tonnerre"; }
		return null;
	}
}

// Étincelles, poussières, gerbes d'eau : une réserve commune, réutilisée en boucle.
export class Gerbes {
	constructor(scene) {
		const N = this.N = 260; this.k = 0; this.t = 0;
		const g = this.g = new THREE.BufferGeometry(); for (const [nom, n] of [["position", 3], ["elan", 3], ["teinte", 4]]) { const a = new THREE.BufferAttribute(new Float32Array(N * n), n); a.setUsage(THREE.DynamicDrawUsage); g.setAttribute(nom, a); }
		this.u = { t: { value: 0 }, ecran: { value: 1 } };
		this.o = new THREE.Points(g, new THREE.ShaderMaterial({ uniforms: this.u, transparent: true, depthWrite: false, vertexShader: "attribute vec3 elan; attribute vec4 teinte; uniform float t, ecran; varying vec4 v; void main(){ float a=(t-teinte.a)/1.1; v=vec4(teinte.rgb,a<0.||a>1.||teinte.a<=0.?0.:1.-a*a); vec4 m=viewMatrix*vec4(position+elan*a*1.1+vec3(0.,-16.,0.)*a*a,1.); gl_Position=projectionMatrix*m; gl_PointSize=v.a<=0.?0.:ecran*300.*(1.-.5*a)/max(1.,-m.z); }", fragmentShader: "precision highp float; varying vec4 v; void main(){ float a=v.a*smoothstep(1.,.3,length(gl_PointCoord*2.-1.)); if(a<.02) discard; gl_FragColor=vec4(v.rgb,a); }" }));
		this.o.frustumCulled = false; this.o.renderOrder = 7; scene.add(this.o);
	}
	jaillir(x, y, z, couleur, n = 18, fort = 9) {
		const p = this.g.attributes.position, e = this.g.attributes.elan, c = this.g.attributes.teinte;
		for (let q = 0; q < n; q++) { const k = this.k = (this.k + 1) % this.N, a = Math.random() * 6.28, r = Math.random(); p.setXYZ(k, x, y, z); e.setXYZ(k, Math.cos(a) * r * fort, fort * (0.5 + Math.random()), Math.sin(a) * r * fort); c.setXYZW(k, ...couleur.map((v) => v / 255), this.t + 0.001); }
		p.needsUpdate = e.needsUpdate = c.needsUpdate = true;
	}
	avancer(dt, hauteur) { this.t += dt; this.u.t.value = this.t; this.u.ecran.value = hauteur / 800; }
}

// Lucioles la nuit, près du visiteur.
export function lucioles(scene, U, couleur) {
	const N = 70, h = new Float32Array(N * 4), g = new THREE.BufferGeometry(); for (let k = 0; k < N * 4; k++) h[k] = Math.random();
	g.setAttribute("position", new THREE.BufferAttribute(new Float32Array(N * 3), 3)); g.setAttribute("hasard", new THREE.BufferAttribute(h, 4));
	const uniforms = { temps: U.temps, nuit: U.nuit, ici: { value: new THREE.Vector3() }, ecran: { value: 1 }, couleur: { value: new THREE.Vector3(...couleur) } };
	const o = new THREE.Points(g, new THREE.ShaderMaterial({ uniforms, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, vertexShader: "attribute vec4 hasard; uniform vec3 ici; uniform float temps, ecran; varying float v; void main(){ vec3 b=vec3(70.,12.,70.); vec3 p=hasard.xyz*b+vec3(sin(temps*.4+hasard.w*30.),sin(temps*.7+hasard.w*20.)*.5,cos(temps*.5+hasard.w*25.))*4.; vec3 r=mod(p-ici,b)-b*.5; r.y+=5.; vec4 m=viewMatrix*vec4(r+ici,1.); gl_Position=projectionMatrix*m; v=max(0.,sin(temps*(1.+hasard.w)+hasard.x*40.))*smoothstep(35.,22.,length(r.xz)); gl_PointSize=ecran*110./max(2.,-m.z); }", fragmentShader: "precision highp float; uniform vec3 couleur; varying float v; void main(){ float a=v*smoothstep(1.,0.,length(gl_PointCoord*2.-1.)); gl_FragColor=vec4(couleur*a,a); }" }));
	o.frustumCulled = false; o.renderOrder = 6; o.visible = false; scene.add(o); o.ici = uniforms.ici.value; o.ecran = uniforms.ecran;
	return o;
}

// Objets simples de la partie : bûche, coffre, canne, pioche, flotteur… `eclat` : ils brillent d'eux-mêmes.
export const simple = (U, couleur, eclat = 0) => matiere(U, "varying vec3 vp, vn; void main(){ vec4 p=modelMatrix*vec4(position,1.); vp=p.xyz; vn=mat3(modelMatrix)*normal; gl_Position=projectionMatrix*viewMatrix*p; }", `uniform vec3 teinteObjet; uniform float eclat; varying vec3 vp, vn;
	void main(){ vec3 n=normalize(vn), v=normalize(cameraPosition-vp); vec3 a=pow(teinteObjet,vec3(2.2)); float o=portee(vp+n*.15); vec3 c=a*(teinteSoleil()*force*max(dot(n,S),0.)*2.2*o+amb*(.7+.3*n.y)*mix(1.,.35,nuit)+veilleuse(vp,n)); c=mix(c,a*(1.6+1.4*pow(1.-max(dot(n,v),0.),2.)),eclat); gl_FragColor=vec4(finir(voiler(c,vp)),1.); }`, { uniforms: { teinteObjet: { value: new THREE.Vector3(...couleur.map((v) => v / 255)) }, eclat: { value: eclat } } });

// Colonne de lumière au-dessus de l'endroit où aller.
export function colonne(scene, U) {
	const g = new THREE.CylinderGeometry(1.6, 1.6, 260, 12, 1, true); g.translate(0, 130, 0);
	const u = { temps: U.temps, force: { value: 0 } };
	const o = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: u, transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, vertexShader: "varying vec2 q; void main(){ q=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }", fragmentShader: "precision highp float; uniform float temps, force; varying vec2 q; void main(){ float a=force*pow(1.-q.y,1.6)*(.75+.25*sin(q.y*40.-temps*3.)); gl_FragColor=vec4(vec3(1.,.55,.32)*a,a); }" }));
	o.renderOrder = 6; o.visible = false; scene.add(o); o.force = u.force;
	return o;
}

// Flamme tournée vers l'œil.
export function flamme(scene, U, taille) {
	const g = new THREE.PlaneGeometry(1, 1); g.translate(0, 0.5, 0);
	const o = new THREE.Mesh(g, new THREE.ShaderMaterial({ uniforms: { temps: U.temps, grain: U.grain, taille: { value: taille } }, transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, vertexShader: "uniform float taille; varying vec2 q; void main(){ q=uv; vec4 m=modelMatrix*vec4(0.,0.,0.,1.); vec3 d=vec3(viewMatrix[0][0],viewMatrix[1][0],viewMatrix[2][0]); d.y=0.; m.xyz+=normalize(d)*position.x*taille*.8+vec3(0.,position.y*taille,0.); gl_Position=projectionMatrix*viewMatrix*m; }", fragmentShader: "precision highp float; uniform sampler2D grain; uniform float temps; varying vec2 q; void main(){ float b=texture2D(grain,vec2(q.x*.5,q.y*.35-temps*.55)).r-.5+(texture2D(grain,vec2(q.x*.9+.3,q.y*.6-temps*.9)).a-.5)*.6; float x=abs(q.x-.5+b*.22*q.y)*2., f=(1.-smoothstep(.0,.85*(1.-q.y)*smoothstep(-.12,.16,q.y)+.02,x))*(1.-q.y*.6); if(f<.01) discard; vec3 c=mix(vec3(1.,.22,.03),vec3(1.,.78,.3),f*f); gl_FragColor=vec4(c*f*1.3,f); }" }));
	o.frustumCulled = false; o.renderOrder = 6; scene.add(o); o.taille = o.material.uniforms.taille;
	return o;
}
export { borne };
