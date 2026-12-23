// La partie : bourse, objectifs, rencontres, monture, aile, améliorations. Chaque sorte de jeu
// (œufs, mine, pêche, nuits, ville, exploration) ajoute ses règles dans modes.js.
// Prix, gains, vitesses et paroles viennent du vrai jeu (E.jeu) ; ici, tout est seulement plus court.
import * as THREE from "three";
import { echelle } from "./regles.js";
import { MODES } from "./modes.js";
import { Aventure } from "./aventure.js";
import { TEMPS, Gerbes, Meteo, borne, colonne, flamme, lucioles, simple } from "./effets.js";

const $ = (i) => document.getElementById(i);
const COURIR = 1.45; // Systemes/Corps.luau
const PAR_SOL = ["pierre", "herbe", "neige", "herbe", "pierre", "pierre", "sable", "herbe", "pierre"];
const MER = { peche: 1, fjord: 0.7, volcan: 0.6, jungle: 0.5, dinos: 0.6, ville: 0.6, nuits: 0.2, automne: 0.1, canyon: 0, mine: 0.1 };
const BOISES = new Set(["lavande-jardin", "pastel-jardin", "automne", "nuits", "jungle", "fjord", "dinos", "peche"]);
export const nombre = (n) => Math.floor(n).toLocaleString("fr-FR");

export class Partie {
	constructor(jeu, { garder, sons, annoncer }) {
		const { E, monde } = jeu;
		Object.assign(this, { jeu, E, monde, J: E.jeu, P: E.jeu.propre, garder, sons, annoncer, cle: `visite-partie-${E.nom}`, objets: [], figurants: [], lent: 0, temps: 0, chemin: 0, monture: null, aile: null, geste: null, offre: null, fini: false });
		this.e = Object.assign({ bourse: 0, gagne: 0, niveaux: {}, eclats: [], parles: [], n: {}, faits: [], temps: 0 }, garder(this.cle) ?? {});
		this.gerbes = new Gerbes(monde.scene); this.meteo = new Meteo(monde, this.J.temps);
		this.lucioles = BOISES.has(E.nom) || (E.numero && E.jeu.mode !== "mine") ? lucioles(monde.scene, monde.U, [0.75, 1, 0.35]) : null;
		this.colonne = colonne(monde.scene, monde.U);
		// éclats cachés
		const mat = simple(monde.U, [90, 220, 255], 0.85), forme = new THREE.OctahedronGeometry(1.3); forme.scale(0.75, 1.4, 0.75);
		this.eclats = (Array.isArray(this.J.eclats) ? this.J.eclats : []).map((p, k) => { const o = new THREE.Mesh(forme, mat); o.position.set(...p); o.visible = false; monde.scene.add(o); return { p, o, k }; });
		this.habitants = this.J.habitants.map((h) => ({ ...h, dit: 0 }));
		this.actions = this.habitants.map((h) => ({ p: h.p, d: 13, nom: `💬 Parler à ${h.nom}`, faire: () => this.parler(h) }));
		this.mode = new MODES[this.J.mode](this); this.aventure = new Aventure(this);
		this.afficher(); this.montrerBut();
	}
	get libre() { return !this.jeu.vol && !this.jeu.guide; }
	niveau(cle) { return this.e.niveaux[cle] ?? 0; }
	achat(cle) { return this.J.achats.find((a) => a.cle === cle); }
	sauver() { this.garder(this.cle, this.e); }
	loin(p) { return Math.hypot(this.jeu.x - p[0], (this.jeu.y + 3 - p[1]) * 0.6, this.jeu.z - p[2]); }
	sol(x, z, y = 5000) { const s = this.monde.terrain.appui(x, z, y, {}); return s.y === -Infinity ? this.monde.terrain.sol(x, z, 5000, {}).y : s.y; }
	reserve(cle) { return this.E.reserve.find((r) => r.cle === cle); }

	// ------------------------------------------------------------ gains et messages
	gagner(n, muet) { n = Math.max(1, Math.floor(n * (this.aventure?.bonus ?? 1))); this.e.bourse += n; this.e.gagne += n; if (!muet) { this.sons.jouer("piece"); this.sauver(); } this.afficher(); return n; }
	noter(texte, genre = "bien") {
		const p = document.createElement("span"); p.textContent = texte; p.className = genre;
		const n = $("notes"); n.append(p); while (n.children.length > 3) n.firstChild.remove();
		setTimeout(() => p.remove(), 4200);
		if (genre === "mal") this.sons.jouer("rate");
	}
	// Compte ce que le joueur fait, et coche les défis du carnet.
	signaler(cle, n = 1) {
		this.aventure.fait(cle, n);
		this.e.n[cle] = (this.e.n[cle] ?? 0) + n;
		for (const [k, [texte, quoi, combien]] of this.mode.defis.entries()) if (quoi === cle && !this.e.faits.includes(k) && this.e.n[cle] >= combien) {
			this.e.faits.push(k); const g = this.gagner(echelle(this.J, this.e.niveaux), true);
			this.noter(`🏅 Défi réussi : ${texte} +${g}`, "rare"); this.sons.jouer("niveau"); this.jeu.moi.salue = 2.2;
		}
		this.sauver();
	}
	afficher() { const t = `${this.J.monnaie.icone} ${nombre(this.e.bourse)}`; if (t !== this.vuBourse) { this.vuBourse = t; $("bourse").textContent = t; } $("bourse").classList.toggle("pleine", this.J.achats.some((a) => this.prix(a) <= this.e.bourse)); }
	prix(a) { return a.prix[this.niveau(a.cle)] ?? Infinity; }
	ameliorer(a) {
		const p = this.prix(a); if (p === Infinity) return;
		if (p > this.e.bourse) { this.sons.jouer("rate"); return `Il manque ${nombre(p - this.e.bourse)} ${this.J.monnaie.icone}`; }
		this.e.bourse -= p; this.e.niveaux[a.cle] = this.niveau(a.cle) + 1; this.sons.jouer("niveau"); this.signaler("achat"); this.afficher();
		this.gerbes.jaillir(this.jeu.x, this.jeu.y + 4, this.jeu.z, [255, 220, 110], 24);
		return `${a.icone} ${a.nom} : ${a.effets[this.niveau(a.cle)]}`;
	}
	recommencer() { this.garder(this.cle, null); this.garder(`visite-lieux-${this.E.nom}`, []); }

	// ------------------------------------------------------------ rencontres
	parler(h) {
		const s = this.e.service; this.sons.jouer("parle");
		const e = this.jeu.vie.fixes.find((x) => Math.hypot(x.x - h.p[0], x.z - h.p[2]) < 2.5); if (e) { e.repos = 0; e.salue = 1.2; }
		if (!this.e.parles.includes(h.lieu)) { this.e.parles.push(h.lieu); this.signaler("habitant"); }
		if (s?.vers === h.lieu) { this.e.service = null; this.repos = this.temps + 45; const g = this.gagner(echelle(this.J, this.e.niveaux) * s.prix); this.dire(h, `Merci pour le paquet ! Tiens, voilà pour toi.`); this.noter(`🤝 Service rendu, merci ! +${g}`, "rare"); this.signaler("service"); return; }
		this.dire(h, h.paroles[h.dit++ % h.paroles.length]);
		const autres = this.habitants.filter((a) => a !== h);
		if (!s && autres.length && this.temps > (this.repos ?? 0) && this.mode.paquets !== false) {
			const a = autres[Math.floor(Math.random() * autres.length)], d = Math.hypot(a.p[0] - h.p[0], a.p[2] - h.p[2]);
			this.offre = { h, a, prix: 0.4 + Math.min(1, d / 2500), fin: this.temps + 9 };
		}
	}
	dire(h, texte) { this.raconter(`${h.nom}, ${h.role.toLowerCase()}`, texte); }
	raconter(titre, texte) { const p = $("parole"); p.firstElementChild.textContent = titre; p.lastElementChild.textContent = texte; p.hidden = false; this.finParole = this.temps + 3 + texte.length * 0.06; }

	// ------------------------------------------------------------ bouger
	vitesse(n) { // `n` : à quel point le manche est poussé
		if (this.fige) return 0;
		const pied = (this.J.vitesse + this.niveau("vitesse") * this.J.pasVitesse) * (this.aventure?.allure ?? 1);
		if (this.monture) return Math.max(pied * 1.2, (this.J.voiture ? 62 : 40) + this.niveau("monture") * 7) * Math.max(0.3, n) * (this.mode.facteur ?? 1);
		return (n > 0.92 ? pied * (this.J.sansCourse ? 1 : COURIR) : pied * Math.max(0.35, n)) * (this.mode.facteur ?? 1);
	}
	get fige() { return !!(this.mode.fige || this.aventure?.fige); }
	get large() { return this.monture ? (this.J.voiture ? 2.6 : 1.7) : 1.1; }
	selle() { return this.mode.selle ? this.mode.selle() : this.J.voiture ? `voiture${Math.min(4, this.niveau("monture") + 1)}` : "cheval"; }
	monter() {
		if (this.monture) return this.descendre();
		const r = this.reserve(this.selle()); if (!r || this.mode.aPied || this.fige || this.aile) return;
		const etre = this.jeu.vie.creer(r); this.monture = { etre, haut: this.J.voiture ? 0.9 : r.assise ?? 3.1, cote: this.J.voiture ? -1.4 : 0, recul: r.recul ?? 0 };
		etre.groupe.visible = true; etre.monte = true; etre.cap = this.jeu.moi.cap; etre.poser(this.jeu.x, this.jeu.y, this.jeu.z); etre.avant.set(this.jeu.x, this.jeu.y, this.jeu.z);
		this.jeu.moi.assis = this.J.voiture ? "volant" : this.J.mode === "oeufs" ? "dos" : "selle"; if (this.J.voiture) this.jeu.distance = Math.max(this.jeu.distance, 20);
		this.sons.jouer(this.J.voiture ? "moteur" : this.J.mode === "oeufs" ? "cri" : "hennit"); this.signaler("monture");
	}
	descendre() { if (!this.monture) return; this.retirer(this.monture.etre); this.monture = null; this.jeu.moi.assis = false; }
	retirer(x) { x.groupe.removeFromParent(); x.detruire(); }
	ouvrirAile() {
		const J = this.jeu; if (!this.J.planeur || this.aile || this.monture || J.auSol || J.vy > 8 || J.y - this.sol(J.x, J.z, J.y) < 16) return false;
		this.aile = this.jeu.vie.creer(this.reserve("planeur")); this.aile.groupe.visible = true; this.vx = this.vz = 0; this.sons.jouer("aile"); this.signaler("aile"); return true;
	}
	fermerAile() { if (this.aile) { this.retirer(this.aile); this.aile = null; } }
	pas(d, r, nage) { // bruit des pas, selon le sol
		if (this.monture && this.J.voiture) return;
		this.chemin += d; if (this.chemin < (this.monture ? 9 : 6.5)) return; this.chemin = 0;
		this.sons.pas(nage ? "eau" : r.piece ? "bois" : PAR_SOL[r.genre] ?? "herbe");
	}
	// Le voyage par la carte, le vol et la visite guidée font lâcher ce qu'on portait.
	rompre() { this.descendre(); this.fermerAile(); this.mode.rompre?.(); this.aventure.rompre(); }

	// ------------------------------------------------------------ à chaque image
	avancer(dt) {
		const J = this.jeu, U = this.monde.U, h = innerHeight * (J.q.points > 1 ? 1.4 : 1);
		this.temps += dt; this.e.temps += dt;
		const oeil = J.vue.position, abri = this.abri;
		if (this.meteo.avancer(dt, oeil, J.q, h, abri) === "tonnerre") this.sons.jouer("tonnerre");
		this.gerbes.avancer(dt, h);
		if (this.lucioles) { this.lucioles.visible = U.nuit.value > 0.5 && this.meteo.pluie < 0.3; this.lucioles.ici.set(J.x, J.y, J.z); this.lucioles.ecran.value = h / 800; }
		if (this.libre) { this.mode.avancer(dt); this.aventure.avancer(dt); }
		if (this.monture) { const e = this.monture.etre, c = Math.cos(J.moi.cap), s = Math.sin(J.moi.cap); e.cap = J.moi.cap; e.poser(J.x - this.monture.cote * c - this.monture.recul * s, J.y, J.z + this.monture.cote * s - this.monture.recul * c); e.situer(); e.animer(dt, oeil); }
		if (this.aile) { this.aile.cap = J.moi.cap; this.aile.poser(J.x, J.y, J.z); this.aile.situer(); }
		for (const f of this.figurants) { const d = Math.hypot(f.x - oeil.x, f.z - oeil.z); f.groupe.visible = d < J.q.vie; if (f.groupe.visible) { f.situer(); f.animer(dt, oeil); } }
		for (const e of this.eclats) { const d = Math.hypot(e.p[0] - J.x, e.p[2] - J.z), pris = this.e.eclats.includes(e.k); e.o.visible = !pris && d < 260; if (!e.o.visible) continue; e.o.position.y = e.p[1] + Math.sin(this.temps * 2 + e.p[0]) * 0.4; e.o.rotation.set(0.35, this.temps * 1.6, 0); if (this.libre && this.loin(e.p) < 9 + this.niveau("aimant") * 3) this.prendreEclat(e); }
		if (this.colonne.visible) this.colonne.force.value = 0.34;
		this.lent -= dt; if (this.lent <= 0) { this.lent = 0.15; this.regarder(0.15); }
	}
	prendreEclat(e) {
		this.e.eclats.push(e.k); const n = this.e.eclats.length, g = this.gagner(15 + n * 3, true);
		this.gerbes.jaillir(...e.p, [120, 230, 255], 30); this.sons.jouer("eclat"); this.noter(`💠 Éclat ${n}/${this.eclats.length} +${g}`); this.signaler("eclat");
		if (n === this.eclats.length) this.noter(`💠 Tous les éclats ! +${this.gagner(2500)}`, "rare");
	}
	regarder(dt) { // ce qui n'a pas besoin d'être refait à chaque image
		const J = this.jeu, U = this.monde.U, T = this.monde.terrain;
		this.abri = this.meteo.nom !== "clair" && this.libre && T.recul(J.x, J.y + 5, J.z, 0, 1, 0, 30) < 28;
		if (this.meteo.nouveau) { this.meteo.nouveau = false; this.aCiel = [0.35, 0.7, 1]; if (this.meteo.nom !== "clair" || this.meteo.vieux) { const t = this.J.temps.find((x) => x.cle === this.meteo.nom); if (t) this.noter(t.nom); } }
		if (this.aCiel?.length && this.meteo.part >= this.aCiel[0]) { this.aCiel.shift(); this.monde.ciel(J.rendu); }
		if (!this.mode.sansMeteo?.()) { this.meteo.reste -= dt; if (this.meteo.reste <= 0 && !this.meteoFixe) this.meteo.changer(this.meteo.tirer()); if (this.meteo.reste <= 0) this.meteo.reste = 60; }
		const eau = this.monde.niveauEau(J.x, J.z), rive = [[40, 0], [-40, 0], [0, 40], [0, -40]].reduce((n, [a, b]) => n + (this.monde.niveauEau(J.x + a, J.z + b) > T.sol(J.x + a, J.z + b, 5000, {}).y ? 0.25 : 0), 0);
		this.sons.ambiance(dt, this.E.nom, { vent: 0.35 + 0.5 * this.meteo.gris + borne((J.y - 100) / 300, 0, 0.6), mer: Math.max(rive, 0.15) * (MER[this.E.nom] ?? (this.J.mode === "peche" ? 1 : 0.4)), pluie: this.meteo.pluie * (this.abri ? 0.5 : 1), foyer: this.mode.chaleur?.() ?? 0, nuit: U.nuit.value > 0.5, vie: BOISES.has(this.E.nom) ? 0.8 : 0.35, eau });
		if (!$("parole").hidden && this.temps > this.finParole) $("parole").hidden = true;
		if (this.offre && this.temps > this.offre.fin) this.offre = null;
		// bouton d'action : la chose la plus proche
		let mieux = null;
		if (this.libre) {
			for (const a of [...this.actions, ...this.mode.proches(), ...this.aventure.proches()]) { const d = a.p ? this.loin(a.p) : a.d; if (d <= a.d && (!mieux || d - (a.avant ?? 0) < mieux.n) && (!a.si || a.si())) mieux = { n: d - (a.avant ?? 0), a }; }
			if (this.offre && this.loin(this.offre.h.p) < 15) { const { a, prix, h: mieuxH } = this.offre; mieux = { a: { nom: `📦 Porter un paquet à ${a.nom}`, faire: () => { this.e.service = { vers: a.lieu, prix }; this.offre = null; this.dire(mieuxH, `Merci ! ${a.nom} l'attend.`); this.noter(`📦 Paquet pour ${a.nom} (${this.E.lieux.find((l) => l.cle === a.lieu).nom})`); this.sauver(); } } }; }
			if (this.mode.presse) mieux = { a: this.mode.presse }; // le poisson mord : rien d'autre ne compte
		}
		this.action = mieux?.a ?? null;
		const b = $("agir"), t = this.action ? (typeof this.action.nom === "function" ? this.action.nom() : this.action.nom) : "";
		if (b.textContent !== t) b.textContent = t; b.hidden = !t;
		const m = $("monture"), peut = this.libre && (this.monture || (!this.mode.aPied && !this.fige && this.reserve(this.selle())));
		m.hidden = !peut; if (peut) { const n = this.monture ? "Descendre" : this.J.voiture ? "Voiture" : this.J.mode === "oeufs" ? this.P.bete.fr[0].toLocaleUpperCase("fr") + this.P.bete.fr.slice(1) : "Cheval"; if (m.textContent !== n) m.textContent = n; }
		this.aventure.regarder(dt); this.montrerBut();
	}
	agir() { if (this.action && this.libre) { this.action.faire(); this.lent = 0; } }
	montrerBut() {
		const s = this.e.service && this.habitants.find((h) => h.lieu === this.e.service.vers); let b = this.mode.objectif(); const v = this.aventure.objectif(); if (v && (!b.urgent || v.urgent)) b = v;
		if (s && !b.urgent) b = { texte: `📦 Porte le paquet à ${s.nom}`, p: s.p };
		const J = this.jeu, d = b.p && Math.hypot(b.p[0] - J.x, b.p[2] - J.z), t = b.texte + (d > 12 ? ` ·\u00a0${Math.round(d)}\u00a0m` : "");
		if (t !== this.vuBut) { this.vuBut = t; $("but").lastElementChild.textContent = t; }
		const f = $("but").firstElementChild; f.hidden = !b.p; if (b.p) f.style.rotate = `${Math.atan2(b.p[0] - J.x, -(b.p[2] - J.z)) + J.lacet}rad`;
		$("tableau").hidden = !this.libre;
		this.colonne.visible = !!b.p && d > 45 && this.libre; if (b.p) this.colonne.position.set(b.p[0], b.p[1] - 4, b.p[2]);
		this.but = b;
	}
	jauge(part) { const j = $("jauge"); j.hidden = part === null; if (part !== null) j.firstElementChild.style.width = `${borne(part, 0, 1) * 100}%`; }
	fondu(faire) { const v = $("voile"); v.classList.add("noir"); setTimeout(() => { if (this.jeu.fini) return; faire(); v.classList.remove("noir"); }, 550); }
	decouvrir(l, n) { const g = n === 1 ? 0 : this.gagner((this.J.gainLieu * n) / 2, true); this.sons.jouer("eclat"); if (g) this.noter(`📍 ${l.nom} +${g}`, "rare"); this.signaler("lieu"); }

	// ------------------------------------------------------------ objets de la partie
	forme(geo, couleur, eclat) { const o = new THREE.Mesh(geo, simple(this.monde.U, couleur, eclat)); this.monde.scene.add(o); return o; }
	flamme(p, taille) { const o = flamme(this.monde.scene, this.monde.U, taille); o.position.set(...p); return o; }
}
export { TEMPS };
