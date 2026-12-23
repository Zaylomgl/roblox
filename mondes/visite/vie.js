// Fait vivre habitants et animaux : ils marchent, saluent, broutent, s'arrêtent discuter.
// Mêmes règles que le jeu (Betes.client.luau et Faune.client.luau), en plus court.
import * as THREE from "three";
import { pose } from "./gestes.js";
import * as M from "./rendu.js";

const PI2 = Math.PI * 2, borne = (v, a, b) => Math.max(a, Math.min(b, v)), alea = (a, b) => a + Math.random() * (b - a);
const HABITES = new Set(["village", "hameau", "bourg", "port", "ville", "station", "plage"]);
const RAPIDE = { quadrupede: 5, dino: 5, lapin: 6, oiseau: 3, humain: 4.6 };
const NOMS = { hibou: "Hibou", dragonnet: "Dragonnet", chat: "Chat", lapin: "Lapin", loup: "Loup", renard: "Renard", cheval: "Cheval", bete: "La Bête", monstre: "Monstre marin", apprenti: "Apprenti", voleur: "Voleur", marchand: "Marchand" };
const rot = new THREE.Matrix4(), t1 = new THREE.Matrix4(), t2 = new THREE.Matrix4(), v3 = new THREE.Vector3(), euler = new THREE.Euler();

class Etre {
	constructor(monde, s, e, ecart, haut) {
		const S = monde.E.sortes[s];
		Object.assign(this, { S, e, haut, ecart, g: {}, t: Math.random() * 60, pas: Math.random() * 6, allure: 0, regard: 0, calme: 0, repos: 0, salue: 0, cap: Math.random() * PI2, place: new THREE.Matrix4(), avant: new THREE.Vector3() });
		const plan = S.plan;
		this.foulee = Math.max(0.2, (plan.g === "dino" ? 5.6 * (plan.k ?? 1) : plan.jambes ? plan.jambes * (plan.k ?? 1) : typeof plan.haut === "number" ? plan.haut : 2.3) * (plan.enfant ? 0.7 : 1) * e);
		this.os = S.os.map(() => new THREE.Matrix4());
		this.rang = new Map(S.os.map((o, k) => [o.nom, k]));
		this.groupe = new THREE.Group();
		for (const m of monde.peaux[s]) {
			const mat = M.peau(monde.U, { os: S.os.length, verre: m.verre, ech: m.e, opaque: m.opaque });
			mat.uniforms.os.value = this.os; mat.uniforms.place.value = this.place;
			const o = new THREE.Mesh(m.g, mat); o.frustumCulled = false; if (m.verre) o.renderOrder = 5;
			this.groupe.add(o);
		}
		this.rond = new THREE.Mesh(monde.disque, monde.matRond); this.rond.renderOrder = 1;
		this.rond.scale.setScalar(Math.max(0.8, S.rayon * e * (plan.g === "humain" ? 0.32 : 0.42)));
		this.groupe.add(this.rond);
		monde.scene.add(this.groupe);
	}
	poser(x, y, z) { this.x = x; this.y = y; this.z = z; }
	// Place le corps : pieds en (x, y, z), tourné vers `cap` (0 = vers -z).
	situer() {
		this.place.makeRotationY(this.cap).setPosition(this.x, this.y + this.haut, this.z).multiply(this.ecart);
		this.rond.position.set(this.x, this.y + 0.12, this.z);
	}
	// En selle, ou les bras occupés : ce que les gestes ordinaires ne savent pas faire.
	attitude(nom) {
		if (this.assis === "selle" || this.assis === "dos") { const c = nom.endsWith("G") ? -1 : 1, rond = this.assis === "dos"; if (nom.startsWith("jamb")) return rond ? [1.6, 0, 0.75 * c, 0] : [0.79, 0, 0.96 * c, 0]; if (nom.startsWith("moll")) return rond ? [-0.5, 0, -0.1 * c, 0] : [-1.03, 0, -0.42 * c, 0]; if (nom.startsWith("bras") && !this.tenir) return [0.62, 0, -0.12 * c, 0]; if (nom.startsWith("avan") && !this.tenir) return [0.7, 0, 0, 0]; }
		else if (this.assis) { if (nom.startsWith("jamb")) return [1.35, 0, nom.endsWith("G") ? -0.25 : 0.25, 0]; if (nom.startsWith("moll")) return [-1.2, 0, 0, 0]; if (nom.startsWith("bras") && !this.tenir) return [0.75, 0, 0, 0]; }
		if (this.tenir) { const x = this.tenir[nom.endsWith("D") ? 0 : 1]; if (x != null && nom.startsWith("bras")) return [x, 0, 0, 0]; if (x != null && nom.startsWith("avan")) return [0.25, 0, 0, 0]; }
	}
	detruire() { this.groupe.traverse((o) => { if (o.material && o !== this.rond) o.material.dispose(); }); }
	animer(dt, oeil, parle) {
		const { S, g } = this, plan = S.plan;
		const avance = this.fixe ? 0 : Math.min(20, Math.hypot(this.x - this.avant.x, this.z - this.avant.z));
		this.avant.set(this.x, this.y, this.z);
		this.t += dt; this.pas += avance / (this.foulee * (0.25 + 0.45 * this.allure));
		const vite = borne(avance / Math.max(dt, 1 / 240) / (this.foulee * 7.7), 0, 1);
		this.allure += (vite - this.allure) * Math.min(1, dt * 7);
		v3.copy(oeil).applyMatrix4(rot.copy(this.place).invert());
		const loin = v3.length() * 1, devant = loin < 34 && v3.z < -Math.abs(v3.x) * 0.35;
		const voulu = devant ? borne(Math.atan2(-v3.x, -v3.z), -0.75, 0.75) : 0;
		this.regard += (voulu - this.regard) * Math.min(1, dt * 3);
		this.calme = vite > 0.03 ? 0 : this.calme + dt;
		const but = { leve: devant ? borne((v3.y - 2) / Math.max(6, loin), -0.5, 0.5) : 0 };
		if (plan.g === "humain") {
			this.repos = Math.max(0, this.repos - dt);
			if (devant && loin < 24 && !this.repos && this.calme > 0.3) { this.repos = 45; this.salue = 2.2; }
			this.salue = Math.max(0, this.salue - dt);
			but.salut = this.salue > 0 && plan.poseBras === undefined ? 1 : 0;
			but.parle = !this.salue && ((devant && loin < 16) || parle) && this.t % 6 < 3.4 ? 1 : 0;
		} else if (plan.g === "dino" || (plan.g === "quadrupede" && plan.griffes) || plan.jambes) but.cri = this.t % 17 < 1.3 ? 1 : 0;
		if (plan.g === "quadrupede" && !plan.yeux) {
			if (plan.sabots) but.broute = !this.monte && this.calme > 1.5 && loin > 9 && this.t % 19 < 13 ? 1 : 0;
			else if (!plan.grosses) but.assis = !this.monte && this.calme > 4 ? 1 : 0;
		} else if (plan.g === "lapin") but.assis = this.calme > 3 && this.t % 11 < 5 ? 1 : 0;
		else if (plan.g === "oiseau" && !plan.ouvertes) but.picore = this.calme > 1 && loin > 9 && this.t % 9 < 2.6 ? 1 : 0;
		for (const k in but) { const a = (g[k] ?? 0) + (but[k] - (g[k] ?? 0)) * Math.min(1, dt * (k === "salut" ? 7 : 3.2)); g[k] = Math.abs(a) < 0.002 ? 0 : a; }
		S.os.forEach((o, k) => {
			const [x, y, z, h] = this.attitude(o.nom) ?? pose(o.nom, o.phase, this.t, this.pas, this.allure, this.regard, plan, g), [a, b, c] = o.pivot, m = this.os[k];
			m.makeRotationFromEuler(euler.set(x, y, z)).setPosition(a, b + h, c).multiply(t1.makeTranslation(-a, -b, -c));
			const p = o.parent && this.rang.get(o.parent);
			if (p !== undefined && p !== "" && p < k) m.premultiply(this.os[p]);
		});
		if (this.e !== 1) for (const m of this.os) m.premultiply(t2.makeScale(this.e, this.e, this.e));
	}
}

// Objet sans vie que la partie déplace : œuf, voiture, aile, torche.
class Objet {
	constructor(monde, r) {
		Object.assign(this, { S: monde.E.sortes[r.s - 1], r, haut: r.haut, cap: 0, x: 0, y: 0, z: 0, place: new THREE.Matrix4(), ecart: matrice(r.ecart).scale(v3.setScalar(r.e)), groupe: new THREE.Group(), avant: new THREE.Vector3() });
		for (const m of monde.peaux[r.s - 1]) {
			let n = 0; const d = m.g.attributes.divers.array; for (let k = 0; k < d.length; k += 4) n = Math.max(n, d[k]);
			const mat = M.peau(monde.U, { os: n + 1, verre: m.verre, ech: m.e, opaque: m.opaque }); mat.uniforms.place.value = this.place;
			const o = new THREE.Mesh(m.g, mat); o.frustumCulled = false; if (m.verre) o.renderOrder = 5; this.groupe.add(o);
		}
		monde.scene.add(this.groupe);
	}
	poser(x, y, z) { this.x = x; this.y = y; this.z = z; }
	situer() { this.place.makeRotationY(this.cap).setPosition(this.x, this.y + this.haut, this.z).multiply(this.ecart); }
	animer() {}
	detruire() { this.groupe.traverse((o) => o.material?.dispose()); }
}

const matrice = (c) => new THREE.Matrix4().set(c[3], c[4], c[5], c[0], c[6], c[7], c[8], c[1], c[9], c[10], c[11], c[2], 0, 0, 0, 1);

export class Vie {
	constructor(monde) {
		this.monde = monde;
		monde.disque = new THREE.CircleGeometry(1, 20); monde.disque.rotateX(-Math.PI / 2); monde.matRond = M.rond({});
		const { E } = monde;
		this.fixes = monde.vivants.map((p) => { // habitants à leur poste
			const e = new Etre(monde, p.s - 1, p.e, new THREE.Matrix4(), 0);
			p.vif = e; e.fixe = true; e.place.copy(matrice(p.c)); e.x = p.c[0]; e.z = p.c[2];
			e.y = monde.terrain.appui(p.c[0], p.c[2], p.c[1]).y; e.rond.position.set(e.x, e.y + 0.12, e.z);
			e.genre = E.sortes[p.s - 1].plan.g === "dino" ? "Dinosaure de l'enclos" : E.sortes[p.s - 1].plan.g === "humain" ? "Habitant" : "Animal";
			return e;
		});
		this.lieux = E.lieux.filter((l) => HABITES.has(l.genre));
		const cles = (g) => E.reserve.filter((r) => r.groupe === g);
		this.passants = cles("Passants").map((r) => this.creer(r));
		this.betes = [];
		const sauvages = cles("Animaux");
		for (const r of sauvages) for (let k = 0; k < [5, 3, 1][r.rare ?? 0]; k++) this.betes.push(this.creer(r));
		if (!sauvages.length) for (const r of cles("Compagnons").filter((c) => c.cle !== "dragonnet")) this.betes.push(this.creer(r));
		for (const r of cles("Montures")) if (/^selle/.test(r.cle)) this.betes.push(this.creer(r));
		this.r = {};
	}
	// Un habitant posé d'avance devient libre de marcher (gardienne de nid).
	liberer(e) {
		const m = e.place.elements; e.cap = Math.atan2(m[8], m[10]); e.haut = m[13] - e.y;
		e.ecart = new THREE.Matrix4().makeRotationY(-e.cap).multiply(new THREE.Matrix4().extractRotation(e.place)); e.fixe = false; e.libre = true; e.avant.set(e.x, e.y, e.z);
	}
	creer(r) { if (this.monde.E.sortes[r.s - 1].plan.chose) return new Objet(this.monde, r); const e = new Etre(this.monde, r.s - 1, r.e, matrice(r.ecart), r.haut); e.r = r; e.nom = r.nom ?? NOMS[r.cle] ?? NOMS[r.groupe]; e.groupe.visible = false; return e; }
	// Une créature de chaque sorte, pour la liste « Qui est là ? »
	catalogue() {
		const vus = new Set(), l = [];
		const seconds = { selle: "Dinosaure n° ", petit: "Bébé dinosaure n° ", oeuf: "Œuf n° ", passant: "Habitant n° ", campeur: "Campeur n° " };
		for (const r of this.monde.E.reserve) {
			if (vus.has(r.s) || /^poisson/.test(r.cle) || this.monde.E.sortes[r.s - 1].plan.chose) continue;
			vus.add(r.s);
			const m = /^([a-z]+)(\d+)$/.exec(r.cle);
			const nom = r.nom ?? (m && seconds[m[1]] ? seconds[m[1]] + m[2] : NOMS[r.cle] ?? NOMS[r.groupe] ?? r.cle);
			l.push({ r, nom: nom[0].toLocaleUpperCase("fr") + nom.slice(1) });
		}
		return l.sort((a, b) => a.nom.localeCompare(b.nom, "fr", { numeric: true })); // les habitants numérotés à la suite
	}
	// Fait venir une créature devant le visiteur, tournée vers lui.
	inviter(r, x, z, y, cap) {
		if (this.invite) { this.monde.scene.remove(this.invite.groupe); }
		const e = this.invite = this.creer(r), s = this.monde.terrain.appui(x, z, y + 3, {});
		e.poser(x, s.y === -Infinity ? y : s.y, z); e.cap = cap; e.avant.set(e.x, e.y, e.z); e.situer(); e.groupe.visible = true;
		return e;
	}
	sol(x, z, y, dehors) {
		const r = this.monde.terrain.appui(x, z, y, this.r);
		if (r.y === -Infinity || r.ny < 0.75 || r.y < this.monde.niveauEau(x, z) + 0.2 || (dehors && r.piece)) return null;
		return r.y;
	}
	apparaitre(e, x, z, dMin, dMax, y, dehors) {
		const a = Math.random() * PI2, d = alea(dMin, dMax), X = x + Math.cos(a) * d, Z = z + Math.sin(a) * d, h = this.sol(X, Z, y + (dehors ? 60 : 6), dehors);
		if (h === null) return false;
		e.poser(X, h, Z); e.avant.set(X, h, Z); e.marche = 0; e.groupe.visible = true;
		return true;
	}
	avancer(e, dt, vitesse) {
		const x = e.x - Math.sin(e.cap) * vitesse * dt, z = e.z - Math.cos(e.cap) * vitesse * dt, h = this.sol(x, z, e.y, !e.r?.groupe?.startsWith("Pass"));
		if (h === null || Math.abs(h - e.y) > 2) { e.cap += 2; return; }
		const o = { x, z }; this.monde.terrain.ecarter(o, h, 1);
		if (Math.hypot(o.x - x, o.z - z) > 0.05) e.cap += (Math.random() < 0.5 ? 1.3 : -1.3) * dt * 6;
		e.poser(o.x, h, o.z);
	}
	vivre(dt, p, oeil, portee) {
		let anime = 0;
		const montrer = (e, parle) => {
			const d = Math.hypot(e.x - oeil.x, e.y - oeil.y, e.z - oeil.z);
			e.groupe.visible = d < portee;
			if (d < portee) { e.reste = (e.reste ?? 0) + dt; if (d < 70 || (this.tour + anime) % 3 === 0) { e.animer(e.reste, oeil, parle); e.reste = 0; } anime++; }
		};
		this.tour = (this.tour ?? 0) + 1;
		for (const e of this.fixes) { if (e.pris) { e.groupe.visible = false; continue; } if (e.libre) e.situer(); montrer(e); }
		if (this.invite) montrer(this.invite);
		// passants du lieu habité le plus proche
		const lieu = this.lieux.map((l) => [Math.hypot(l.x - p.x, l.z - p.z) - l.r, l]).sort((a, b) => a[0] - b[0])[0];
		const ou = lieu && lieu[0] < 160 ? lieu[1] : null;
		for (const e of this.passants) {
			if (!ou) { e.groupe.visible = false; e.x = undefined; continue; }
			const [cx, cz, r] = ou.genre === "ville" ? [p.x, p.z, 80] : [ou.x, ou.z, ou.r * 0.8];
			if (e.x === undefined || Math.hypot(e.x - p.x, e.z - p.z) > 280) { e.groupe.visible = false; e.x = undefined; this.apparaitre(e, cx, cz, r * 0.3, r, ou.genre === "ville" ? p.y : ou.y); continue; }
			if (e.causerie > 0) { e.causerie -= dt; if (e.causerie <= 0) { e.cap += 2; e.coi = 20; } e.situer(); montrer(e, true); continue; }
			e.coi = Math.max(0, (e.coi ?? 4) - dt);
			if (!e.coi && !e.pause) for (const b of this.passants) {
				if (b === e || b.x === undefined || b.causerie > 0 || b.coi) continue;
				const d = Math.hypot(b.x - e.x, b.z - e.z);
				if (d > 2 && d < 8) { e.causerie = b.causerie = alea(5, 10); e.cap = Math.atan2(e.x - b.x, e.z - b.z); b.cap = e.cap + Math.PI; break; }
			}
			e.marche = (e.marche ?? 0) - dt;
			if (e.marche <= 0) { e.marche = alea(3, 8); e.pause = Math.random() < 0.3; if (Math.hypot(e.x - cx, e.z - cz) > r) e.cap = Math.atan2(e.x - cx, e.z - cz); else e.cap += alea(-1.2, 1.2); }
			if (!e.pause && !(e.causerie > 0)) this.avancer(e, dt, RAPIDE.humain);
			e.situer(); montrer(e);
		}
		for (const e of this.betes) {
			const d = e.x === undefined ? Infinity : Math.hypot(e.x - p.x, e.z - p.z);
			if (d > 260) { e.groupe.visible = false; e.x = undefined; e.attente = (e.attente ?? 0) - dt; if (e.attente <= 0) { e.attente = 0.5; this.apparaitre(e, p.x, p.z, 35, 170, p.y, true); } continue; }
			e.marche = (e.marche ?? 0) - dt;
			const peur = d < 9 && e.S.plan.g !== "dino";
			if (peur) { e.cap = Math.atan2(p.x - e.x, p.z - e.z); e.marche = 1; e.pause = false; }
			else if (e.marche <= 0) { e.pause = !e.pause; e.marche = e.pause ? alea(5, 14) : alea(2, 6); e.cap += alea(-1.5, 1.5); }
			if (!e.pause) this.avancer(e, dt, (RAPIDE[e.S.plan.g] ?? 4) * (peur ? 3.4 : 1));
			e.situer(); montrer(e);
		}
		return anime;
	}
}
export { Etre, matrice };
