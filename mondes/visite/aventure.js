// L'aventure commune à tous les mondes : histoire, courses, trésors, merveilles, cuisine, compagnons,
// niveaux, missions du jour. Textes, places, prix et chances viennent du vrai jeu (aventure.luau).
import * as THREE from "three";
import { echelle } from "./regles.js";

const liste = (l) => (Array.isArray(l) ? l : []); // une liste vide de Luau devient un objet
const TONS = [262, 311, 349, 415, 466], TEINTES = [[255, 120, 110], [255, 200, 90], [130, 230, 130], [110, 190, 255], [200, 140, 255]];
const SOUS = { achat: "amelioration", mission: "travail", epique: "rare" }; // noms du jeu, quand la visite en a un autre
const CABLE = 58, REPOUSSE = 260, CACHE = 45, REPOS = 180; // Voyage, Merveilles et Corps
const MEDAILLES = [["🥇", 1], ["🥈", 0.6], ["🥉", 0.35]];
const PHOTOS = { etoiles: ["🌌", "Le ciel en pleine nuit"], pluie: ["🌧️", "Le mauvais temps"], sommet: ["🏔️", "La vue depuis un sommet"], grotte: ["🕯️", "L'intérieur d'une grotte"], cascade: ["💦", "Une cascade de près"], animal: ["🦌", "Un animal juste observé"], vol: ["🪂", "En plein vol"] };
const BUTS = { jeu: "🎯", histoire: "📖", tresor: "🧭", missions: "🗓️" };

export class Aventure {
	constructor(partie) {
		const A = this.A = partie.J.aventure, e = partie.e; Object.assign(this, { p: partie, jeu: partie.jeu, bonus: 1, allure: 1, course: null, glisse: null, chant: null, plat: null, repos: 0, assis: 0, creuse: 0, etoiles: [], doree: 0, prochain: 200, tour: 0 });
		for (const k of ["grottes", "sommets", "perles", "esprits", "tresors", "courses", "tyroliennes", "herbes", "feux", "cascades"]) A[k] = liste(A[k]);
		const a = this.a = e.a ??= {};
		for (const [k, v] of Object.entries({ xp: 0, chapitre: 1, compte: Object.fromEntries(Object.entries(e.n).map(([c, n]) => [SOUS[c] ?? c, n])), grottes: [], sommets: [], perles: [], esprits: [], plantes: [0, 0, 0, 0], plats: [], photos: [], especes: [], tresors: 0, graine: Math.floor(Math.random() * 1000), records: {}, compagnons: [], trainees: [], decors: [], suivi: partie.J.mode === "exploration" ? "histoire" : "jeu" })) a[k] ??= v;
		this.niveau = this.rang(a.xp); this.cueilli = []; this.effraye = []; this.avant = null;
		this.photos = Object.keys(PHOTOS).filter((k) => ({ sommet: A.sommets.length, grotte: A.grottes.length, cascade: A.cascades.length, vol: partie.J.planeur })[k] !== 0 && !(k === "vol" && !partie.J.planeur));
		this.dessiner(); this.habiller(); this.jour();
		this.bienvenue = 5;
	}
	rang(xp) { const S = this.A.seuils; let n = 1; while (n < S.length && xp >= S[n]) n++; return n; }
	get titre() { return this.A.titres.filter((t) => t.niveau <= this.niveau).at(-1).nom; }
	get echelle() { return echelle(this.p.J, this.p.e.niveaux); }
	gagner(n) { return this.p.gagner(this.echelle * n, true); }

	// ------------------------------------------------------------ dessins
	dessiner() {
		const { A, p } = this, f = (g, c, e) => p.forme(g, c, e), groupe = (q, ...l) => { const g = new THREE.Group(); g.position.set(...q); g.add(...l); g.visible = false; p.monde.scene.add(g); return g; };
		const mat = new THREE.CylinderGeometry(0.2, 0.2, 12, 6), toile = new THREE.PlaneGeometry(5.2, 3, 8, 1); mat.translate(0, 5.4, 0); toile.translate(2.8, 9.6, 0);
		{ const a = toile.attributes.position; for (let k = 0; k < a.count; k++) a.setZ(k, Math.sin(a.getX(k) * 1.4) * 0.35); }
		this.drapeaux = A.sommets.map((o, k) => { const t = f(toile, this.a.sommets.includes(k) ? [255, 206, 84] : [214, 216, 224], 0.25); t.material.side = THREE.DoubleSide; return { p: o.p, k, t, g: groupe(o.p, f(mat, [120, 92, 64]), t) }; });
		const rose = new THREE.PlaneGeometry(0.5, 2); rose.translate(0, 1, 0); rose.rotateX(-1); const fleur = new THREE.SphereGeometry(0.42, 8, 6);
		const vert = f(rose, [84, 138, 58], 0.12).material; vert.side = THREE.DoubleSide; const pousses = this.A.plantes.map((q) => f(fleur, q.couleur, 0.35).material);
		this.herbes = A.herbes.map((o, k) => { const l = []; for (let n = 0; n < 6; n++) { const m = new THREE.Mesh(rose, vert); m.rotation.y = (n * Math.PI) / 3 + k; l.push(m); } for (let n = 0; n < 3; n++) { const m = new THREE.Mesh(fleur, pousses[o.espece - 1]); m.position.set(Math.cos(n * 2.1 + k) * 0.5, 1.5 + n * 0.25, Math.sin(n * 2.1 + k) * 0.5); l.push(m); } return { ...o, k, g: groupe(o.p, ...l) }; });
		const boule = new THREE.SphereGeometry(1, 14, 10), oeil = new THREE.SphereGeometry(0.17, 6, 5);
		this.esprits = A.esprits.map((o, k) => { const y = [-0.34, 0.34].map((x) => { const m = f(oeil, [30, 50, 60]); m.position.set(x, 0.15, -0.9); return m; }); return { ...o, k, g: groupe(o.p, f(boule, [170, 246, 226], 1), ...y) }; });
		this.perles = A.perles.map((o, k) => { const eau = o.p[1] + o.fond - 1.4, b = f(boule, [236, 240, 255], 1); b.scale.setScalar(0.7); return { ...o, k, eau, q: [o.p[0], eau, o.p[2]], g: groupe([o.p[0], eau + 0.6, o.p[2]], b) }; });
		const anneau = new THREE.TorusGeometry(9, 0.42, 8, 36);
		this.portes = [0, 1].map((k) => groupe([0, 0, 0], f(anneau, k ? [255, 226, 140] : [255, 130, 80], 0.9)));
		const caisse = new THREE.BoxGeometry(3.4, 2.2, 2.4); caisse.translate(0, 1.1, 0); const ferrure = new THREE.BoxGeometry(3.6, 0.4, 2.6); ferrure.translate(0, 1.5, 0);
		this.coffre = groupe([0, 0, 0], f(caisse, [150, 96, 46], 0.2), f(ferrure, [236, 190, 84], 0.55));
		const etoile = new THREE.OctahedronGeometry(1.2), matE = f(etoile, [255, 226, 130], 1).material; this.semerEtoile = (q) => { const o = new THREE.Mesh(etoile, matE); o.position.set(...q); p.monde.scene.add(o); return { p: q, o }; };
	}
	porteVers(g, o) { g.position.set(o.p[0], o.p[1] + 6, o.p[2]); g.rotation.y = o.cap; }

	// ------------------------------------------------------------ faits, niveaux, histoire, missions
	jour() { const d = Math.floor(Date.now() / 864e5); if (this.a.jour?.d !== d) this.a.jour = { d, fait: [0, 0, 0], pris: [] }; this.missions = this.A.jours[d % this.A.jours.length]; }
	fait(cle, n = 1) {
		if (cle === "rare" && this.p.J.mode === "peche") return; // pour le jeu, « rare » commence à épique
		cle = SOUS[cle] ?? cle; const { a, p } = this; a.compte[cle] = (a.compte[cle] ?? 0) + n;
		this.missions.forEach((m, k) => {
			if (m.fait !== cle || a.jour.pris.includes(k)) return; a.jour.fait[k] += n; if (a.jour.fait[k] < m.n) return;
			a.jour.pris.push(k); p.noter(`🗓️ Mission du jour : ${m.nom} +${this.gagner(0.8)}`, "rare"); this.experience(this.A.xp.mission);
			if (a.jour.pris.length === 3) p.noter(`🏅 Trois missions finies : bonus +${this.gagner(1.5)}`, "rare");
		});
		if (this.A.xp[cle]) this.experience(this.A.xp[cle] * n);
	}
	experience(n) {
		this.a.xp += n; const r = this.rang(this.a.xp); if (r <= this.niveau) return; this.niveau = r;
		this.p.noter(`⭐ Niveau ${r} ! +${this.gagner(0.4)}`, "rare"); const t = this.A.titres.find((x) => x.niveau === r); if (t) this.p.noter(`🎖️ Nouveau titre : ${t.nom}`, "rare");
		this.p.sons.jouer("niveau"); for (let k = 0; k < 4; k++) this.p.gerbes.jaillir(this.jeu.x, this.jeu.y + 6, this.jeu.z, TEINTES[k], 14, 13);
	}
	get chapitre() { return this.A.chapitres[this.a.chapitre - 1] ?? null; }
	get avancee() { const c = this.chapitre; return c ? Math.min(c.n, this.a.compte[c.fait] ?? 0) : 0; }
	raconter() { const c = this.chapitre; if (c) this.p.raconter(`📖 Chapitre ${this.a.chapitre} : ${c.titre}`, c.recit); }
	histoire() { // un chapitre compte ce qui a déjà été fait : on n'est jamais obligé de refaire
		const c = this.chapitre; if (!c || this.avancee < c.n) return;
		const fin = ++this.a.chapitre > this.A.chapitres.length; this.p.noter(`📖 Chapitre fini : ${c.titre} +${this.gagner(fin ? 4 : 1 + 0.3 * this.a.chapitre)}`, "rare"); this.p.sons.jouer("niveau"); this.fait("chapitre"); this.p.signaler("chapitres");
		if (fin) { this.p.raconter("📖 Fin de l'histoire", "Tu as vécu toute l'histoire de ce monde. Bravo ! Il reste des trésors, des courses et des merveilles à trouver."); if (this.a.suivi === "histoire") this.a.suivi = "jeu"; } else this.raconter();
	}

	// ------------------------------------------------------------ où aller
	proche(l, pris) { let m = null; for (const o of l) { if (pris?.(o)) continue; const d = this.p.loin(o.p); if (!m || d < m.d) m = { d, o }; } return m?.o; }
	get nuit() { return this.p.monde.U.nuit.value > 0.5; }
	tresor() { const L = this.A.tresors, n = L.length; return n ? L[(this.a.graine + this.a.tresors * 7) % n] : null; }
	cible(fait) { // → endroit où aller pour ce fait, et précision éventuelle
		const { A, a, p } = this, feu = () => this.proche(A.feux.map((q) => ({ p: q })))?.p;
		switch (fait) {
			case "grotte": return { p: this.proche(A.grottes, (o) => a.grottes.includes(o.cle))?.p };
			case "sommet": return { p: this.proche(this.drapeaux, (o) => a.sommets.includes(o.k))?.p };
			case "perle": return { p: this.proche(this.perles.map((o) => ({ ...o, p: o.q })), (o) => a.perles.includes(o.k))?.p };
			case "plante": return { p: this.proche(this.herbes, (o) => this.cueilli[o.k] > p.temps)?.p };
			case "tresor": { const t = this.tresor(); return this.chaud ? { p: t.p } : { note: t?.indice }; }
			case "habitant": return { p: (this.proche(p.habitants, (h) => p.e.parles.includes(h.lieu)) ?? this.proche(p.habitants))?.p };
			case "service": return { p: this.proche(p.habitants)?.p, note: "propose de porter un paquet" };
			case "feufollet": return this.nuit ? { p: this.proche(this.esprits, (o) => a.esprits.includes(o.k))?.p } : { p: feu(), note: "attends la nuit près du feu" };
			case "chant": return { p: A.pierres?.autel };
			case "repos": return { p: feu(), note: "reste immobile six secondes" };
			case "plat": { if (this.possible()) return { p: feu(), note: "tu as de quoi cuisiner" }; const manque = A.plats[0].besoin.findIndex((n, k) => a.plantes[k] < n); return { p: this.proche(this.herbes, (o) => this.cueilli[o.k] > p.temps || o.espece !== manque + 1)?.p, note: `cueille : ${A.plantes[Math.max(0, manque)].nom.toLowerCase()}` }; }
			case "course": return { p: this.proche(A.courses.map((c) => ({ p: c.arche })))?.p };
			case "photo": return { note: "touche ta bourse, puis « Photos »" };
			case "decor": return { note: "touche ta bourse, puis « Ma maison »" };
			case "construction": return { p: this.proche(A.chantiers ?? [], (c) => p.mode.bati?.(c.cle))?.p, note: "donne des bûches" };
			case "evenement": return this.etoiles.length ? { p: this.etoiles[0].p } : { note: "il y en a toutes les sept minutes" };
			case "animal": { const e = this.jeu.vie.betes.filter((x) => x.x !== undefined && x.nom).sort((x, y) => Math.hypot(x.x - this.jeu.x, x.z - this.jeu.z) - Math.hypot(y.x - this.jeu.x, y.z - this.jeu.z))[0]; return e ? { p: [e.x, e.y + 2, e.z] } : {}; }
			case "dore": return p.mode.dore ? { p: p.mode.dore.p } : { note: "un œuf doré apparaît toutes les 3 min 30" };
			default: { const o = p.mode.objectif(); return { p: o.p }; }
		}
	}
	objectif() {
		if (this.course) { const c = this.course, t = this.p.temps - c.debut, L = c.c.portes; return { texte: t < 0 ? `🏁 Départ dans ${Math.ceil(-t)}…` : `🏁 ${t.toFixed(1)} s · porte ${c.porte + 1}/${L.length}`, p: L[c.porte].p, urgent: true }; }
		const s = this.a.suivi, i = BUTS[s];
		if (s === "histoire" && this.chapitre) { const c = this.chapitre, q = this.cible(c.fait); return { texte: `${i} ${c.but} : ${this.avancee}/${c.n}${q.note ? ` (${q.note})` : ""}`, p: q.p }; }
		if (s === "tresor" && this.tresor()) return this.chaud ? { texte: `${i} Tu brûles ! Le trésor est tout près`, p: this.tresor().p } : { texte: `${i} Indice : ${this.tresor().indice}` };
		if (s === "missions") { const k = this.missions.findIndex((_, n) => !this.a.jour.pris.includes(n)); if (k >= 0) { const m = this.missions[k], q = this.cible(m.fait); return { texte: `${i} ${m.nom} : ${Math.floor(Math.min(m.n, this.a.jour.fait[k]))}/${m.n}${q.note ? ` (${q.note})` : ""}`, p: q.p }; } }
		return null;
	}
	suivre() { // toucher la phrase du haut change de but
		const L = ["jeu", ...(this.chapitre ? ["histoire"] : []), ...(this.tresor() ? ["tresor"] : []), ...(this.a.jour.pris.length < 3 ? ["missions"] : [])]; this.a.suivi = L[(L.indexOf(this.a.suivi) + 1) % L.length];
		this.p.noter({ jeu: "🎯 But : le jeu", histoire: "📖 But : l'histoire", tresor: "🧭 But : le trésor", missions: "🗓️ But : les missions du jour" }[this.a.suivi]); this.p.montrerBut(); this.p.sauver();
	}

	// ------------------------------------------------------------ ce qu'on peut toucher
	possible() { const v = this.a.plantes, L = this.A.plats.filter((q) => q.besoin.every((n, k) => v[k] >= n)); return L.find((q) => !this.a.plats.includes(q.cle)) ?? L.at(-1); }
	proches() {
		const l = [], { A, a, p } = this; if (this.course || this.glisse) return l;
		for (const g of A.grottes) if (!a.grottes.includes(g.cle)) l.push({ p: g.p, d: 12, nom: "🕯️ Ouvrir le coffre de la grotte", faire: () => { a.grottes.push(g.cle); p.gerbes.jaillir(...g.p, [255, 210, 90], 34); p.sons.jouer("niveau"); p.noter(`🕯️ Grotte ${a.grottes.length}/${A.grottes.length} explorée +${this.gagner(0.8 + 0.4 * a.grottes.length)}`, "rare"); p.signaler("grotte"); } });
		for (const o of this.perles) if (!a.perles.includes(o.k)) l.push({ p: o.q, d: 14, nom: "🫧 Plonger chercher la perle", faire: () => this.plonger(o) });
		for (const c of A.courses) l.push({ p: c.arche, d: 13, nom: `🏁 Course vers : ${c.vers}`, faire: () => this.partir(c) });
		if (!p.mode.aPied) for (const t of A.tyroliennes) l.push({ p: t.p, d: 12, nom: "🪢 S'élancer sur la tyrolienne", faire: () => this.elancer(t) });
		if (A.pierres) { l.push({ p: A.pierres.autel, d: 9, nom: this.chant ? "🎵 Réécouter la mélodie" : "🎵 Écouter les pierres", faire: () => this.ecouter() }); if (this.chant) A.pierres.pierres.forEach((q, k) => l.push({ p: q, d: 9, avant: 3, nom: `🎵 Faire chanter la pierre ${k + 1}`, faire: () => this.chanter(k) })); }
		const feu = A.feux.find((q) => p.loin(q) < 20), plat = feu && this.possible();
		if (feu) { if (plat) l.push({ d: 18, avant: 1, nom: `${plat.icone} Cuisiner : ${plat.nom.toLowerCase()}`, faire: () => this.cuisiner(plat) }); else if (p.J.mode !== "nuits") l.push({ d: 19, nom: this.nuit ? "☀️ Attendre le jour" : "🌙 Attendre la nuit", faire: () => { const v = !this.nuit; p.fondu(() => this.jeu.changerNuit(v)); } }); }
		const b = this.proieProche(); if (b) l.push({ p: [b.x, b.y + 3, b.z], d: 40, avant: -25, nom: `📷 Observer : ${b.nom.toLowerCase()}`, faire: () => this.observer(b) });
		return l;
	}
	proieProche() {
		if (this.p.temps - (this.vu ?? -9) < 4) return null; const veut = this.missions.some((m, k) => m.fait === "animal" && !this.a.jour.pris.includes(k)); let m = null;
		for (const e of this.jeu.vie.betes) { if (e.x === undefined || !e.groupe.visible || !e.nom || e.r?.groupe !== "Animaux" || (!veut && this.a.especes.includes(e.r.cle))) continue; const d = Math.hypot(e.x - this.jeu.x, e.z - this.jeu.z); if (d < 40 && (!m || d < m.d)) m = { d, e }; }
		return m?.e;
	}
	observer(b) { const { a, p } = this; this.vu = p.temps; b.calme = 0; p.sons.jouer("photo"); if (!a.especes.includes(b.r.cle)) { a.especes.push(b.r.cle); p.noter(`📷 Nouvel animal : ${b.nom} ! +${this.gagner(0.4 + (b.r.rare ?? 0) * 0.5)}`, "rare"); } p.signaler("animal"); }
	plonger(o) {
		const { p } = this; if (this.plonge) return; p.descendre(); this.plonge = { o, t: 0 }; p.sons.jouer("plouf"); p.gerbes.jaillir(...o.q, [200, 230, 245], 30, 9);
	}
	partir(c) {
		this.course = { c, porte: 0, debut: this.p.temps + 3 }; this.p.sons.jouer("touche"); this.p.noter(`🏁 ${c.de} → ${c.vers} : 🥇 ${c.temps[0]} s · 🥈 ${c.temps[1]} s · 🥉 ${c.temps[2]} s`);
	}
	arreter(texte) { if (!this.course) return; this.course = null; for (const g of this.portes) g.visible = false; if (texte) this.p.noter(texte, "mal"); }
	arrivee(t) {
		const { p, a } = this, c = this.course.c, k = this.A.courses.indexOf(c), avant = a.records[k], n = c.temps.findIndex((x) => t <= x), M = MEDAILLES[n]; this.arreter();
		const recente = this.payees?.[k] !== undefined && p.temps - this.payees[k] < 300; (this.payees ??= {})[k] = p.temps; if (avant === undefined || t < avant) a.records[k] = Math.round(t * 100) / 100;
		p.noter(`${M?.[0] ?? "🏁"} Arrivée en ${t.toFixed(1)} s +${this.gagner((M?.[1] ?? 0.15) * (recente ? 0.25 : 1))}`, "rare"); if (avant !== undefined && t < avant) p.noter("⚡ Nouveau record personnel !", "rare"); p.sons.jouer("niveau"); p.signaler("course");
	}
	elancer(t) { const L = t.points, long = L.slice(1).reduce((s, q, k) => s + Math.hypot(q[0] - L[k][0], q[1] - L[k][1], q[2] - L[k][2]), 0); this.p.rompre(); this.glisse = { L, k: 0, d: 0, long }; this.p.sons.jouer("aile"); this.p.signaler("tyrolienne"); }
	ecouter() { const n = 3 + Math.min(5, this.a.compte.chant ?? 0); this.chant = { suite: Array.from({ length: n }, () => Math.floor(Math.random() * 5)), k: 0, joue: 0, attente: 0.3 }; this.p.noter(`🎵 Écoute les ${n} notes, puis refais-les`); }
	note(k) { const q = this.A.pierres.pierres[k]; this.p.sons.note(TONS[k]); this.p.gerbes.jaillir(q[0], q[1] + 3, q[2], TEINTES[k], 26, 8); }
	chanter(k) {
		const c = this.chant; if (!c || c.joue < c.suite.length) return; this.note(k); if (c.suite[c.k] !== k) { this.chant = null; return this.p.noter("🎵 Fausse note… Réécoute la mélodie", "mal"); }
		if (++c.k < c.suite.length) return this.p.noter(`🎵 ${c.k}/${c.suite.length}`); const n = Math.min(5, this.a.compte.chant ?? 0); this.chant = null; this.p.noter(`🎶 Les pierres te répondent ! +${this.gagner(0.7 + 0.25 * n)}`, "rare"); this.p.sons.jouer("eclat"); this.p.signaler("chant");
	}
	cuisiner(q) {
		const { a, p } = this; if (!q.besoin.every((n, k) => a.plantes[k] >= n)) return "Il te manque des plantes"; if (!this.A.feux.some((f) => p.loin(f) < 20)) return "Approche-toi d'un feu pour cuisiner";
		q.besoin.forEach((n, k) => { a.plantes[k] -= n; }); this.plat = { q, reste: this.A.dureePlat }; p.sons.jouer("feu"); if (!a.plats.includes(q.cle)) { a.plats.push(q.cle); p.noter(`📒 Nouvelle recette +${this.gagner(0.8)}`, "rare"); }
		const t = `${q.icone} ${q.nom} : ${q.effet.toLowerCase()} pendant 5 min`; p.noter(t); p.signaler("plat"); return t;
	}
	trouver(genre, k, texte, fois, total) { const L = this.a[genre]; L.push(k); this.p.noter(`${texte} ${L.length}/${total} +${this.gagner(fois)}`, "rare"); this.p.sons.jouer("eclat"); if (L.length === total && total > 1) this.p.noter(`🏅 Tout trouvé ! Bonus +${this.gagner(3)}`, "rare"); }

	// ------------------------------------------------------------ compagnons, maison, photos
	acheter(o, champ, porte) {
		const { a, p } = this, L = a[champ]; if (L.includes(o.cle)) { a[porte] = a[porte] === o.cle ? null : o.cle; this.habiller(); p.sauver(); return a[porte] ? `${o.icone} ${o.nom} te suit` : `${o.icone} ${o.nom} se repose`; }
		if (this.niveau < o.niveau) return `Il faut être niveau ${o.niveau}`; if (o.prix > p.e.bourse) return `Il manque ${(o.prix - p.e.bourse).toLocaleString("fr-FR")} ${p.J.monnaie.icone}`;
		p.e.bourse -= o.prix; L.push(o.cle); a[porte] = o.cle; this.habiller(); p.afficher(); p.sons.jouer("niveau"); p.signaler("ami"); return `${o.icone} ${o.nom} : à toi !`;
	}
	habiller() {
		if (this.ami) { this.p.retirer(this.ami); this.p.figurants.splice(this.p.figurants.indexOf(this.ami), 1); this.ami = null; } const c = this.a.compagnon, r = c && this.p.E.reserve.find((x) => x.groupe === "Compagnons" && x.cle === c); if (!r) return;
		const e = this.ami = this.jeu.vie.creer(r); e.vole = c === "hibou" || c === "dragonnet"; e.poser(this.jeu.x ?? 0, this.jeu.y ?? 0, this.jeu.z ?? 0); e.avant.set(e.x, e.y, e.z); this.p.figurants.push(e);
	}
	decorer(d) { const { a, p } = this; if (a.decors.includes(d.cle)) return "Déjà chez toi"; if (!p.e.maison) return "Choisis d'abord une maison"; if (d.prix > p.e.bourse) return `Il manque ${(d.prix - p.e.bourse).toLocaleString("fr-FR")} ${p.J.monnaie.icone}`; p.e.bourse -= d.prix; a.decors.push(d.cle); p.afficher(); p.sons.jouer("niveau"); p.signaler("decor"); return `${d.icone} ${d.nom} : chez toi, c'est plus beau !`; }
	photo() {
		const { A, a, p, jeu } = this, pres = (l, d) => l.some((q) => p.loin(q) < d), T = { etoiles: () => this.nuit, pluie: () => !["clair", "nuageux"].includes(p.meteo.nom), sommet: () => pres(A.sommets.map((o) => o.p), 45), grotte: () => pres(A.grottes.map((o) => o.p), 32), cascade: () => pres(A.cascades, 90), animal: () => p.temps - (this.vu ?? -99) < 12, vol: () => !!p.aile };
		p.sons.jouer("photo"); let n = 0; for (const k of this.photos) if (!a.photos.includes(k) && T[k]()) { a.photos.push(k); n++; p.noter(`${PHOTOS[k][0]} Défi photo ${a.photos.length}/${this.photos.length} : ${PHOTOS[k][1].toLowerCase()} +${this.gagner(a.photos.length === this.photos.length ? 3 : 0.6)}`, "rare"); p.signaler("photo"); }
		jeu.moi.salue = 2; return n;
	}
	fiches() { return this.photos.map((k) => ({ fait: this.a.photos.includes(k), texte: `${PHOTOS[k][0]} ${PHOTOS[k][1]}` })); }

	// ------------------------------------------------------------ à chaque image
	get fige() { return !!this.glisse || !!this.plonge; }
	rompre() { this.arreter("Course abandonnée"); this.glisse = this.plonge = this.chant = null; }
	avancer(dt) {
		const { p, jeu, A, a } = this;
		if (this.glisse) {
			const g = this.glisse; g.d += CABLE * dt; let r = g.d, k = 0; for (; k < g.L.length - 1; k++) { const s = g.L[k], t = g.L[k + 1], d = Math.hypot(t[0] - s[0], t[1] - s[1], t[2] - s[2]); if (r <= d) { const f = r / d; jeu.x = s[0] + (t[0] - s[0]) * f; jeu.y = s[1] + (t[1] - s[1]) * f - 7; jeu.z = s[2] + (t[2] - s[2]) * f; jeu.moi.cap = Math.atan2(s[0] - t[0], s[2] - t[2]); break; } r -= d; }
			jeu.vy = 0; jeu.auSol = false; jeu.moi.poser(jeu.x, jeu.y, jeu.z); jeu.moi.tenir = [2.9, 2.9]; if (k >= g.L.length - 1) { const q = g.L.at(-1); this.glisse = null; jeu.moi.tenir = null; jeu.aller(q[0], q[2], q[1] - 3, jeu.lacet); }
		}
		if (this.plonge) { const s = this.plonge; s.t += dt; p.jauge(1 - s.t / 2.6); jeu.moi.groupe.visible = false; if (s.t > 2.6) { this.plonge = null; p.jauge(null); this.trouver("perles", s.o.k, "🫧 Perle", 0.35, this.perles.length); p.signaler("perle"); p.gerbes.jaillir(...s.o.q, [230, 240, 255], 30, 9); } }
		if (this.ami) {
			const e = this.ami, c = jeu.moi.cap, bx = jeu.x + Math.cos(c) * 3.4 + Math.sin(c) * 3.6, bz = jeu.z - Math.sin(c) * 3.4 + Math.cos(c) * 3.6; let k = Math.min(1, dt * 4); if (Math.hypot(bx - e.x, bz - e.z) > 60) k = 1; const x = e.x + (bx - e.x) * k, z = e.z + (bz - e.z) * k, bouge = Math.hypot(bx - e.x, bz - e.z) > 0.8;
			const cap = bouge ? Math.atan2(e.x - bx, e.z - bz) : c; e.cap += Math.atan2(Math.sin(cap - e.cap), Math.cos(cap - e.cap)) * Math.min(1, dt * 8); this.bas = (this.bas ?? 0) - dt; if (this.bas <= 0 || k === 1) { this.bas = 0.2; this.solAmi = p.sol(x, z, jeu.y + 6); } const y = e.vole ? jeu.y + 5 + Math.sin(p.temps * 3) * 0.4 : Math.max(this.solAmi, p.monde.niveauEau(x, z) - 0.8); e.poser(x, k === 1 ? y : e.y + (y - e.y) * Math.min(1, dt * 10), z);
		}
		if (a.trainee) { this.trace = (this.trace ?? 0) - dt; if (this.trace <= 0 && this.avant && Math.hypot(jeu.x - this.avant[0], jeu.z - this.avant[2]) > 0.4) { this.trace = 0.12; p.gerbes.jaillir(jeu.x, jeu.y + 1, jeu.z, A.trainees.find((t) => t.cle === a.trainee).couleur, 2, 2.5); } }
		if (this.chant && this.chant.joue < this.chant.suite.length) { const c = this.chant; c.attente -= dt; if (c.attente <= 0) { this.note(c.suite[c.joue++]); c.attente = 0.75; } }
		if (this.course) {
			const c = this.course, t = p.temps - c.debut, L = c.c.portes, o = L[c.porte];
			if (t > c.c.temps[2] * 1.8) this.arreter("Temps écoulé : retente ta chance !");
			else { this.porteVers(this.portes[0], o); this.portes[0].visible = true; this.portes[1].visible = !!L[c.porte + 1]; if (L[c.porte + 1]) this.porteVers(this.portes[1], L[c.porte + 1]); if (t >= 0 && Math.hypot(jeu.x - o.p[0], jeu.z - o.p[2]) < 20 && Math.abs(jeu.y + 3 - o.p[1]) < 40) { if (++c.porte >= L.length) this.arrivee(t); else p.sons.jouer("piece"); } }
		}
		for (const o of this.esprits) if (o.g.visible) { o.g.position.y = o.p[1] + Math.sin(p.temps * 2 + o.k) * 0.6; o.g.rotation.y = Math.atan2(o.p[0] - jeu.x, o.p[2] - jeu.z); }
		for (const s of [...this.etoiles]) { s.o.rotation.y = p.temps * 2; if (p.loin(s.p) < 9) { s.o.removeFromParent(); this.etoiles.splice(this.etoiles.indexOf(s), 1); p.noter(`🌟 Étoile +${this.gagner(0.12)}`); p.sons.jouer("eclat"); if (!this.venu) { this.venu = true; p.signaler("evenement"); } } }
		if (this.plat && (this.plat.reste -= dt) <= 0) { this.plat = null; p.noter("🍽️ L'effet du plat est passé"); }
		if (this.repos > 0 && (this.repos -= dt) <= 0) p.noter("🔥 Le repos ne fait plus effet");
		if (this.doree > 0 && (this.doree -= dt) <= 0) p.noter("✨ L'heure dorée est finie");
		this.bonus = (this.plat?.q.bonus ?? 1) * (this.repos > 0 ? 1.15 : 1) * (this.doree > 0 ? 2 : 1) * (1 + (A.compagnons.find((c) => c.cle === a.compagnon)?.bonus ?? 0)) * (1 + (A.confort ?? 0) * a.decors.length); this.allure = this.plat?.q.allure ?? 1;
	}
	regarder(dt) { // environ six fois par seconde
		const { p, jeu, A, a } = this; if (!p.libre) { this.avant = null; return; } const d3 = (q) => Math.hypot(q[0] - jeu.x, q[1] - jeu.y - 3, q[2] - jeu.z), plat = (q) => Math.hypot(q[0] - jeu.x, q[2] - jeu.z);
		// chemin parcouru
		const q = [jeu.x, jeu.y, jeu.z], pas = this.avant ? Math.hypot(q[0] - this.avant[0], q[2] - this.avant[2]) : 0; this.avant = q; if (pas < 40) { this.chemin = (this.chemin ?? 0) + pas; if (this.chemin > 20) { const n = Math.floor(this.chemin); this.chemin -= n; this.fait("marche", n); if (p.monture) this.fait("galop", n); } } if (p.aile) { this.enVol = (this.enVol ?? 0) + dt; if (this.enVol > 1) { this.enVol -= 1; this.fait("vol"); } }
		if (this.bienvenue > 0 && document.getElementById("aide").hidden && (this.bienvenue -= dt) <= 0 && a.chapitre === 1 && !this.avancee) this.raconter();
		for (const o of this.drapeaux) { o.g.visible = plat(o.p) < 900; if (d3(o.p) < 13 && !a.sommets.includes(o.k)) { o.t.material.uniforms.teinteObjet.value.set(1, 0.8, 0.33); this.trouver("sommets", o.k, "🚩 Sommet", 1.4, this.drapeaux.length); p.gerbes.jaillir(...o.p, [255, 210, 90], 34, 12); jeu.moi.salue = 2.2; p.signaler("sommet"); } }
		for (const o of this.herbes) { const la = !(this.cueilli[o.k] > p.temps), d = d3(o.p); o.g.visible = la && d < 190; if (la && d < 8) { this.cueilli[o.k] = p.temps + REPOUSSE; const n = a.plantes[o.espece - 1] = Math.min(99, a.plantes[o.espece - 1] + 1); p.noter(`🌿 ${A.plantes[o.espece - 1].nom} (${n})`); p.sons.jouer("ramasse"); p.signaler("plante"); } }
		for (const o of this.perles) o.g.visible = !a.perles.includes(o.k) && plat(o.p) < 190;
		for (const o of this.esprits) {
			const la = this.nuit && !a.esprits.includes(o.k) && !(this.effraye[o.k] > p.temps), d = d3(o.p); o.g.visible = la && d < 340; if (!la || d > 30) continue;
			if (d < 11) { this.trouver("esprits", o.k, "✨ Esprit", 0.8, this.esprits.length); p.gerbes.jaillir(...o.p, [170, 246, 226], 34, 10); p.signaler("feufollet"); } else if (p.monture || pas / dt > 24) { this.effraye[o.k] = p.temps + CACHE; p.noter("✨ L'esprit a eu peur. Reviens en marchant doucement", "mal"); }
		}
		const t = this.tresor(); if (t) {
			const chaud = plat(t.p) < 75 && Math.abs(jeu.y - t.p[1]) < 60; if (chaud && !this.chaud) { p.noter("🔥 Tu brûles ! Le trésor est tout près"); p.sons.jouer("touche"); } this.chaud = chaud; this.coffre.visible = false;
			if (plat(t.p) < 9 && Math.abs(jeu.y - t.p[1]) < 14 && !p.mode.aPied) { this.creuse += dt; p.jauge(this.creuse / 1.2); if (this.creuse >= 1.2) { this.creuse = 0; p.jauge(null); a.tresors++; this.chaud = false; p.gerbes.jaillir(t.p[0], t.p[1] + 1, t.p[2], [255, 210, 90], 44, 13); this.coffre.position.set(...t.p); this.ouvert = p.temps + 6; p.sons.jouer("niveau"); p.noter(`💰 Trésor n° ${a.tresors} déterré ! +${this.gagner(0.9)}`, "rare"); p.signaler("tresor"); p.noter(`🧭 Indice suivant : ${this.tresor().indice}`); } } else if (this.creuse) { this.creuse = 0; p.jauge(null); }
			if (this.ouvert > p.temps) this.coffre.visible = true;
		}
		this.assis = A.feux.some((f) => d3(f) < 15) && pas < 0.4 ? this.assis + dt : 0; if (this.assis >= 6 && this.repos < REPOS - 30) { if (this.repos <= 0) p.signaler("repos"); this.repos = REPOS; p.noter("🔥 Bien reposé : gains +15 % pendant 3 min"); }
		if (!(p.J.mode === "nuits" && this.nuit)) this.prochain -= dt; if (this.prochain <= 0) this.evenement(); if (this.etoiles.length && p.temps > this.finEtoiles) { for (const s of this.etoiles) s.o.removeFromParent(); this.etoiles = []; }
		this.histoire();
	}
	evenement() {
		const { p, jeu } = this; this.prochain = 400; this.venu = false; if (this.tour++ % 2) { this.doree = 60; p.noter("✨ Heure dorée : tous les gains sont doublés pendant une minute !", "rare"); p.sons.jouer("eclat"); return p.signaler("evenement"); }
		const l = [...p.E.lieux].filter((x) => x.genre !== "nid").sort((u, v) => Math.hypot(u.x - jeu.x, u.z - jeu.z) - Math.hypot(v.x - jeu.x, v.z - jeu.z))[0]; this.finEtoiles = p.temps + 90;
		for (let k = 0; k < 16; k++) { const r = Math.random() * 6.28, d = l.r * (0.5 + Math.random() * 0.8), x = l.x + Math.cos(r) * d, z = l.z + Math.sin(r) * d; this.etoiles.push(this.semerEtoile([x, Math.max(p.sol(x, z), p.monde.niveauEau(x, z)) + 3.4, z])); }
		p.noter(`🌠 Pluie d'étoiles : ${l.nom} ! Ramasse-les`, "rare"); p.sons.jouer("eclat");
	}
}
