// La visite : choisir un monde, s'y promener, rencontrer ses habitants, noter son avis.
import * as THREE from "three";
import { lireMonde } from "./donnees.js";
import { chargerMatieres } from "./matieres.js";
import { construire } from "./scene.js";
import { Vie } from "./vie.js";
import { Partie, TEMPS, nombre } from "./jouer.js";
import { Sons } from "./sons.js";

const $ = (i) => document.getElementById(i), borne = (v, a, b) => Math.max(a, Math.min(b, v));
const garder = (cle, v) => { try { if (v === undefined) return JSON.parse(localStorage.getItem(cle)); localStorage.setItem(cle, JSON.stringify(v)); } catch { /* mémoire du navigateur refusée : la visite marche sans */ } return null; };

// Ce que l'appareil dessine, du plus léger au plus beau (distances en studs)
const FINESSES = [
	{ nom: "Légère", points: 1, ombre: 0, rayon: 0, arbres: 380, moyen: 80, fin: 0, petits: 70, herbe: 0, objets: 170, vie: 100 },
	{ nom: "Moyenne", points: 1.5, ombre: 1024, rayon: 70, arbres: 750, moyen: 130, fin: 0, petits: 115, herbe: 40, objets: 260, vie: 160 },
	{ nom: "Belle", points: 2, ombre: 2048, rayon: 95, arbres: 1500, moyen: 200, fin: 45, petits: 170, herbe: 64, objets: 420, vie: 240 },
];
const HUMEURS = ["J'adore", "C'est bien", "C'est amusant", "C'est trop dur", "Je ne sais pas quoi faire", "C'est moche", "C'est vide", "C'est bizarre", "Ça rame"];
const SAUT = 50, POIDS = 150; // vitesses de Roblox, en studs par seconde
const sons = new Sons(garder("visite-sons") ?? true); sons.sansAir = garder("visite-air") === false;

const mondes = await (await fetch("mondes.json")).json();
let rendu, jeu = null, demande = 0;

// ---------------------------------------------------------------- accueil
$("mondes").append(...mondes.map((m) => {
	const a = document.createElement("a"), d = document.createElement("div"), h = document.createElement("h2"), p = document.createElement("p");
	a.href = `#${m.nom}`; a.style.backgroundImage = `url("${m.affiche}")`;
	h.textContent = m.nomFr; p.textContent = m.phrase; d.append(h, p); a.append(d);
	return a;
}));
function montrer(quoi) { for (const i of ["accueil", "attente", "jeu"]) $(i).hidden = i !== quoi; }
function suivre() {
	const nom = location.hash.slice(1), m = mondes.find((x) => x.nom === nom);
	if (m) ouvrir(m); else { quitter(); montrer("accueil"); avisAccueil(); }
}
function quitter() {
	demande++;
	if (!jeu) return;
	jeu.fini = true; jeu.partie.sauver(); sons.dormir(); $("voile").classList.remove("noir"); for (const i of ["barre", "jauge", "agir", "parole"]) $(i).hidden = true; $("notes").replaceChildren();
	for (const s of [jeu.monde.scene, jeu.monde.ombres]) s.traverse((o) => { o.geometry?.dispose(); o.material?.dispose?.(); });
	for (const u of Object.values(jeu.monde.U)) u.value?.dispose?.();
	jeu = null; rendu.renderLists.dispose();
}

async function ouvrir(m) {
	quitter();
	const moi = demande;
	montrer("attente");
	$("attente").style.backgroundImage = `url("${m.affiche}")`;
	$("attente-titre").textContent = m.nomFr; $("attente-phrase").textContent = m.phrase;
	const etat = (t, v) => { $("attente-etat").textContent = t; $("attente-barre").value = v; };
	etat("Téléchargement…", 0);
	try {
		if (!rendu) {
			rendu = new THREE.WebGLRenderer({ canvas: $("vue"), antialias: true, powerPreference: "high-performance" });
			rendu.outputColorSpace = THREE.LinearSRGBColorSpace; rendu.info.autoReset = false;
			$("vue").addEventListener("webglcontextlost", (e) => { e.preventDefault(); if (jeu) { jeu.fini = true; montrer("attente"); etat("Votre appareil manque de mémoire. Fermez d'autres pages, puis rouvrez celle-ci.", 0); } });
		}
		const paquet = await lireMonde(`${m.nom}.bin`, m.octets, (v) => moi === demande && etat(`Téléchargement : ${Math.round((v * m.octets) / 1e5) / 10} Mo sur ${Math.round(m.octets / 1e5) / 10}`, v * 0.6));
		await chargerMatieres("matieres.webp");
		if (moi !== demande) return;
		const monde = await construire(paquet, (v) => moi === demande && etat("Création du monde…", 0.6 + v * 0.4));
		if (moi !== demande) return;
		montrer("jeu");
		jeu = new Jeu(m, monde);
		globalThis.visite = jeu;
	} catch (e) {
		if (moi !== demande) return;
		console.error(e);
		etat(`Ce monde n'a pas pu s'ouvrir : ${e.message}. Touchez « Retour », puis réessayez.`, 0);
	}
}
$("attente-retour").onclick = $("sortir").onclick = () => { location.hash = ""; };

// ---------------------------------------------------------------- promenade
const touches = new Set(), manche = { x: 0, y: 0, id: null }, regards = new Map();
class Jeu {
	constructor(fiche, monde) {
		Object.assign(this, { fiche, monde, E: monde.E, vue: new THREE.PerspectiveCamera(65, 1, 0.4, 9000), vy: 0, vol: false, guide: null, nuit: monde.E.nuit, temps: 0, lacet: 0, tangage: 0.16, distance: 15, vus: new Set(garder(`visite-lieux-${fiche.nom}`) ?? []), images: [], s: {} });
		this.vie = new Vie(monde);
		const gens = this.E.reserve.filter((r) => this.E.sortes[r.s - 1].plan.g === "humain" && !this.E.sortes[r.s - 1].plan.enfant);
		this.moi = this.vie.creer(gens.find((r) => r.groupe === "Passants") ?? gens[0]);
		this.auto = garder("visite-finesse") ?? "auto";
		this.finesse = this.auto === "auto" ? 1 : this.auto;
		monde.U.leger.value = this.finesse ? 0 : 1;
		this.rendu = rendu; monde.lumiere(rendu, this.nuit);
		this.partie = new Partie(this, { garder, sons, annoncer }); this.partie.meteo.retenir();
		this.depart();
		this.taille();
		for (const b of ["guide", "voler"]) $(b).setAttribute("aria-pressed", "false");
		$("monter").hidden = $("descendre").hidden = true; $("sauter").hidden = false;
		$("aide").hidden = !!garder("visite-aide"); fermer();
		this.dernier = performance.now();
		const boucle = (t) => { if (this.fini) return; requestAnimationFrame(boucle); this.image(t); };
		requestAnimationFrame(boucle);
	}
	get q() { return FINESSES[this.finesse]; }
	depart() {
		const [x, y, z] = this.E.depart, l = this.E.lieux[0];
		this.aller(x, z, y + 6, Math.atan2(x - l.x, z - l.z));
	}
	// Pose le visiteur au sol en (x, z), regard vers `cap`.
	aller(x, z, y, cap) {
		const T = this.monde.terrain, o = { x, z };
		for (let k = 0; k < 40; k++) { // place libre la plus proche
			const a = k * 2.4, d = k ? 2 + k * 0.8 : 0; o.x = x + Math.cos(a) * d; o.z = z + Math.sin(a) * d;
			const s = T.appui(o.x, o.z, y, this.s), eau = this.monde.niveauEau(o.x, o.z);
			if (s.y === -Infinity || s.ny < 0.6 || s.y < eau) continue;
			const e = { ...o }; T.ecarter(e, s.y, 1.1);
			if (Math.hypot(e.x - o.x, e.z - o.z) < 0.05) break;
		}
		const s = T.appui(o.x, o.z, y, this.s);
		Object.assign(this, { x: o.x, y: s.y === -Infinity ? y : s.y, z: o.z, vy: 0, lacet: cap, tangage: 0.14 });
		this.moi.cap = cap; this.moi.poser(this.x, this.y, this.z); this.moi.avant.set(this.x, this.y, this.z);
		this.sale = true;
	}
	visiter(l) { // à l'entrée d'un lieu, tourné vers lui
		const cap = Math.atan2(this.x - l.x, this.z - l.z) || 0, r = Math.min(l.r * 0.75, 60);
		let mieux = null;
		for (let k = 0; k < 16; k++) {
			const a = cap + (k % 2 ? 1 : -1) * Math.ceil(k / 2) * 0.39, x = l.x + Math.sin(a) * r, z = l.z + Math.cos(a) * r, s = this.monde.terrain.appui(x, z, l.y + 14, this.s);
			if (s.y === -Infinity || s.ny < 0.8 || (s.piece && Math.abs(s.y - l.y) > 2) || s.y < this.monde.niveauEau(x, z)) continue;
			const e = Math.abs(s.y - l.y) + k * 0.3; if (!mieux || e < mieux.e) mieux = { e, x, z, y: s.y, a };
		}
		arreterGuide(); if (this.vol) voler(false); this.partie.rompre();
		if (mieux) this.aller(mieux.x, mieux.z, mieux.y + 1, mieux.a); else this.aller(l.x, l.z, l.y + 14, cap);
	}
	taille() {
		const l = innerWidth, h = innerHeight, p = Math.min(devicePixelRatio || 1, this.q.points);
		rendu.setPixelRatio(p); rendu.setSize(l, h, false);
		this.vue.aspect = l / h; this.vue.fov = l < h ? 74 : 62; this.vue.updateProjectionMatrix(); this.sale = true;
	}
	changerNuit(v) { this.nuit = v; this.monde.lumiere(rendu, v); this.partie.meteo.retenir(); this.ombreVue = null; }
	regler(k) { this.finesse = k; this.monde.U.leger.value = k ? 0 : 1; this.taille(); this.ombreVue = null; }

	image(t) {
		const reel = (t - this.dernier) / 1000, dt = borne(reel, 0.001, 0.05);
		this.dernier = t; this.temps += dt;
		if (reel < 1) this.mesurer(reel);
		const U = this.monde.U, V = this.vue;
		if (this.guide) this.guider(dt); else if (this.vol) this.planer(dt); else this.marcher(dt);
		if (this.partie.monture) this.moi.y += this.partie.monture.haut;
		V.updateMatrixWorld(); V.matrixWorldInverse.copy(V.matrixWorld).invert();
		U.temps.value = this.temps; U.loinArbres.value = this.q.arbres; U.pres.value = this.guide || this.vol ? 4 : this.recule + 2; // le feuillage s'efface devant le visiteur
		const ici = this.guide || this.vol ? V.position : { x: this.x, y: this.y, z: this.z };
		U.lampe.value.set(ici.x, ici.y + 4, ici.z);
		this.vie.vivre(dt, ici, V.position, this.q.vie);
		const moi = !this.vol && !this.guide && this.recule > 2.5;
		this.moi.groupe.visible = moi; this.partie.avancer(dt);
		if (moi) { this.moi.situer(); this.moi.animer(dt, V.position); }
		// on ne refait la liste des arbres que si l'œil a bougé
		const v = V.getWorldDirection(this.dir ??= new THREE.Vector3()), a = this.garni;
		if (this.sale || !a || t - a.t > 160 && (V.position.distanceTo(a.p) > 5 || v.dot(a.v) < 0.985)) { this.monde.garnir(V, this.q); this.garni = { t, p: V.position.clone(), v: v.clone() }; this.sale = false; }
		const o = this.ombreVue, centre = (this.centre ??= new THREE.Vector3()).set(ici.x, ici.y, ici.z).addScaledVector(v, this.q.rayon * 0.45);
		if (!o || o.distanceTo(centre) > this.q.rayon * 0.12) { this.monde.ombrer(rendu, centre, this.q.ombre, this.q.rayon); this.ombreVue = centre.clone(); }
		rendu.info.reset();
		rendu.render(this.monde.scene, V);
		this.reperer(ici);
	}
	mesurer(d) {
		this.images.push(d);
		if (this.images.length < 45) return;
		const ips = this.images.length / this.images.reduce((a, b) => a + b, 0); this.images = [];
		this.ips = Math.round(ips);
		if (!$("mesure").hidden) $("mesure").textContent = `${this.ips} images par seconde · ${this.q.nom.toLowerCase()} · ${Math.round(rendu.info.render.triangles / 1000)} 000 facettes`;
		if (this.auto !== "auto") return;
		if (ips < 26) { this.bien = 0; if (this.finesse > 0) { this.regler(this.finesse - 1); this.plafond = this.finesse; } }
		else if (ips > 52) { this.bien = (this.bien ?? 0) + 1; if (this.bien > 5 && this.finesse < (this.plafond ?? 2)) { this.bien = 0; this.regler(this.finesse + 1); } }
	}
	commande() { // direction voulue : x à droite, y en avant
		let x = manche.x, y = manche.y;
		if (touches.has("ArrowRight") || touches.has("KeyD")) x++; if (touches.has("ArrowLeft") || touches.has("KeyA")) x--;
		if (touches.has("ArrowUp") || touches.has("KeyW")) y++; if (touches.has("ArrowDown") || touches.has("KeyS")) y--;
		const n = Math.hypot(x, y); return n > 1 ? [x / n, y / n, 1] : [x, y, n];
	}
	marcher(dt) {
		const T = this.monde.terrain, [cx, cy, n] = this.commande(), s = Math.sin(this.lacet), c = Math.cos(this.lacet);
		const eau = this.monde.niveauEau(this.x, this.z), nage = this.y < eau - 2.6;
		const P = this.partie; if (nage && P.monture) P.descendre();
		if (P.aile) { // l'aile avance toute seule vers où l'on regarde
			const k = Math.min(1, dt * 2.4); P.vx += (-s * 52 - P.vx) * k; P.vz += (-c * 52 - P.vz) * k; this.moi.cap += Math.atan2(Math.sin(this.lacet - this.moi.cap), Math.cos(this.lacet - this.moi.cap)) * Math.min(1, dt * 4);
			const o = { x: this.x + P.vx * dt, z: this.z + P.vz * dt }, bord = T.taille / 2 - 6, r = T.appui(o.x, o.z, this.y, this.s); T.ecarter(o, this.y, 1.1);
			if (Math.abs(o.x) < bord && Math.abs(o.z) < bord && !(r.y === -Infinity && r.dessus !== Infinity)) { this.x = o.x; this.z = o.z; } else P.vx = P.vz = 0;
		} else if (n > 0.08 && !P.fige) {
			const vite = P.vitesse(n) * (nage ? 0.6 : 1), dx = (cx * c - cy * s) / n, dz = (-cx * s - cy * c) / n;
			const but = Math.atan2(-dx, -dz), tour = Math.atan2(Math.sin(but - this.moi.cap), Math.cos(but - this.moi.cap));
			this.moi.cap += tour * Math.min(1, dt * 11);
			for (const [a, b] of [[dx, dz], [dx, 0], [0, dz]]) { // tout droit, sinon en longeant l'obstacle
				const o = { x: this.x + a * vite * dt, z: this.z + b * vite * dt };
				T.ecarter(o, this.y, P.large);
				const r = T.appui(o.x, o.z, this.y, this.s), bord = T.taille / 2 - 6;
				if (Math.abs(o.x) > bord || Math.abs(o.z) > bord) continue;
				if (r.y === -Infinity && r.dessus !== Infinity || (r.dessus < this.y + 60 && !r.piece && r.y < this.y - 1)) continue; // sous la colline
				if (!r.piece && r.ny < 0.42 && r.y > this.y + 0.05) continue; // trop raide
				if (this.auSol) P.pas(vite * dt, r, nage);
				this.x = o.x; this.z = o.z; break;
			}
		}
		const r = T.appui(this.x, this.z, this.y, this.s), sol = Math.max(r.y, eau - 2.8);
		this.vy = P.aile ? Math.max(this.vy - POIDS * dt, -11) : this.vy - POIDS * dt; this.y += this.vy * dt;
		if (this.y <= sol) { this.y = this.y < sol - 0.01 && this.vy <= 0 ? (sol - this.y > 0.6 ? this.y + (sol - this.y) * Math.min(1, dt * 18) : sol) : this.y; if (this.vy < 0) this.vy = 0; this.auSol = true; } else if (this.y - sol < 1.4 && this.auSol && this.vy <= 0) { this.y = sol; this.vy = 0; } else this.auSol = false;
		if (P.aile && (this.auSol || nage)) P.fermerAile();
		if (this.y < this.E.y0) this.depart();
		if (touches.has("Space")) this.sauter();
		this.moi.poser(this.x, this.y, this.z); if (P.aile) this.moi.tenir = [2.7, 2.7]; else if (this.moi.tenir?.[1] === 2.7) this.moi.tenir = null;
		// l'œil suit derrière l'épaule
		const ct = Math.cos(this.tangage), d = [s * ct, Math.sin(this.tangage), c * ct], h = this.y + 5 + (P.monture?.haut ?? 0) * 0.7;
		const libre = this.distance < 1 ? 0.1 : T.recul(this.x, h, this.z, ...d, this.distance);
		this.recule = this.recule === undefined || libre < this.recule ? libre : this.recule + (libre - this.recule) * Math.min(1, dt * 5);
		this.vue.position.set(this.x + d[0] * this.recule, h + d[1] * this.recule, this.z + d[2] * this.recule);
		this.vue.rotation.set(-this.tangage, this.lacet, 0, "YXZ");
	}
	sauter(encore) { if (this.partie.fige) return; if (encore && !this.auSol && !this.vol && this.partie.ouvrirAile()) return; if (this.auSol && !this.vol) { this.vy = SAUT; this.y += 0.05; this.auSol = false; } }
	planer(dt) {
		const [cx, cy, n] = this.commande(), s = Math.sin(this.lacet), c = Math.cos(this.lacet), ct = Math.cos(this.tangage), p = this.vue.position, v = n > 0.92 ? 105 : 50;
		const haut = (this.monte ?? 0) + (touches.has("Space") ? 1 : 0) - (touches.has("ShiftLeft") ? 1 : 0);
		p.x += (cx * c - cy * s * ct) * v * dt; p.z += (-cx * s - cy * c * ct) * v * dt; p.y += (-cy * Math.sin(this.tangage) * v + haut * 45) * dt;
		const bord = this.E.taille * 0.62; p.x = borne(p.x, -bord, bord); p.z = borne(p.z, -bord, bord);
		const r = this.monde.terrain.sol(p.x, p.z, p.y + 0.5, this.s);
		p.y = borne(p.y, Math.max(r.dessus !== Infinity && r.y < p.y - 40 ? r.dessus : r.y, this.monde.niveauEau(p.x, p.z)) + 2.5, 1400);
		this.vue.rotation.set(-this.tangage, this.lacet, 0, "YXZ");
	}
	guider(dt) { // tourne lentement autour de chaque lieu
		const g = this.guide, l = this.E.lieux[g.k], T = this.monde.terrain;
		g.t += dt;
		if (!g.pret) { // l'angle le plus dégagé, soleil de côté
			const R = Math.min(l.r, 90) * 1.05 + 26, h = 15 + Math.min(l.r, 90) * 0.26; let mieux = -Infinity;
			for (let a = 0; a < 6.28; a += 0.26) {
				let note = -Math.abs(Math.sin(a) * this.E.S[0] + Math.cos(a) * this.E.S[2] - 0.25) * 8;
				for (const e of [-0.3, 0, 0.3]) for (const k of [1, 0.75, 0.5]) { const x = l.x + Math.sin(a + e) * R * k, z = l.z + Math.cos(a + e) * R * k; note -= Math.min(30, Math.max(0, T.sol(x, z, 5000, this.s).y + 4 - (l.y + h * k + 4))); }
				for (const k of [1, 0.8, 0.6, 0.4]) note -= 14 * this.monde.feuillage(l.x + Math.sin(a) * R * k, l.y + h * k + 4, l.z + Math.cos(a) * R * k, k > 0.9 ? 22 : 13);
				if (note > mieux) { mieux = note; g.a = a; }
			}
			g.R = R; g.h = h; g.pret = true; annoncer(l.nom, `Lieu ${g.k + 1} sur ${this.E.lieux.length}`);
		}
		const a = g.a + (g.t / 11 - 0.5) * 0.6, x = l.x + Math.sin(a) * g.R, z = l.z + Math.cos(a) * g.R, sol = Math.max(T.sol(x, z, 5000, this.s).y, this.monde.niveauEau(x, z));
		this.vue.position.set(x, Math.max(l.y + g.h, sol + 6), z); this.vue.lookAt(l.x, l.y + 7, l.z);
		this.lacet = a; this.tangage = 0.2;
		if (g.t > 11) { g.k = (g.k + 1) % this.E.lieux.length; g.t = 0; g.pret = false; this.sale = true; this.ombreVue = null; }
	}
	reperer(p) {
		if (this.guide) return;
		const l = this.E.lieux.find((x) => Math.hypot(x.x - p.x, x.z - p.z) < Math.min(x.r, 90) && Math.abs(x.y - p.y) < 70);
		if (l === this.lieu) return;
		this.lieu = l;
		if (!l) return;
		const neuf = !this.vus.has(l.cle); this.vus.add(l.cle); garder(`visite-lieux-${this.fiche.nom}`, [...this.vus]);
		if (neuf) this.partie.decouvrir(l, this.vus.size);
		annoncer(l.nom, neuf ? `${this.vus.size} ${this.vus.size > 1 ? "lieux découverts" : "lieu découvert"} sur ${this.E.lieux.length}` : "");
	}
}
let minuteur;
function annoncer(titre, petit) {
	const p = $("lieu"), s = document.createElement("small"); s.textContent = petit;
	p.textContent = titre; if (petit) p.append(s);
	p.classList.add("vu"); clearTimeout(minuteur); minuteur = setTimeout(() => p.classList.remove("vu"), 3800);
}

// ---------------------------------------------------------------- doigts, souris, clavier
const vue = $("vue");
for (const t of ["pointerup", "keydown", "touchend"]) addEventListener(t, () => jeu && sons.reveiller(), { passive: true }); // le son attend un premier toucher
vue.addEventListener("pointerdown", (e) => {
	if (!jeu) return;
	if (document.body.classList.contains("photo")) { document.body.classList.remove("photo"); return; }
	if (!$("panneau").hidden) { fermer(); return; }
	vue.setPointerCapture?.(e.pointerId);
	if (jeu.guide) arreterGuide();
	if (e.pointerType !== "mouse" && e.clientX < innerWidth / 2 && manche.id === null) {
		Object.assign(manche, { id: e.pointerId, ox: e.clientX, oy: e.clientY }); const m = $("manche"); m.hidden = false; m.style.left = `${e.clientX}px`; m.style.top = `${e.clientY}px`; m.firstElementChild.style.translate = "0 0";
	} else regards.set(e.pointerId, [e.clientX, e.clientY]);
});
vue.addEventListener("pointermove", (e) => {
	if (!jeu) return;
	if (e.pointerId === manche.id) {
		let x = e.clientX - manche.ox, y = e.clientY - manche.oy; const n = Math.hypot(x, y), k = n > 52 ? 52 / n : 1; x *= k; y *= k;
		manche.x = x / 52; manche.y = -y / 52; $("manche").firstElementChild.style.translate = `${x}px ${y}px`; return;
	}
	const a = regards.get(e.pointerId); if (!a) return;
	const avant = [...regards.values()].map((v) => [...v]);
	const dx = e.clientX - a[0], dy = e.clientY - a[1]; a[0] = e.clientX; a[1] = e.clientY;
	if (regards.size === 2) { const l = [...regards.values()], d = (v) => Math.hypot(v[0][0] - v[1][0], v[0][1] - v[1][1]); jeu.distance = borne(jeu.distance * (d(avant) / Math.max(10, d(l))), 0.5, 45); return; }
	const k = 5.2 / Math.max(500, Math.min(innerWidth, innerHeight) * 1.4); jeu.lacet -= dx * k; jeu.tangage = borne(jeu.tangage + dy * k, jeu.vol ? -1.4 : -0.7, 1.4);
});
const lacher = (e) => { regards.delete(e.pointerId); if (e.pointerId === manche.id) { Object.assign(manche, { x: 0, y: 0, id: null }); $("manche").hidden = true; } };
for (const t of ["pointerup", "pointercancel", "lostpointercapture"]) vue.addEventListener(t, lacher);
vue.addEventListener("wheel", (e) => { e.preventDefault(); if (jeu) jeu.distance = borne(jeu.distance * Math.exp(e.deltaY * 0.0012), 0.5, 45); }, { passive: false });
addEventListener("keydown", (e) => { if (/TEXTAREA|INPUT/.test(e.target.tagName) || !jeu) return; if (e.code === "Escape") { fermer(); document.body.classList.remove("photo"); } if (/^Arrow|^Space$/.test(e.code) && e.target.tagName !== "BUTTON") e.preventDefault(); if (/^Arrow|^Key[WASD]$/.test(e.code)) arreterGuide(); if (!e.repeat) { if (e.code === "Space") jeu.sauter(true); if (e.code === "KeyF" || e.code === "KeyE") jeu.partie.agir(); if (e.code === "KeyG") jeu.partie.monter(); } touches.add(e.code); });
addEventListener("keyup", (e) => touches.delete(e.code));
addEventListener("blur", () => touches.clear());
addEventListener("resize", () => jeu?.taille());
document.addEventListener("visibilitychange", () => { if (jeu) jeu.dernier = performance.now(); if (document.hidden) { jeu?.partie.sauver(); sons.dormir(); } else if (jeu) sons.reveiller(); });

function voler(oui) {
	jeu.vol = oui; $("voler").setAttribute("aria-pressed", oui); $("monter").hidden = $("descendre").hidden = !oui; $("sauter").hidden = oui;
	if (oui) { jeu.partie.rompre(); jeu.vue.position.y += 10; } else jeu.aller(jeu.vue.position.x, jeu.vue.position.z, jeu.vue.position.y, jeu.lacet);
	jeu.sale = true;
}
function arreterGuide() {
	if (!jeu?.guide) return;
	const l = jeu.E.lieux[jeu.guide.k]; jeu.guide = null; $("guide").setAttribute("aria-pressed", "false");
	if (!jeu.vol) jeu.visiter(l);
}
$("voler").onclick = () => { arreterGuide(); voler(!jeu.vol); };
$("sauter").onpointerdown = () => jeu.sauter(true);
$("but").onclick = () => jeu.partie.aventure.suivre();
$("monture").onclick = () => jeu.partie.monter();
{ // agir : un toucher ; garder le doigt dessus répète les coups de pioche
	let encore; const lache = () => clearInterval(encore);
	$("agir").onpointerdown = () => { const p = jeu.partie; p.agir(); lache(); encore = setInterval(() => { if (jeu?.partie === p && p.action?.repete) p.agir(); else lache(); }, 420); };
	$("agir").onclick = (e) => { if (e.detail === 0) jeu.partie.agir(); }; for (const t of ["pointerup", "pointercancel", "pointerleave"]) $("agir").addEventListener(t, lache);
}
for (const [b, v] of [["monter", 1], ["descendre", -1]]) { $(b).onpointerdown = () => { jeu.monte = v; }; for (const t of ["pointerup", "pointerleave", "pointercancel"]) $(b).addEventListener(t, () => { if (jeu) jeu.monte = 0; }); }
$("guide").onclick = () => { if (jeu.guide) return arreterGuide(); jeu.partie.rompre(); jeu.guide = { k: 0, t: 0 }; jeu.sale = true; jeu.ombreVue = null; $("guide").setAttribute("aria-pressed", "true"); };
$("aide-ok").onclick = () => { $("aide").hidden = true; garder("visite-aide", 1); };

// ---------------------------------------------------------------- panneaux
const PANNEAUX = { partie: "Ma partie", carte: "Carte", vivants: "Qui est là ?", avis: "Mon avis", reglages: "Réglages" };
function fermer() { $("panneau").hidden = true; }
function ouvrirPanneau(quoi) {
	for (const p of Object.keys(PANNEAUX)) $(`p-${p}`).hidden = p !== quoi;
	$("panneau-titre").textContent = PANNEAUX[quoi]; $("panneau").hidden = false; $("panneau").scrollTop = 0; $("aide").hidden = true;
	({ partie: listerPartie, carte: dessinerCarte, vivants: listerVivants, avis: listerAvis, reglages: listerReglages })[quoi]();
}
for (const p of Object.keys(PANNEAUX)) if (p !== "partie") $(`b-${p}`).onclick = () => ($("panneau").hidden || $(`p-${p}`).hidden ? ouvrirPanneau(p) : fermer());
$("fermer").onclick = fermer; $("bourse").onclick = () => ($("panneau").hidden || $("p-partie").hidden ? ouvrirPanneau("partie") : fermer());
const bouton = (texte, faire, appuye) => { const b = document.createElement("button"); b.type = "button"; b.textContent = texte; if (appuye !== undefined) b.setAttribute("aria-pressed", appuye); b.onclick = faire; return b; };

function dessinerCarte() {
	const c = $("carte"), g = c.getContext("2d"), N = c.width, T = jeu.E.taille, p = (v) => (v / T + 0.5) * N;
	g.fillStyle = "#2c6a55"; g.fillRect(0, 0, N, N);
	const couleur = jeu.monde.U.carte1.value.image, [fond, ombre] = [couleur, jeu.monde.U.carte2.value.image];
	g.drawImage(fond, 0, 0, N, N);
	const petit = document.createElement("canvas"); petit.width = petit.height = 360; const q = petit.getContext("2d", { willReadFrequently: true }); q.drawImage(ombre, 0, 0, 360, 360);
	const d = q.getImageData(0, 0, 360, 360); // ombre du relief et eau par-dessus
	for (let k = 0; k < d.data.length; k += 4) { const [o, , e] = [d.data[k], 0, d.data[k + 2]]; if (e > 3) { d.data[k] = 34; d.data[k + 1] = 96; d.data[k + 2] = 128; d.data[k + 3] = Math.min(255, 140 + e); } else { d.data[k] = d.data[k + 1] = d.data[k + 2] = 0; d.data[k + 3] = (255 - o) * 0.35; } }
	q.putImageData(d, 0, 0); g.drawImage(petit, 0, 0, N, N); g.drawImage(jeu.monde.U.foret.value.apercu, 0, 0, N, N);
	const moi = jeu.vol || jeu.guide ? jeu.vue.position : jeu, pris = [];
	g.font = "700 23px Nunito, system-ui, sans-serif"; g.textAlign = "center"; g.lineJoin = "round";
	for (const l of jeu.E.lieux) {
		const x = p(l.x), y = p(l.z), w = g.measureText(l.nom).width; g.beginPath(); g.arc(x, y, 11, 0, 7); g.fillStyle = jeu.vus.has(l.cle) ? "#ff6f4e" : "#f3f0df"; g.fill(); g.lineWidth = 4; g.strokeStyle = "#0a241e"; g.stroke();
		const X = borne(x, w / 2 + 8, N - w / 2 - 8), Y = [y - 20, y + 36, y - 46, y + 62].find((h) => h > 22 && h < N - 6 && !pris.some(([a, b, e]) => Math.abs(b - h) < 25 && Math.abs(a - X) < (e + w) / 2 + 6)) ?? y - 20;
		pris.push([X, Y, w]); g.lineWidth = 6; g.strokeText(l.nom, X, Y); g.fillStyle = "#fff"; g.fillText(l.nom, X, Y);
	}
	g.save(); g.translate(p(moi.x), p(moi.z)); g.rotate(-jeu.lacet); g.beginPath(); g.moveTo(0, -20); g.lineTo(13, 14); g.lineTo(0, 7); g.lineTo(-13, 14); g.closePath(); g.fillStyle = "#ff2f6d"; g.fill(); g.lineWidth = 3; g.strokeStyle = "#fff"; g.stroke(); g.restore();
	$("lieux").replaceChildren(...jeu.E.lieux.map((l) => { const b = bouton(l.nom, () => { fermer(); jeu.visiter(l); }); b.classList.toggle("vu", jeu.vus.has(l.cle)); return b; }));
}
$("carte").onclick = (e) => {
	const r = $("carte").getBoundingClientRect(), T = jeu.E.taille, x = ((e.clientX - r.left) / r.width - 0.5) * T, z = ((e.clientY - r.top) / r.height - 0.5) * T;
	const l = [...jeu.E.lieux].sort((a, b) => Math.hypot(a.x - x, a.z - z) - Math.hypot(b.x - x, b.z - z))[0];
	if (Math.hypot(l.x - x, l.z - z) < T * 0.09) { fermer(); jeu.visiter(l); }
};
function listerPartie(etat = "") {
	const p = jeu.partie, ligne = (t, c) => { const li = document.createElement("li"); li.textContent = t; if (c) li.className = c; return li; }, m = p.J.monnaie;
	$("partie-bourse").textContent = `${m.icone} ${nombre(p.e.bourse)} ${m.nom.toLowerCase()} · ${nombre(p.e.gagne)} gagnés en tout`; $("partie-etat").textContent = typeof etat === "string" ? etat : "";
	$("achats").replaceChildren(...p.J.achats.filter((a) => a.prix.length).map((a) => { const n = p.niveau(a.cle), prix = p.prix(a), b = bouton("", () => listerPartie(p.ameliorer(a))), t = document.createElement("b"), s = document.createElement("span"); t.textContent = `${a.icone} ${a.nom} · niveau ${n}`; s.textContent = prix === Infinity ? `${a.effets[n]} — au maximum` : `${a.effets[n]} → ${a.effets[n + 1]} · ${nombre(prix)} ${m.icone}`; b.classList.toggle("possible", prix <= p.e.bourse); b.append(t, s); return b; }));
	const choix = p.mode.choix?.(); $("choix-titre").hidden = !choix; $("choix-titre").textContent = choix?.titre ?? ""; // la graine à semer, dans un jardin
	$("choix").replaceChildren(...(choix?.liste ?? []).map((c) => { const b = bouton("", () => { c.faire(); p.sauver(); listerPartie(); }), t = document.createElement("b"), s = document.createElement("span"); t.textContent = c.nom; s.textContent = c.detail; b.setAttribute("aria-pressed", c.pris); b.classList.toggle("possible", c.pris); b.append(t, s); return b; }));
	$("sac").replaceChildren(...p.mode.sac().map((t) => ligne(t)));
	const V = p.aventure, A = V.A, a = V.a, coche = (t, f) => ligne(`${f ? "✅" : "⬜"} ${t}`, f ? "fait" : ""), S = A.seuils, plein = (id, l) => { $(id).replaceChildren(...l); $(id).parentElement.hidden = !l.length; };
	const carte = (titre, detail, faire, ok) => { const b = bouton("", () => listerPartie(faire())), t = document.createElement("b"), s = document.createElement("span"); t.textContent = titre; s.textContent = detail; b.classList.toggle("possible", !!ok); b.append(t, s); return b; };
	$("partie-niveau").textContent = `⭐ Niveau ${V.niveau}, ${V.titre} · encore ${nombre(Math.max(0, (S[V.niveau] ?? a.xp) - a.xp))} points avant le suivant${V.bonus > 1 ? ` · gains +${Math.round((V.bonus - 1) * 100)} %` : ""}`;
	plein("histoire", A.chapitres.slice(0, a.chapitre).map((c, k) => { const li = coche(`${k + 1}. ${c.titre}${k + 1 < a.chapitre ? "" : ` — ${c.but} : ${V.avancee}/${c.n}`}`, k + 1 < a.chapitre), t = document.createElement("small"); t.textContent = c.recit; li.append(t); return li; }));
	plein("missions", V.missions.map((m, k) => { const f = a.jour.pris.includes(k); return coche(`${m.nom}${f ? "" : ` : ${nombre(Math.min(m.n, a.jour.fait[k]))}/${nombre(m.n)}`}`, f); }));
	plein("cuisine", [...A.plats.map((q) => carte(`${q.icone} ${q.nom} · ${q.effet.toLowerCase()}`, q.besoin.map((n, k) => (n ? `${A.plantes[k].nom} ${Math.min(n, a.plantes[k])}/${n}` : "")).filter(Boolean).join(" · "), () => V.cuisiner(q), q.besoin.every((n, k) => a.plantes[k] >= n)))]);
	const boutique = (l, champ, porte) => l.map((o) => { const eu = a[champ].includes(o.cle); return carte(`${o.icone} ${o.nom}${eu ? (a[porte] === o.cle ? " · avec toi" : " · au repos") : ""}`, `${eu ? "Toucher pour changer" : `${nombre(o.prix)} ${m.icone} · niveau ${o.niveau}`}${o.bonus ? ` · gains +${Math.round(o.bonus * 100)} %` : ""}`, () => V.acheter(o, champ, porte), eu ? a[porte] === o.cle : o.prix <= p.e.bourse && V.niveau >= o.niveau); });
	plein("compagnons", [...boutique(A.compagnons, "compagnons", "compagnon"), ...boutique(A.trainees, "trainees", "trainee")]);
	plein("maison", (A.decors ?? []).map((d) => carte(`${d.icone} ${d.nom}`, a.decors.includes(d.cle) ? "Chez toi" : `${nombre(d.prix)} ${m.icone} · gains +3 %`, () => V.decorer(d), a.decors.includes(d.cle) || d.prix <= p.e.bourse)));
	plein("photos", V.fiches().map((f) => coche(f.texte, f.fait)));
	$("photo").onclick = () => { fermer(); const n = V.photo(); if (!n) p.noter("📷 Belle photo ! Aucun nouveau défi cette fois"); };
	plein("merveilles", [[A.grottes.length, "🕯️ Grottes", a.grottes], [A.sommets.length, "🚩 Sommets", a.sommets], [A.perles.length, "🫧 Perles", a.perles], [A.esprits.length, "✨ Esprits de la nuit", a.esprits], [new Set(p.E.reserve.filter((r) => r.groupe === "Animaux").map((r) => r.cle)).size, "📷 Animaux observés", a.especes]].filter(([n]) => n).map(([n, t, l]) => coche(`${t} : ${l.length}/${n}`, l.length >= n)).concat([ligne(`💰 Trésors déterrés : ${a.tresors}`)], A.courses.map((c, k) => ligne(`🏁 ${c.de} → ${c.vers} : ${a.records[k] === undefined ? "pas encore courue" : `${a.records[k]} s ${["🥇", "🥈", "🥉"][c.temps.findIndex((t) => a.records[k] <= t)] ?? ""}`}`))));
	$("defis").replaceChildren(...p.mode.defis.map(([t, cle, n], k) => { const fait = p.e.faits.includes(k); return ligne(`${fait ? "✅" : "⬜"} ${t}${fait || n === 1 ? "" : ` : ${nombre(Math.min(n, p.e.n[cle] ?? 0))}/${nombre(n)}`}`, fait ? "fait" : ""); }));
	$("partie-zero").textContent = "Recommencer ce monde à zéro"; $("partie-zero").onclick = () => { $("partie-zero").textContent = "Tout effacer ici ? Touchez encore pour confirmer"; $("partie-zero").onclick = () => { const f = jeu.fiche; p.recommencer(); p.sauver = () => {}; fermer(); ouvrir(f); }; };
}
function listerVivants() {
	$("vivants").replaceChildren(...jeu.vie.catalogue().map(({ r, nom }) => bouton(nom, () => {
		fermer(); arreterGuide(); if (jeu.vol) voler(false);
		const s = jeu.E.sortes[r.s - 1], d = Math.min(26, 7 + s.rayon * r.e * 1.3), a = jeu.lacet;
		jeu.vie.inviter(r, jeu.x - Math.sin(a) * d, jeu.z - Math.cos(a) * d, jeu.y, a + Math.PI); annoncer(nom, "Touchez « Qui est là ? » pour en voir d'autres");
	})));
}
function listerReglages() {
	const h = $("r-heure"), f = $("r-finesse"), c = $("r-ciel"), s = $("r-sons"), M = jeu.partie.meteo;
	for (const x of [h, f, c, s]) for (const b of x.querySelectorAll("button")) b.remove();
	for (const [t, v] of [["Jour", false], ["Nuit", true]]) h.append(bouton(t, () => { if (!jeu.partie.mode.moment?.(v)) jeu.changerNuit(v); listerReglages(); }, jeu.nuit === v));
	const NOMS = { clair: "Beau temps", nuageux: "Nuages", brume: "Brume", pluie: "Pluie", orage: "Orage", neige: "Neige", cendres: "Cendres", sable: "Vent de sable", feuilles: "Feuilles au vent" };
	c.append(bouton("Automatique", () => { jeu.partie.meteoFixe = false; listerReglages(); }, !jeu.partie.meteoFixe), ...jeu.partie.J.temps.filter((t) => t.cle in TEMPS).map((t) => bouton(NOMS[t.cle], () => { jeu.partie.meteoFixe = true; M.changer(t.cle); listerReglages(); }, !!jeu.partie.meteoFixe && M.nom === t.cle)));
	s.append(bouton("Sons", () => { sons.regler(!sons.voulu); garder("visite-sons", sons.voulu); listerReglages(); }, sons.voulu), bouton("Musique", () => { sons.sansAir = !sons.sansAir; garder("visite-air", !sons.sansAir); listerReglages(); }, !sons.sansAir));
	const choisir = (v) => { jeu.auto = v; garder("visite-finesse", v); jeu.plafond = undefined; jeu.regler(v === "auto" ? 1 : v); listerReglages(); };
	f.append(bouton("Automatique", () => choisir("auto"), jeu.auto === "auto"), ...FINESSES.map((x, k) => bouton(x.nom, () => choisir(k), jeu.auto === k)));
}
$("r-photo").onclick = () => { fermer(); document.body.classList.add("photo"); };
$("r-mesure").onclick = () => { const m = $("mesure"); m.hidden = !m.hidden; m.textContent = "Mesure en cours…"; $("r-mesure").setAttribute("aria-pressed", !m.hidden); };
$("r-depart").onclick = () => { fermer(); arreterGuide(); if (jeu.vol) voler(false); jeu.partie.rompre(); jeu.depart(); };

// ---------------------------------------------------------------- avis
let avis = garder("visite-avis") ?? [], humeur = null;
$("avis-texte").value = garder("visite-brouillon") ?? "";
$("avis-texte").oninput = () => garder("visite-brouillon", $("avis-texte").value);
const phrase = (a) => `${a.monde}${a.lieu ? `, ${a.lieu}` : ""} : ${[a.humeur, a.texte].filter(Boolean).join(" — ")}`;
const toutLire = () => `Mes avis sur les mondes :\n${avis.map((a) => `- ${phrase(a)} (${a.x}, ${a.z}${a.ips ? ` ; ${a.ips} images par seconde, finesse ${a.finesse}` : ""}${a.nuit ? " ; de nuit" : ""}${a.minutes !== undefined ? ` ; ${a.minutes} min de jeu, ${a.gagne} gagnés, ${a.defis} défis${a.chapitre ? `, ${a.chapitre} chapitres` : ""}` : ""})`).join("\n")}`;
function listerAvis() {
	$("humeurs").replaceChildren(...HUMEURS.map((h) => bouton(h, () => { humeur = humeur === h ? null : h; listerAvis(); }, humeur === h)));
	$("avis-combien").textContent = avis.length ? `Avis notés : ${avis.length}` : "Aucun avis noté pour l'instant";
	$("avis-liste").replaceChildren(...avis.map((a, k) => { const li = document.createElement("li"); li.textContent = phrase(a); li.append(bouton("Effacer", () => { avis.splice(k, 1); garder("visite-avis", avis); listerAvis(); })); return li; }));
	$("avis-copier").hidden = !avis.length;
}
$("avis-noter").onclick = () => {
	const texte = $("avis-texte").value.trim();
	if (!humeur && !texte) { $("avis-etat").textContent = "Touchez d'abord une impression, ou écrivez quelques mots."; return; }
	const p = jeu.vol || jeu.guide ? jeu.vue.position : jeu, l = jeu.guide ? jeu.E.lieux[jeu.guide.k] : jeu.lieu;
	avis.push({ monde: jeu.fiche.nomFr, lieu: l?.nom, humeur, texte, x: Math.round(p.x), z: Math.round(p.z), ips: jeu.ips, finesse: jeu.q.nom.toLowerCase(), nuit: jeu.nuit, minutes: Math.round(jeu.partie.e.temps / 60), gagne: jeu.partie.e.gagne, defis: jeu.partie.e.faits.length, chapitre: jeu.partie.e.a.chapitre - 1 });
	garder("visite-avis", avis); humeur = null; $("avis-texte").value = ""; garder("visite-brouillon", ""); listerAvis();
	$("avis-etat").textContent = "Avis noté. Continuez la visite, ou copiez tout.";
};
async function copier(etat, secours) {
	const t = toutLire();
	try { await navigator.clipboard.writeText(t); etat.textContent = "Copié. Collez maintenant dans la conversation avec Claude."; }
	catch { secours.hidden = false; secours.value = t; secours.focus(); secours.select(); etat.textContent = "La copie automatique est refusée ici : gardez le doigt sur le texte, puis « Tout sélectionner » et « Copier »."; }
}
$("avis-copier").onclick = () => copier($("avis-etat"), $("avis-secours"));
function avisAccueil() {
	const s = $("accueil-avis"); s.replaceChildren();
	if (!avis.length) return;
	const h = document.createElement("h2"), p = document.createElement("p"), t = document.createElement("textarea"); t.hidden = true; t.readOnly = true; t.rows = 6;
	h.textContent = avis.length > 1 ? `Vous avez noté ${avis.length} avis` : "Vous avez noté un avis"; p.textContent = "Copiez-les, puis collez-les dans la conversation avec Claude."; p.setAttribute("aria-live", "polite");
	s.append(h, p, bouton("Copier tous mes avis", () => copier(p, t)), t);
}

addEventListener("hashchange", suivre);
suivre();
