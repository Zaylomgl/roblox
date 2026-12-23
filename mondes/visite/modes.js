// Les jeux de la visite, un par sorte de monde. Chacun dit quoi faire (`objectif`), ce qu'on peut
// toucher (`proches`), ce qui se passe avec le temps (`avancer`) et ce qu'on transporte (`sac`).
import * as THREE from "three";
import { animal, curseur, etape, ferrage, force, genreDeNuit, mutation, piece, qualite, rarete, recolte, repas, tempsVif } from "./regles.js";

const alea = (a, b) => a + Math.random() * (b - a), au = (l) => l[Math.floor(Math.random() * l.length)];
const nombre = (n) => Math.floor(n).toLocaleString("fr-FR");
const pluriel = (n, mot) => `${nombre(n)} ${mot}${n > 1 ? "s" : ""}`;

class Mode {
	constructor(partie) { this.p = partie; this.jeu = partie.jeu; this.J = partie.P; this.e = partie.e; this.defis = [...this.constructor.DEFIS, ["Découvre trois lieux", "lieu", 3], ["Parle à trois habitants", "habitant", 3]].filter((d) => d[1] !== "habitant" || partie.J.habitants.length >= 3).map((d) => [d[0].replace("{betes}", this.J?.bete?.frs), ...d.slice(1)]); }
	proches() { return []; }
	avancer() {}
	sac() { return []; }
	conseil() { const a = this.p.J.achats.find((x) => x.cle === this.constructor.CLE); return a && this.p.prix(a) <= this.e.bourse ? { texte: `Touche ta bourse ${this.p.J.monnaie.icone} pour améliorer : ${a.nom.toLowerCase()}` } : null; }
	// Marche d'un poursuivant vers un point, pieds au sol.
	suivre(etre, but, pas) {
		const dx = but[0] - etre.x, dz = but[2] - etre.z, d = Math.hypot(dx, dz) || 1, k = Math.min(1, pas / d), x = etre.x + dx * k, z = etre.z + dz * k;
		etre.cap = Math.atan2(-dx, -dz); etre.poser(x, this.jeu.monde.terrain.sol(x, z, 5000, {}).y, z); return d - pas;
	}
}

// ---------------------------------------------------------------- exploration
class Exploration extends Mode {
	static DEFIS = [["Ramasse cinq éclats", "eclat", 5], ["Ramasse quinze éclats", "eclat", 15], ["Plane depuis une hauteur", "aile", 1], ["Monte à cheval", "monture", 1], ["Rends un service", "service", 1], ["Découvre six lieux", "lieu", 6]];
	objectif() {
		const { E } = this.p, J = this.jeu, reste = E.lieux.filter((l) => !J.vus.has(l.cle)).sort((a, b) => Math.hypot(a.x - J.x, a.z - J.z) - Math.hypot(b.x - J.x, b.z - J.z));
		if (reste.length) return { texte: `Va voir ${reste[0].nom} : ${E.lieux.length - reste.length}/${E.lieux.length} lieux`, p: [reste[0].x, reste[0].y, reste[0].z] };
		const n = this.e.eclats.length, t = this.p.eclats.length;
		return { texte: n < t ? `Trouve les éclats cachés : ${n}/${t} 💠` : "Tout est découvert, bravo !" };
	}
	sac() { return [`💠 ${this.e.eclats.length} éclats sur ${this.p.eclats.length}`, `📍 ${this.jeu.vus.size} lieux sur ${this.p.E.lieux.length}`]; }
}

// ---------------------------------------------------------------- œufs à voler
class Oeufs extends Mode {
	static CLE = "vitesse";
	static DEFIS = [["Rapporte ton premier œuf", "oeuf", 1], ["Fais éclore trois {betes}", "eclos", 3], ["Obtiens une mutation", "mutation", 1], ["Monte ta plus belle bête", "monture", 1], ["Améliore trois fois", "achat", 3], ["Rapporte un œuf épique ou mieux", "beau", 1]];
	constructor(p) {
		super(p); const { J, e } = this; e.dinos ??= []; e.index ??= []; this.seconde = 0;
		const V = p.monde.vivants;
		this.nids = J.nids.map((n) => { const g = p.jeu.vie.fixes[V.indexOf(p.E.poses[n.gardienne - 1])]; p.jeu.vie.liberer(g); return { ...n, g, repos: [g.x, g.y, g.z], cap: g.cap, lieu: p.E.lieux.find((l) => l.cle === n.lieu), pris: [0, 0, 0] }; });
		this.dessiner();
	}
	get dore() { const d = this.or; return d && { p: d.p }; }
	dorer(dt) { // un œuf doré de temps en temps : il vaut trois fois plus
		this.attenteOr = (this.attenteOr ?? this.J.dore.attente) - dt; if (this.or || this.attenteOr > 0) return; this.attenteOr = this.J.dore.attente; const n = au(this.nids.filter((x) => this.fuit(x.rang))) ?? this.nids[0], k = Math.floor(Math.random() * 3); if (n.pris[k]) return;
		const p = this.p.E.poses[n.oeufs[k] - 1].c.slice(0, 3); this.or = { n, k, p, o: this.p.forme(new THREE.TorusGeometry(2.6, 0.22, 8, 28).rotateX(Math.PI / 2), [255, 206, 70], 1) }; this.or.o.position.set(...p); this.p.noter(`✨ Un œuf DORÉ est apparu : ${n.lieu.nom}`, "rare"); this.p.sons.jouer("eclat");
	}
	get vite() { return (this.p.J.vitesse + this.p.niveau("vitesse") * this.p.J.pasVitesse) * this.J.charge; }
	reveil(r) { return this.J.reveil[r === 1 ? 0 : 1]; }
	fuit(r) { const v = this.vite, ecart = this.J.rangs[r - 1].vitesse - v; return ecart <= 0 || 15 + v * this.reveil(r) - (9 + r) > ecart * (this.J.territoire / v); }
	nom(d) { const m = d.e && this.J.mutations.find((x) => x.cle === d.m); return `${d.d ? "✨ Doré " : ""}${m ? `${m.icone} ` : ""}${this.J.rangs[d.r - 1].nom}${m ? ` ${m.nom.toLowerCase()}` : ""}`; }
	valeur(d) { const m = d.e && this.J.mutations.find((x) => x.cle === d.m); return this.J.rangs[d.r - 1].revenu * (d.d ? this.J.dore.fois : 1) * (m ? m.fois : 1); }
	revenu() { return this.e.dinos.reduce((s, d) => s + (d.e ? this.valeur(d) : 0), 0) * (1 + 0.2 * this.p.niveau("nourriture")) * (1 + 0.02 * this.e.index.length); }
	get aPied() { return !!this.porte; }
	get facteur() { return this.porte ? this.J.charge : 1; }
	selle() { const r = Math.max(0, ...this.e.dinos.filter((d) => d.e).map((d) => d.r)); return r ? `selle${r}` : ""; }
	proches() {
		if (this.porte) return [];
		const l = []; for (const n of this.nids) n.oeufs.forEach((o, k) => { if (!n.pris[k]) l.push({ p: this.p.E.poses[o - 1].c, d: 11, nom: `🥚 Prendre l'œuf ${this.J.rangs[n.rang - 1].nom.toLowerCase()}`, faire: () => this.prendre(n, k) }); });
		return l;
	}
	prendre(n, k) {
		this.p.descendre(); n.pris[k] = 14; this.jeu.monde.cacher(n.oeufs[k], true); this.jeu.sale = true;
		const r = this.p.reserve(`oeuf${n.rang}`), o = this.jeu.vie.creer({ ...r, e: r.e * 0.62 }); o.groupe.visible = true; const or = this.or?.n === n && this.or.k === k; if (or) { this.or.o.removeFromParent(); this.or = null; } this.porte = { n, o, or, reveil: this.reveil(n.rang), chasse: true }; this.jeu.moi.tenir = [1.25, 1.25];
		this.p.sons.jouer("ramasse"); this.p.sons.jouer("cri"); this.p.noter("La gardienne se réveille : cours !", "rare");
	}
	rompre() { if (!this.porte) return; this.p.retirer(this.porte.o); this.porte = null; this.jeu.moi.tenir = null; }
	deposer() {
		const { n, or } = this.porte, d = { r: n.rang, d: or, m: or ? "" : mutation(this.J, Math.random()), f: this.J.rangs[n.rang - 1].eclosion * (1 - 0.1 * this.p.niveau("couveuse")), e: false }, L = this.e.dinos;
		this.rompre();
		if (L.length >= this.J.enclos.socles.length) { const pire = L.reduce((a, b) => (this.valeur(b) < this.valeur(a) ? b : a)); if (this.valeur(pire) > this.valeur(d)) return this.p.noter("Ton enclos est plein : cet œuf est moins rare que les autres", "mal"); L.splice(L.indexOf(pire), 1); this.p.noter(`${this.nom(pire)} retourne à la nature`); }
		L.push(d); this.p.noter(`🥚 Œuf déposé : il éclot dans ${Math.ceil(d.f)} s`); this.p.sons.jouer("niveau"); this.p.signaler("oeuf"); if (d.r >= 3) this.p.signaler("beau"); if (or) this.p.signaler("dore"); this.dessiner();
	}
	dessiner() { // œufs et petits sur leurs socles
		for (const x of this.vus ?? []) { this.p.retirer(x); this.p.figurants.splice(this.p.figurants.indexOf(x), 1); }
		this.vus = this.e.dinos.map((d, k) => { const r = this.p.reserve(d.e ? `petit${d.r}` : `oeuf${d.r}`), g = d.e && d.m === "geant" ? 1.5 : 1, x = this.jeu.vie.creer({ ...r, e: r.e * g, haut: r.haut * g }), s = this.J.enclos.socles[k], c = this.J.enclos.centre; x.poser(s[0], s[1] + 0.35, s[2]); x.avant.set(s[0], s[1], s[2]); x.cap = Math.atan2(s[0] - c[0], s[2] - c[2]); this.p.figurants.push(x); return x; });
	}
	avancer(dt) {
		const { p, jeu } = this; this.dorer(dt);
		for (const n of this.nids) {
			n.pris.forEach((t, k) => { if (t > 0) { n.pris[k] = t - dt; if (n.pris[k] <= 0) { n.pris[k] = 0; jeu.monde.cacher(n.oeufs[k], false); jeu.sale = true; } } });
			const chasse = this.porte?.n === n && this.porte.chasse, novice = chasse && !this.e.dinos.length && !this.e.index.length;
			const v = Math.min(this.J.rangs[n.rang - 1].vitesse, novice ? this.p.J.vitesse * this.J.charge * this.J.debutant : Infinity);
			if (chasse) {
				this.porte.reveil -= dt;
				if (Math.hypot(jeu.x - n.repos[0], jeu.z - n.repos[2]) > this.J.territoire) { this.porte.chasse = false; p.noter("Elle abandonne ! Rentre vite 😅"); }
				else if (this.porte.reveil <= 0) {
					if (this.suivre(n.g, [jeu.x, jeu.y, jeu.z], v * dt) < 9 + n.rang) { this.rompre(); p.sons.jouer("mal"); p.noter(n.rang === 1 ? "Attrapé ! L'œuf est perdu. Cours dès que tu l'as pris 🏃" : "Attrapé ! L'œuf est perdu. Améliore ta vitesse 👟", "mal"); const [x, y, z] = this.J.enclos.porte; jeu.aller(x, z, y + 3, jeu.lacet); }
				}
			} else if (Math.hypot(n.g.x - n.repos[0], n.g.z - n.repos[2]) > 1) this.suivre(n.g, n.repos, v * 0.7 * dt);
			else n.g.cap = n.cap;
		}
		if (this.porte) {
			const o = this.porte.o, c = jeu.moi.cap; o.cap = c; o.poser(jeu.x - Math.sin(c) * 1.9, jeu.y + 4 - o.haut, jeu.z - Math.cos(c) * 1.9); o.situer();
			if (Math.hypot(jeu.x - this.J.enclos.centre[0], jeu.z - this.J.enclos.centre[2]) < 24) this.deposer();
		}
		let eclot = false;
		for (const d of this.e.dinos) if (!d.e) {
			d.f -= dt; if (d.f > 0) continue; d.e = eclot = true; p.sons.jouer("eclot"); p.signaler("eclos");
			const cle = `${d.r}-${d.d ? "dore" : d.m}`, m = this.J.mutations.find((x) => x.cle === d.m); p.noter(m ? `Mutation ! ${this.nom(d)} : revenu ×${m.fois}` : `🐣 Éclosion : ${this.J.bete.fr} (${this.nom(d).toLowerCase()}) !`, m ? "rare" : "bien"); if (m) p.signaler("mutation");
			if (!this.e.index.includes(cle)) { this.e.index.push(cle); p.noter(`📖 Collection : ${this.nom(d)} +${p.gagner(this.valeur(d) * 15, true)}`); }
		}
		if (eclot) this.dessiner();
		this.seconde += dt; if (this.seconde >= 1) { this.seconde -= 1; const r = this.revenu(); if (r >= 1) p.gagner(r, true); }
	}
	objectif() {
		if (this.porte) return { texte: this.porte.chasse ? "🏃 Fuis vers ton enclos !" : "Rapporte l'œuf à ton enclos", p: this.J.enclos.centre, urgent: true };
		const c = this.conseil(); if (c && this.e.dinos.length) return c;
		const n = [...this.nids].reverse().find((x) => this.fuit(x.rang)) ?? this.nids[0];
		return { texte: `Prends un œuf : ${n.lieu.nom}`, p: [n.lieu.x, n.lieu.y, n.lieu.z] };
	}
	sac() { return this.e.dinos.length ? [`Revenu : ${nombre(this.revenu())} par seconde`, ...this.e.dinos.map((d) => (d.e ? `${this.J.bete.icone} ${this.nom(d)} : ${this.valeur(d)} par seconde` : `🥚 ${this.nom(d)} : éclot dans ${Math.ceil(d.f)} s`))] : ["Ton enclos est vide : va chercher un œuf"]; }
}

// ---------------------------------------------------------------- refuge
class Refuge extends Mode {
	static CLE = "recette";
	static DEFIS = [["Lance quinze repas", "repas", 15], ["Apprivoise trois animaux", "apprivoise", 3], ["Ramène un animal de chaque pré", "espece", 5], ["Fais grandir un animal jusqu'au bout", "grand", 1], ["Monte un de tes animaux", "monture", 1], ["Améliore trois fois", "achat", 3]];
	constructor(p) {
		super(p); const { J, e } = this, V = p.monde.vivants; e.betes ??= []; e.index ??= []; this.seconde = 0; this.cadence = 0; this.vivres = this.place;
		this.pres = J.pres.map((n) => ({ ...n, lieu: p.E.lieux.find((l) => l.cle === n.lieu) }));
		this.sauvages = this.pres.flatMap((n) => n.betes.map((q) => { const g = p.jeu.vie.fixes[V.indexOf(p.E.poses[q - 1])]; p.jeu.vie.liberer(g); return { g, rang: n.rang, lieu: n.lieu, donne: 0, calme: 9, attente: alea(0, 5), but: [g.x, g.y, g.z], m: mutation(J, Math.random()) }; }));
		this.dessiner();
	}
	get place() { return 12 + 4 * this.p.niveau("sac"); }
	get force() { return force(this.p.niveau("recette")); }
	get aPied() { return !!this.suit; }
	nom(b) { const m = b.m === "dore" ? { icone: "✨", nom: "Doré" } : this.J.mutations.find((x) => x.cle === b.m); return `${m ? `${m.icone} ` : ""}${this.J.rangs[(b.r ?? b.rang) - 1].nom}${m ? ` ${m.nom.toLowerCase()}` : ""}`; }
	valeur(b) { return animal(this.J, b.r, b.n, b.m); }
	revenu() { return this.e.betes.reduce((s, b) => s + this.valeur(b), 0) * (1 + 0.2 * this.p.niveau("soins")) * (1 + 0.02 * this.e.index.length); }
	selle() { const b = this.e.betes.filter((x) => x.n >= this.J.montable).sort((a, c) => this.valeur(c) - this.valeur(a))[0]; return b ? `selle${b.r}` : ""; }
	chez() { const c = this.J.enclos.centre; return Math.hypot(this.jeu.x - c[0], this.jeu.z - c[2]); }
	// L'animal du pré à portée, le plus proche ; `max` : jusqu'où l'on lance.
	proche(max) { let b = null; for (const s of this.sauvages) { const d = Math.hypot(s.g.x - this.jeu.x, s.g.z - this.jeu.z); if (!s.absent && d < max) { max = d; b = s; } } return b; }
	proches() {
		const { icone } = this.J.nourriture, l = this.vivres < this.place ? this.pres.map((n) => ({ p: n.buisson, d: 11, nom: `${icone} Remplir le sac`, faire: () => { this.vivres = this.place; this.p.sons.jouer("ramasse"); } })) : [];
		const offrir = (quoi, point, faire) => l.push({ d: 1, avant: 1, nom: `${icone} Nourrir : ${quoi}`, faire: () => this.lancer(point, faire), p: [this.jeu.x, this.jeu.y + 3, this.jeu.z] });
		if (this.chez() < 30) {
			let k = -1, m = 40; for (const [i, b] of this.e.betes.entries()) { const d = this.p.loin(this.J.enclos.socles[i]); if (b.n < this.J.niveaux && d < m) { m = d; k = i; } }
			if (k >= 0) offrir(`${this.nom(this.e.betes[k])} (niveau ${this.e.betes[k].n})`, this.J.enclos.socles[k], () => this.grandir(k));
			return l;
		}
		const b = this.suit ? null : this.proche(40); if (b) offrir(this.nom(b), [b.g.x, b.g.y, b.g.z], () => this.donner(b));
		return l;
	}
	lancer(point, faire) {
		const { p, jeu } = this; if (this.cadence > 0) return; if (this.vivres < 1) return p.noter("🎒 Sac vide : cueille au buisson du pré, ou rentre", "mal");
		this.cadence = 0.35; this.vivres--; p.sons.jouer("ramasse"); p.signaler("repas");
		p.gerbes.jaillir((jeu.x + point[0]) / 2, jeu.y + 7, (jeu.z + point[2]) / 2, this.J.nourriture.couleur, 5, 2); p.gerbes.jaillir(point[0], point[1] + 3, point[2], this.J.nourriture.couleur, 12, 4); faire();
	}
	donner(b) {
		b.donne += this.force; b.calme = 0; const faim = this.J.rangs[b.rang - 1].faim; if (b.donne < faim) return;
		b.absent = 20; b.g.groupe.visible = false; const r = this.p.reserve(`petit${b.rang}`), o = this.jeu.vie.creer({ ...r, e: r.e * (b.m === "geant" ? 1.35 : 1) }); o.poser(b.g.x, b.g.y, b.g.z); o.avant.set(b.g.x, b.g.y, b.g.z); this.p.figurants.push(o);
		this.suit = { r: b.rang, m: b.m, o, reste: this.J.rangs[b.rang - 1].route, patience: 12 }; this.p.descendre(); this.p.sons.jouer("niveau"); this.p.noter(`💛 ${this.nom(this.suit)} te suit ! Ramène-le chez toi`, "rare");
	}
	rompre() { if (!this.suit) return; const { o } = this.suit; this.p.retirer(o); this.p.figurants.splice(this.p.figurants.indexOf(o), 1); this.suit = null; }
	grandir(k) {
		const b = this.e.betes[k], n = b.n; b.x += this.force; while (b.n < this.J.niveaux && b.x >= repas(this.J, b.r, b.n)) b.x -= repas(this.J, b.r, b.n++);
		if (b.n === n) return; this.p.sons.jouer("eclot"); this.dessiner(); if (n < this.J.montable && b.n >= this.J.montable) this.p.noter(`🐾 ${this.nom(b)} est assez grand pour te porter !`, "rare"); if (b.n === this.J.niveaux) { this.p.noter(`${this.nom(b)} est géant !`, "rare"); this.p.signaler("grand"); }
	}
	rentrer() {
		const { r, m } = this.suit, b = { r, m, n: 1, x: 0 }, L = this.e.betes, cle = `${r}-${m}`; this.rompre(); this.p.sons.jouer("niveau"); this.p.signaler("apprivoise"); if (!this.e.index.some((c) => c[0] === `${r}`)) this.p.signaler("espece");
		if (!this.e.index.includes(cle)) { this.e.index.push(cle); this.p.noter(`📖 Collection : ${this.nom(b)} +${this.p.gagner(this.valeur(b) * 15, true)}`, m ? "rare" : "bien"); } else this.p.noter(`🏡 ${this.nom(b)} est chez toi !`);
		if (L.length < this.J.enclos.socles.length) L.push(b); else { const k = L.reduce((a, x, i) => (this.valeur(x) < this.valeur(L[a]) ? i : a), 0), part = this.valeur(b) > this.valeur(L[k]) ? L.splice(k, 1, b)[0] : b; this.p.noter(`Refuge plein : ${this.nom(part)} est adopté +${this.p.gagner(this.valeur(part) * 25, true)}`); }
		this.dessiner();
	}
	dessiner() { // les animaux du refuge, à leur taille
		for (const x of this.vus ?? []) { this.p.retirer(x); this.p.figurants.splice(this.p.figurants.indexOf(x), 1); }
		this.vus = this.e.betes.map((b, k) => { const g = (1 + this.J.croissance * (b.n - 1)) * (b.m === "geant" ? 1.35 : 1), r = this.p.reserve(`petit${b.r}`), x = this.jeu.vie.creer({ ...r, e: r.e * g, haut: r.haut * g }), s = this.J.enclos.socles[k], c = this.J.enclos.centre; x.poser(s[0], s[1] + 0.35, s[2]); x.avant.set(s[0], s[1], s[2]); x.cap = Math.atan2(s[0] - c[0], s[2] - c[2]); this.p.figurants.push(x); return x; });
	}
	avancer(dt) {
		const { p, jeu } = this; this.cadence -= dt;
		for (const b of this.sauvages) {
			if (b.absent) { b.absent -= dt; if (b.absent > 0) { b.g.groupe.visible = false; continue; } Object.assign(b, { absent: 0, donne: 0, calme: 9, m: Math.random() < 0.02 ? "dore" : mutation(this.J, Math.random()) }); }
			if (Math.hypot(b.lieu.x - jeu.x, b.lieu.z - jeu.z) > 320) continue;
			b.calme += dt; b.attente -= dt; const loin = Math.hypot(b.g.x - jeu.x, b.g.z - jeu.z);
			if (b.calme < 8) { if (loin > 9) this.suivre(b.g, [jeu.x, jeu.y, jeu.z], Math.min(loin - 9, 9 * dt)); continue; }
			b.donne = Math.max(0, b.donne - this.J.rangs[b.rang - 1].faim * 0.12 * dt);
			if (Math.hypot(b.g.x - b.but[0], b.g.z - b.but[2]) > 1) this.suivre(b.g, b.but, 4.5 * dt);
			else if (b.attente <= 0) { const a = alea(0, 6.28), d = b.lieu.r * alea(0.15, 0.62); b.but = [b.lieu.x + Math.cos(a) * d, 0, b.lieu.z + Math.sin(a) * d]; b.attente = alea(4, 9); }
		}
		if (this.chez() < 30) this.vivres = Math.min(this.place, this.vivres + (this.place * dt) / 2);
		const s = this.suit;
		if (s) {
			const loin = Math.hypot(s.o.x - jeu.x, s.o.z - jeu.z), v = Math.max(22, p.vitesse(1) * 1.2);
			if (loin > 90) s.o.poser(jeu.x + 9, jeu.y, jeu.z); else if (loin > 9) this.suivre(s.o, [jeu.x, jeu.y, jeu.z], Math.min(loin - 9, v * dt));
			s.reste -= dt; if (this.vivres >= 1) { s.patience = 12; if (s.reste <= 0) { s.reste = this.J.rangs[s.r - 1].route; this.vivres--; } } else s.patience -= dt;
			if (s.patience <= 0) { this.rompre(); p.noter("Il avait trop faim, il est reparti. Agrandis ton sac 🎒", "mal"); } else if (this.chez() < 24) this.rentrer();
		}
		const b = s ? null : this.proche(40), faim = b && this.J.rangs[b.rang - 1].faim; p.jauge(b?.donne > 0 ? b.donne / faim : null);
		this.seconde += dt; if (this.seconde >= 1) { this.seconde -= 1; const r = this.revenu(); if (r >= 1) p.gagner(r, true); }
	}
	objectif() {
		const { e, J } = this; if (this.suit) return { texte: "Ramène-le chez toi 🏡 Il mange en route", p: J.enclos.centre, urgent: true };
		const c = this.conseil(); if (c && e.betes.length) return c;
		const n = [...this.pres].reverse().find((x) => J.rangs[x.rang - 1].faim / this.force <= 12) ?? this.pres[0], neuf = !e.index.some((x) => x[0] === `${n.rang}`), k = e.betes.findIndex((b) => b.n < J.montable);
		if (k >= 0 && !neuf) return { texte: `Nourris tes animaux, ils grandissent ${J.nourriture.icone}`, p: J.enclos.socles[k] };
		return { texte: `Apprivoise un animal : ${n.lieu.nom}`, p: [n.lieu.x, n.lieu.y, n.lieu.z] };
	}
	sac() { return [`${this.J.nourriture.icone} Sac : ${Math.floor(this.vivres)} sur ${this.place}`, `Revenu : ${nombre(this.revenu())} par seconde`, ...this.e.betes.map((b) => `🐾 ${this.nom(b)} : niveau ${b.n}, ${nombre(this.valeur(b))} par seconde`)]; }
}

// ---------------------------------------------------------------- mine et forge
class Mine extends Mode {
	static CLE = "pioche";
	static DEFIS = [["Ramasse dix minerais", "minerai", 10], ["Forge ta première pièce", "forge", 1], ["Réussis cinq coups critiques", "critique", 5], ["Forge une pièce raffinée ou mieux", "belle", 1], ["Gagne 500 pièces d'or au marché", "vente", 500], ["Améliore trois fois", "achat", 3]];
	constructor(p) {
		super(p); this.e.sac ??= {}; this.e.objets ??= []; this.cadence = 0; this.dernier = -9; this.coup = 0;
		this.filons = this.J.filons.map((f) => ({ ...f, max: this.J.minerais[f.rang - 1].durete, pv: this.J.minerais[f.rang - 1].durete, vide: 0 }));
		const g = this.pic = new THREE.Group(), manche = p.forme(new THREE.CylinderGeometry(0.12, 0.14, 3.6, 7), [122, 84, 50]), acier = [150, 156, 166], fer = p.forme(new THREE.BoxGeometry(0.34, 0.5, 0.7), acier); fer.position.y = 1.7; g.add(manche, fer); for (const s of [1, -1]) { const c = new THREE.ConeGeometry(0.24, 1.5, 6); c.rotateX(s * 1.85); const o = p.forme(c, acier); o.position.set(0, 1.52, s * 0.95); g.add(o); } g.visible = false; p.monde.scene.add(g);
	}
	get charge() { return Object.values(this.e.sac).reduce((a, b) => a + b, 0); }
	get place() { return 12 + 5 * this.p.niveau("sac"); }
	proches() {
		const l = [{ p: this.J.enclume, d: 10, nom: "🔨 Forger (3 minerais)", faire: () => this.forger(), si: () => this.trois() }, { p: this.J.marchand, d: 14, nom: "💰 Tout vendre", faire: () => this.vendre(), si: () => this.charge + this.e.objets.length > 0 }];
		let f = null, m = 12; for (const x of this.filons) if (!x.vide) { const d = this.p.loin(x.p); if (d < m) { m = d; f = x; } }
		if (f) l.push({ p: f.p, d: 12, avant: 2, nom: `⛏️ Piocher : ${this.J.minerais[f.rang - 1].nom.toLowerCase()}`, faire: () => this.piocher(f), repete: 0.42 });
		if (!f) this.p.jauge(null);
		return l;
	}
	trois() { for (let r = this.J.minerais.length; r; r--) if ((this.e.sac[r] ?? 0) >= 3) return r; return 0; }
	piocher(f) {
		const { p } = this, voulu = this.J.pioche[f.rang - 1], M = this.J.minerais[f.rang - 1];
		if (f.vide || this.coup > 0.08) return;
		if (p.niveau("pioche") < voulu) return p.noter(`⛏️ Trop dur ! Il faut une pioche de niveau ${voulu}`, "mal");
		if (this.charge >= this.place) return p.noter("🎒 Sac plein ! Va à la forge", "mal");
		p.descendre(); this.coup = 0.36; this.cadence = p.temps - this.dernier < this.J.rythme ? this.cadence + 1 : 1; this.dernier = p.temps;
		const fort = this.cadence % 5 === 0; f.pv -= 1.45 ** p.niveau("pioche") * (fort ? 3 : 1);
		this.jeu.moi.cap = Math.atan2(this.jeu.x - f.p[0], this.jeu.z - f.p[2]);
		p.sons.jouer(fort ? "critique" : "pioche"); p.gerbes.jaillir(f.p[0], f.p[1] + 1, f.p[2], M.couleur, fort ? 26 : 8, fort ? 12 : 7); p.jauge(f.pv / f.max);
		if (fort) { p.signaler("critique"); p.noter("💥 Coup critique !", "rare"); }
		if (f.pv > 0) return;
		const n = Math.random() < 0.15 && this.charge + 2 <= this.place ? 2 : 1; this.e.sac[f.rang] = (this.e.sac[f.rang] ?? 0) + n;
		f.vide = 7; this.jeu.monde.cacher(f.pose, true); this.jeu.sale = true; p.jauge(null); p.sons.jouer("casse"); p.noter(`${M.icone} ${M.nom} +${n}`); p.signaler("minerai", n);
	}
	forger() {
		const r = this.trois(), { p } = this; if (!r) return p.noter("Il faut 3 minerais identiques", "mal");
		this.e.sac[r] -= 3; const q = qualite(this.J, p.niveau("forge"), Math.random()), o = au(this.J.objets)[0], v = piece(this.J, r, q), Q = this.J.qualites[q - 1];
		this.e.objets.push({ nom: `${o} en ${this.J.minerais[r - 1].nom.toLowerCase()}, qualité ${Q.nom}`, v, r, q }); p.sons.jouer("enclume"); p.gerbes.jaillir(this.J.enclume[0], this.J.enclume[1] + 1.5, this.J.enclume[2], [255, 190, 80], 36, 12);
		p.noter(`🔨 ${o} ${Q.nom} : ${nombre(v)} 💰`, q >= 3 ? "rare" : "bien"); p.signaler("forge"); if (q >= 3) p.signaler("belle"); if (q >= 4) p.signaler("chef");
	}
	commander(dt) { // un habitant demande quelques pièces, et les paie mieux que le marchand
		if (this.e.commande) return; this.attente = (this.attente ?? 45) - dt; if (this.attente > 0) return; this.attente = 45;
		const fond = Math.max(1, this.J.pioche.filter((v) => this.p.niveau("pioche") >= v).length), v = Math.random(); this.e.commande = { r: Math.max(1, fond - (Math.random() < 0.4 ? 1 : 0)), q: v < 0.6 ? 1 : v < 0.92 ? 2 : 3, n: 2 + Math.floor(Math.random() * 3), fait: 0, valeur: 0, qui: au(["La boulangère", "Le garde", "La fermière", "Le charpentier", "La capitaine", "L'aubergiste"]) }; this.p.noter(`📋 ${this.texteCommande()}`, "rare");
	}
	texteCommande() { const c = this.e.commande; return `${c.qui} veut ${c.n} pièces en ${this.J.minerais[c.r - 1].nom.toLowerCase()}, qualité ${this.J.qualites[c.q - 1].nom} ou mieux : ${c.fait}/${c.n}`; }
	livrer() {
		const c = this.e.commande; if (!c) return; let n = 0; this.e.objets = this.e.objets.filter((o) => { if (c.fait >= c.n || o.r !== c.r || !(o.q >= c.q)) return true; c.fait++; n++; c.valeur += o.v; return false; }); if (!n) return;
		if (c.fait < c.n) return this.p.noter(`📋 Commande : ${c.fait}/${c.n}`); this.e.commande = null; this.p.noter(`📋 ${c.qui} te remercie ! +${nombre(this.p.gagner(c.valeur * 2.5))}`, "rare"); this.p.signaler("commande");
	}
	vendre() {
		this.livrer(); if (!this.charge && !this.e.objets.length) return this.p.sauver();
		let t = this.e.objets.reduce((s, o) => s + o.v, 0); for (const [r, n] of Object.entries(this.e.sac)) t += this.J.minerais[r - 1].valeur * n;
		this.e.objets = []; this.e.sac = {}; const g = this.p.gagner(t); this.p.noter(`💰 Vendu ! +${nombre(g)}`, "rare"); this.p.signaler("vente", g);
	}
	avancer(dt) {
		this.commander(dt); for (const f of this.filons) if (f.vide) { f.vide -= dt; if (f.vide <= 0) { f.vide = 0; f.pv = f.max; this.jeu.monde.cacher(f.pose, false); this.jeu.sale = true; } }
		this.coup = Math.max(0, this.coup - dt); const on = this.p.temps - this.dernier < 1.6, m = this.jeu.moi, k = Math.sin((this.coup / 0.36) * Math.PI);
		this.pic.visible = on && m.groupe.visible; m.tenir = on ? [1.1 + k * 1.3, null] : null;
		if (on) { this.pic.position.set(this.jeu.x + Math.cos(m.cap) * 0.9 - Math.sin(m.cap) * 1.4, this.jeu.y + 3.4 + k * 1.4, this.jeu.z - Math.sin(m.cap) * 0.9 - Math.cos(m.cap) * 1.4); this.pic.rotation.set(-0.9 + k * 1.2, m.cap, 0, "YXZ"); }
	}
	objectif() {
		const { p } = this, plein = this.charge >= this.place;
		if (this.trois() && (plein || p.loin(this.J.enclume) < 60)) return { texte: "Forge trois minerais à l'enclume", p: this.J.enclume };
		if (plein || (this.e.objets.length && !this.trois())) return { texte: "Vends tes pièces au marchand", p: this.J.marchand };
		const c = this.conseil(); if (c) return c;
		const r = this.J.pioche.filter((v) => p.niveau("pioche") >= v).length; let m = null;
		for (const f of this.filons) if (f.rang === r && !f.vide) { const d = p.loin(f.p); if (!m || d < m.d) m = { d, f }; }
		return { texte: `Pioche du ${this.J.minerais[r - 1].nom.toLowerCase()} : ${this.charge}/${this.place} 🎒`, p: m?.f.p };
	}
	sac() { const l = Object.entries(this.e.sac).filter(([, n]) => n).map(([r, n]) => `${this.J.minerais[r - 1].icone} ${this.J.minerais[r - 1].nom} : ${n}`); return [`🎒 ${this.charge} minerais sur ${this.place}`, ...(this.e.commande ? [`📋 ${this.texteCommande()}`] : []), ...l, ...this.e.objets.map((o) => `🔨 ${o.nom} : ${nombre(o.v)} 💰`)]; }
}

// ---------------------------------------------------------------- pêche
class Peche extends Mode {
	static CLE = "canne";
	static DEFIS = [["Attrape ton premier poisson", "poisson", 1], ["Attrape dix poissons", "poisson", 10], ["Réussis cinq prises d'affilée", "serie", 1], ["Attrape un poisson rare ou mieux", "rare", 1], ["Découvre cinq espèces", "espece", 5], ["Améliore trois fois", "achat", 3]];
	constructor(p) {
		super(p); this.e.panier ??= []; this.e.especes ??= []; this.serie = 0;
		this.eaux = p.E.lieux.filter((l) => l.rang);
		const g = this.canne = new THREE.Group(), bois = new THREE.CylinderGeometry(0.05, 0.13, 8, 6); bois.translate(0, 4, 0); g.add(p.forme(bois, [150, 104, 60])); g.visible = false; p.monde.scene.add(g);
		this.bouchon = p.forme(new THREE.SphereGeometry(0.42, 10, 8), [236, 70, 52]); this.bouchon.visible = false;
		this.fil = new THREE.Line(new THREE.BufferGeometry().setAttribute("position", new THREE.BufferAttribute(new Float32Array(6), 3)), new THREE.LineBasicMaterial({ color: 0xe8e8e0 })); this.fil.frustumCulled = false; this.fil.visible = false; p.monde.scene.add(this.fil);
	}
	get place() { return 8 + 4 * this.p.niveau("sac"); }
	get fige() { return !!this.ligne; }
	eauDevant() {
		const J = this.jeu, W = this.p.monde, s = Math.sin(J.moi.cap), c = Math.cos(J.moi.cap); if (J.y > this.J.mer + 40 || this.p.monture) return null;
		for (let d = 34; d >= 10; d -= 6) { const x = J.x - s * d, z = J.z - c * d; if (W.terrain.sol(x, z, 5000, {}).y < this.J.mer - 3 && W.niveauEau(x, z) > -Infinity) return [x, this.J.mer, z]; }
		return null;
	}
	eau(q) { let m = null; for (const l of this.eaux) { const d = Math.hypot(q[0] - l.x, q[2] - l.z); if (!m || d < m.d) m = { d, l }; } return m.l.rang; }
	proches() {
		const l = this.J.marchands.map((q) => ({ p: q, d: 14, nom: "🐚 Vendre les poissons", faire: () => this.vendre(), si: () => this.e.panier.length > 0 }));
		if (this.ligne) return this.ligne.k ? [] : [{ d: 9, nom: "🎣 Remonter la ligne", faire: () => this.ranger() }];
		if (this.eauDevant()) l.push({ d: 9, nom: "🎣 Lancer la ligne", faire: () => this.lancer() });
		return l;
	}
	lancer() {
		const { p } = this, q = this.eauDevant(); if (!q) return;
		if (this.e.panier.length >= this.place) return p.noter("🧺 Panier plein ! Va voir le marchand", "mal");
		const rang = this.eau(q), voulu = this.J.canne[rang - 1]; if (p.niveau("canne") < voulu) return p.noter(`Ces eaux demandent une canne de niveau ${voulu}`, "mal");
		this.ligne = { q, rang, reste: alea(1.8, 5) * (1 - 0.08 * p.niveau("moulinet")), t: 0 }; this.jeu.moi.tenir = [1.15, 0.9]; p.sons.jouer("aile"); setTimeout(() => this.ligne && p.sons.jouer("plouf"), 450);
	}
	ranger() { this.ligne = null; this.presse = null; this.jeu.moi.tenir = null; this.canne.visible = this.bouchon.visible = this.fil.visible = false; document.getElementById("barre").hidden = true; }
	rompre() { if (this.ligne) this.ranger(); }
	mordre() {
		const L = this.ligne; L.k = rarete(this.J, this.p.niveau("canne"), Math.random()); L.f = ferrage(L.k); L.debut = 0; L.zone = 0.2 + Math.random() * (0.75 - L.f.zone);
		const b = document.getElementById("barre"); b.hidden = false; b.firstElementChild.style.left = `${L.zone * 100}%`; b.firstElementChild.style.width = `${L.f.zone * 100}%`;
		this.presse = { nom: "🎣 Tire maintenant !", faire: () => this.ferrer() }; this.p.sons.jouer("touche"); this.p.lent = 0; navigator.vibrate?.(80);
	}
	ferrer(rate) {
		const { p, ligne: L } = this, x = curseur(L.debut, L.f.vitesse), ok = !rate && x >= L.zone && x <= L.zone + L.f.zone; if (!rate && L.debut < 0.2) return;
		this.ranger(); if (!ok) { this.serie = 0; return p.noter("Il s'est échappé…", "mal"); }
		this.serie++; const eau = this.J.eaux[L.rang - 1], R = this.J.raretes[L.k - 1], nom = eau.poissons[L.k - 1][0], v = Math.max(1, Math.floor(eau.valeur * R.fois * alea(0.7, 1.6) * (1 + Math.min(0.5, 0.05 * (this.serie - 1)))));
		const neuf = !this.e.especes.includes(nom), prix = neuf ? v * 2 : v; this.e.panier.push({ nom, v: prix }); p.sons.jouer("plouf"); p.gerbes.jaillir(...L.q, [190, 225, 240], 30, 11);
		p.noter(`🐟 ${nom} (${R.nom.toLowerCase()}) : ${nombre(prix)} 🐚`, L.k >= 3 ? "rare" : "bien"); p.signaler("poisson"); if (neuf) { this.e.especes.push(nom); p.signaler("espece"); } if (L.k >= 3) p.signaler("rare"); if (L.k >= 4) p.signaler("epique"); if (this.serie === 5) p.signaler("serie");
		if (this.saute) p.retirer(this.saute.o); const o = this.jeu.vie.creer(p.reserve(`poisson${L.rang}`)); o.groupe.visible = true; this.saute = { o, t: 0, de: L.q };
	}
	vendre() { const g = this.p.gagner(this.e.panier.reduce((s, x) => s + x.v, 0)); this.e.panier = []; this.p.sauver(); this.p.noter(`🐚 Poissons vendus ! +${nombre(g)}`, "rare"); this.p.signaler("vente", g); }
	avancer(dt) {
		const J = this.jeu, L = this.ligne;
		if (this.saute) { const s = this.saute, k = s.t += dt / 0.9; if (k >= 1) { this.p.retirer(s.o); this.saute = null; } else { s.o.cap = k * 9; s.o.poser(s.de[0] + (J.x - s.de[0]) * k, s.de[1] + (J.y + 3 - s.de[1]) * k + Math.sin(k * Math.PI) * 9 - s.o.haut, s.de[2] + (J.z - s.de[2]) * k); s.o.situer(); s.o.animer(dt, J.vue.position); } }
		if (!L) return; L.t += dt;
		const c = J.moi.cap, vol = Math.min(1, L.t / 0.45), main = [J.x + Math.cos(c) * 0.9 - Math.sin(c) * 1.3, J.y + 3.2, J.z - Math.sin(c) * 0.9 - Math.cos(c) * 1.3], bout = [main[0] - Math.sin(c) * 5.6, main[1] + 5.6, main[2] - Math.cos(c) * 5.6];
		const plonge = L.k ? 0.5 + 0.35 * Math.sin(L.t * 22) : Math.sin(L.t * 2.2) * 0.12, b = [bout[0] + (L.q[0] - bout[0]) * vol, bout[1] + (L.q[1] - plonge - bout[1]) * vol + Math.sin(vol * Math.PI) * 5, bout[2] + (L.q[2] - bout[2]) * vol];
		this.canne.visible = this.bouchon.visible = this.fil.visible = true; this.canne.position.set(...main); this.canne.rotation.set(-0.78 - (L.k ? 0.12 * Math.sin(L.t * 18) : 0), c, 0, "YXZ"); this.bouchon.position.set(...b);
		const a = this.fil.geometry.attributes.position; a.setXYZ(0, ...bout); a.setXYZ(1, ...b); a.needsUpdate = true;
		if (!L.k) { L.reste -= dt; if (L.reste <= 0) this.mordre(); return; }
		L.debut += dt; document.getElementById("barre").lastElementChild.style.left = `${curseur(L.debut, L.f.vitesse) * 100}%`; if (L.debut > L.f.temps) this.ferrer(true);
	}
	objectif() {
		if (this.ligne) return { texte: this.ligne.k ? "Ça mord ! Touche dans le vert" : "Attends que ça morde…", urgent: true };
		const J = this.jeu, m = [...this.J.marchands].sort((a, b) => Math.hypot(a[0] - J.x, a[2] - J.z) - Math.hypot(b[0] - J.x, b[2] - J.z))[0];
		if (this.e.panier.length >= this.place) return { texte: "Panier plein : vends tes poissons", p: m };
		const c = this.conseil(); if (c) return c;
		if (this.eauDevant()) return { texte: `Lance ta ligne : ${this.e.panier.length}/${this.place} 🧺` };
		return Math.hypot(m[0] - J.x, m[2] - J.z) > 160 ? { texte: "Rejoins un ponton pour pêcher", p: m } : { texte: `Tourne-toi vers l'eau pour pêcher : ${this.e.panier.length}/${this.place} 🧺` };
	}
	sac() { return [`🧺 ${this.e.panier.length} poissons sur ${this.place}`, ...this.e.panier.map((x) => `🐟 ${x.nom} : ${nombre(x.v)} 🐚`), `📖 ${this.e.especes.length} espèces sur ${this.J.eaux.length * this.J.raretes.length}`]; }
}

// ---------------------------------------------------------------- nuits en forêt
class Nuits extends Mode {
	static CLE = "hache";
	static DEFIS = [["Ramasse dix bûches", "buche", 10], ["Survis à une nuit", "nuit", 1], ["Retrouve un campeur perdu", "campeur", 1], ["Survis à trois nuits", "nuit", 3], ["Plante une torche", "torche", 1], ["Ouvre deux coffres", "coffre", 2]];
	constructor(p) {
		super(p); Object.assign(this, { phase: "attente", nuit: 1, feu: 70, vie: 100, bois: 0, secourus: 0, torches: [], morsure: 0, record: 0 }); this.e.record ??= 0;
		const tronc = new THREE.CylinderGeometry(0.75, 0.8, 5.4, 10); tronc.rotateZ(Math.PI / 2);
		this.buches = this.J.buches.map(([x, y, z, a]) => { const o = p.forme(tronc, [146, 100, 60], 0.12); y = p.sol(x, z, y + 8); o.position.set(x, y + 0.7, z); o.rotation.y = a; return { p: [x, y + 1, z], o, pris: 0 }; });
		this.coffres = this.J.coffres.map(([x, y, z]) => { const o = p.forme(new THREE.BoxGeometry(3.2, 2.1, 2.2), [150, 96, 46], 0.15), f = p.forme(new THREE.BoxGeometry(3.36, 0.36, 2.36), [236, 190, 84], 0.5); y = p.sol(x, z, y + 8); o.position.set(x, y + 1, z); o.add(f); f.position.y = 0.3; return { p: [x, y + 1, z], o }; });
		this.campeurs = this.J.campeurs.map((c) => { const e = p.jeu.vie.creer(p.reserve(c.cle)), y = p.sol(c.p[0], c.p[2], c.p[1] + 8); e.poser(c.p[0], y, c.p[2]); e.avant.set(e.x, y, e.z); p.figurants.push(e); return { p: [c.p[0], y + 3, c.p[2]], e }; });
		const [x, y, z] = this.J.feu; this.foyer = p.flamme([x, y - 0.6, z], 7);
		this.eclairer();
	}
	paquets = false;
	get rayon() { return this.feu <= 0 ? 0 : 20 + this.feu * 0.5 + (this.bati("Palissade") ? 12 : 0); }
	bati(cle) { const c = this.p.J.aventure.chantiers.find((x) => x.cle === cle); return (this.dons?.[cle] ?? 0) >= c.bois; }
	donner(c) {
		const D = this.dons ??= {}, n = Math.min(this.bois, c.bois - (D[c.cle] ?? 0)); this.bois -= n; D[c.cle] = (D[c.cle] ?? 0) + n; this.p.sons.jouer("bois"); this.p.noter(`${c.icone} ${D[c.cle]}/${c.bois} bûches +${this.p.gagner(n * 3)}`);
		if (this.bati(c.cle)) { this.p.noter(`${c.icone} ${c.nom} : terminé ! ${c.effet}`, "rare"); this.p.sons.jouer("niveau"); this.p.signaler("construction"); }
	}
	get place() { return 4 + 2 * this.p.niveau("sac"); }
	sansMeteo() { return this.phase === "nuit"; }
	chaleur() { return this.feu > 0 ? Math.max(0, 1 - this.p.loin(this.J.feu) / 70) : 0; }
	eclairer() { const [x, y, z] = this.J.feu; this.p.monde.U.foyer.value.set(x, y + 5, z, this.rayon * 1.5); this.foyer.visible = this.feu > 0; this.foyer.taille.value = 3.5 + this.feu * 0.07; }
	proches() {
		const l = [], { p } = this;
		if (this.bois < this.place) for (const b of this.buches) if (!b.pris) l.push({ p: b.p, d: 10, nom: "🌲 Ramasser la bûche", faire: () => this.ramasser(b) });
		if (this.bois) l.push({ p: this.J.feu, d: 16, nom: `🔥 Nourrir le feu (${pluriel(this.bois, "bûche")})`, faire: () => { const n = this.bois; this.feu = Math.min(100, this.feu + n * 9); this.bois = 0; p.sons.jouer("feu"); p.signaler("feu"); p.gagner(n * 2, true); p.gerbes.jaillir(this.J.feu[0], this.J.feu[1] + 2, this.J.feu[2], [255, 170, 60], 40, 13); p.noter(`🔥 Le feu grandit : ${Math.round(this.feu)} %`); } });
		for (const c of this.coffres) if (!c.vide) l.push({ p: c.p, d: 10, nom: "🎁 Ouvrir le coffre", faire: () => { c.vide = true; c.o.visible = false; p.noter(`🎁 Coffre ouvert +${p.gagner(25 + 12 * this.nuit)}`, "rare"); p.gerbes.jaillir(...c.p, [255, 210, 90], 30); p.signaler("coffre"); } });
		for (const c of this.campeurs) if (!c.sauve) l.push({ p: c.p, d: 12, nom: "🙋 Ramener le campeur", faire: () => { c.sauve = true; const a = 1 + this.secourus++ * 1.4, [x, y, z] = this.J.feu, X = x + Math.cos(a) * 9, Z = z + Math.sin(a) * 9; c.e.poser(X, p.sol(X, Z, y + 6), Z); c.e.avant.set(X, y, Z); c.e.cap = Math.atan2(X - x, Z - z); p.noter(`🙋 Un campeur retrouve le feu ! +${p.gagner(80)}`, "rare"); p.signaler("campeur"); } });
		if (this.bois) for (const c of p.J.aventure.chantiers) if (!this.bati(c.cle)) l.push({ p: c.p, d: 11, avant: 2, nom: `${c.icone} ${c.nom} : donner mes bûches (${this.dons?.[c.cle] ?? 0}/${c.bois})`, faire: () => this.donner(c) });
		const T = this.J.torche; if (this.phase === "nuit" && this.bois >= T.bois && this.torches.length < T.parJoueur && p.loin(this.J.feu) > this.rayon + 10) l.push({ d: 30, nom: `🔦 Planter une torche (${T.bois} bûches)`, faire: () => this.planter() });
		return l;
	}
	ramasser(b) {
		const { p } = this; if (this.phase === "attente") this.commencer();
		const n = Math.min(this.place - this.bois, 1 + p.niveau("hache")); this.bois += n; b.pris = 28; b.o.visible = false; p.sons.jouer("bois"); p.sons.jouer("ramasse"); p.gerbes.jaillir(...b.p, [150, 110, 70], 12, 6); p.noter(`🌲 ${pluriel(this.bois, "bûche")} sur ${this.place}`); p.signaler("buche", n);
	}
	planter() { const { p, jeu } = this, T = this.J.torche; this.bois -= T.bois; const o = jeu.vie.creer(p.reserve("torche")); o.groupe.visible = true; o.poser(jeu.x, jeu.y, jeu.z); o.situer(); this.torches.push({ o, f: p.flamme([jeu.x, jeu.y + 4, jeu.z], 2.4), q: [jeu.x, jeu.y, jeu.z], reste: T.duree }); p.sons.jouer("feu"); p.noter("🔦 La torche éloigne la Bête"); p.signaler("torche"); }
	commencer() { this.phase = "jour"; this.reste = this.J.jour; this.p.noter(`☀️ Le jour se lève : ${this.J.jour} secondes avant la nuit`, "rare"); this.p.fondu(() => this.jeu.changerNuit(false)); }
	tomber() {
		const { p } = this; this.phase = "nuit"; this.reste = this.J.nuit; this.present = true; this.genre = genreDeNuit(this.nuit); p.noter(this.J.nuits[this.genre].fr.replace("{n}", this.nuit), "rare"); p.sons.jouer("cri");
		p.fondu(() => this.jeu.changerNuit(true)); if (this.J.nuits[this.genre].meteo) p.meteo.changer(this.J.nuits[this.genre].meteo);
		const a = alea(0, 6.28), [x, , z] = this.J.feu; this.bete = this.jeu.vie.creer(p.reserve("bete")); this.bete.poser(x + Math.cos(a) * 320, 0, z + Math.sin(a) * 320); p.figurants.push(this.bete);
	}
	lever() {
		const { p } = this, prime = this.J.nuits[this.genre].prime; this.chasser();
		if (this.present && this.feu > 0) { this.e.record = Math.max(this.e.record, this.nuit); p.noter(`🌅 Nuit ${this.nuit} survécue ! +${p.gagner((25 + 15 * this.nuit) * prime)}`, "rare"); p.sons.jouer("niveau"); p.signaler("nuit"); } else p.noter("🌅 Le jour se lève. Tu feras mieux la nuit prochaine", "bien");
		if (this.J.nuits[this.genre].meteo) p.meteo.changer("clair"); this.nuit++; this.phase = "jour"; this.reste = this.J.jour; if (this.feu <= 0) this.feu = 30; p.fondu(() => this.jeu.changerNuit(false));
	}
	chasser() { if (this.bete) { this.p.retirer(this.bete); this.p.figurants.splice(this.p.figurants.indexOf(this.bete), 1); this.bete = null; } }
	rompre() { this.bois = 0; }
	avancer(dt) {
		const { p, jeu } = this;
		for (const b of this.buches) { if (b.pris) { b.pris -= dt; if (b.pris <= 0) { b.pris = 0; b.o.visible = true; } } else b.o.visible = Math.hypot(b.p[0] - jeu.x, b.p[2] - jeu.z) < 330; }
		if (this.phase === "attente") return;
		this.reste -= dt; this.vie = Math.min(100, this.vie + dt); this.feu = Math.max(0, this.feu - (100 / ((this.J.jour + this.J.nuit) * 0.85)) * this.J.reglage.feu * (this.bati("Abri") ? 0.75 : 1) * (1 - 0.12 * this.secourus) * dt); this.eclairer();
		for (const t of [...this.torches]) { t.reste -= dt; if (t.reste <= 0) { p.retirer(t.o); t.f.removeFromParent(); this.torches.splice(this.torches.indexOf(t), 1); } }
		if (this.bete) {
			const B = this.bete, [fx, , fz] = this.J.feu, s = this.rayon, dehors = Math.hypot(jeu.x - fx, jeu.z - fz) > s && !this.torches.some((t) => Math.hypot(jeu.x - t.q[0], jeu.z - t.q[2]) < this.J.torche.rayon), d = Math.hypot(jeu.x - B.x, jeu.z - B.z); let v = 12, but;
			if (dehors) { v = Math.min(29, 15 + 0.8 * this.nuit) * (d < 50 ? 1 - 0.08 * p.niveau("lampe") : 1); but = [jeu.x, 0, jeu.z]; } else { const a = p.temps * 0.12; but = [fx + Math.cos(a) * (s + 26), 0, fz + Math.sin(a) * (s + 26)]; }
			v *= this.J.nuits[this.genre].bete * this.J.reglage.bete * (this.bati("Tour") ? 0.88 : 1); if (d > 6 || !dehors) this.suivre(B, but, v * dt);
			for (const [x, z, r] of [[fx, fz, s + 4], ...this.torches.map((t) => [t.q[0], t.q[2], this.J.torche.rayon + 1])]) { const a = B.x - x, b = B.z - z, n = Math.hypot(a, b); if (n < r) B.poser(x + (a / (n || 1)) * r, B.y, z + (b / (n || 1)) * r); }
			this.pres = dehors && d < 70; this.morsure -= dt;
			if (dehors && d < 9 && this.morsure <= 0) { this.morsure = 1.2; this.vie -= 34 * this.J.reglage.morsure; p.sons.jouer("mal"); p.gerbes.jaillir(jeu.x, jeu.y + 3, jeu.z, [250, 246, 225], 16); navigator.vibrate?.(120); if (this.vie <= 0) this.tomberA(); else p.noter("La Bête t'a mordu ! Cours vers la lumière", "mal"); }
			this.cri = (this.cri ?? 4) - dt; if (this.cri <= 0) { this.cri = alea(9, 18); if (d < 200) p.sons.jouer("cri"); }
		}
		if (this.reste <= 0) { if (this.phase === "jour") this.tomber(); else this.lever(); }
	}
	tomberA() { this.vie = 100; this.bois = 0; this.present = false; const [x, y, z] = this.J.feu; this.p.descendre(); this.p.fondu(() => this.jeu.aller(x + 8, z + 8, y + 3, this.jeu.lacet)); this.p.noter("La Bête t'a eu. Tu te réveilles près du feu, sans tes bûches", "mal"); }
	moment(nuit) { if (this.phase === "attente") return false; if (nuit !== (this.phase === "nuit")) this.reste = 0; return true; } // réglage « Moment »
	objectif() {
		if (this.phase === "attente") { let m = null; for (const b of this.buches) if (!b.pris) { const d = this.p.loin(b.p); if (!m || d < m.d) m = { d, b }; } return { texte: "Ramasse une bûche pour commencer", p: m.b.p }; }
		const etat = `❤️${Math.ceil(this.vie)} 🔥${Math.round(this.feu)} % ${this.phase === "nuit" ? "🌙" : "☀️"}${Math.ceil(Math.max(0, this.reste))} s ·`, feu = [this.J.feu[0], this.J.feu[1], this.J.feu[2]];
		if (this.pres) return { texte: `${etat} La Bête ! Va vers la lumière`, p: feu, urgent: true };
		if (this.bois >= this.place || (this.bois && this.feu < 30)) return { texte: `${etat} Apporte ton bois au feu`, p: feu, urgent: true };
		if (this.phase === "nuit") return { texte: `${etat} Reste près du feu`, p: feu, urgent: true };
		let m = null; for (const b of this.buches) if (!b.pris) { const d = this.p.loin(b.p); if (!m || d < m.d) m = { d, b }; }
		return { texte: `${etat} Du bois : ${this.bois}/${this.place}`, p: m?.b.p };
	}
	sac() { return [`🌲 ${pluriel(this.bois, "bûche")} sur ${this.place}`, `🙋 ${this.secourus} campeurs retrouvés sur ${this.campeurs.length}`, `🌙 Record : ${pluriel(this.e.record, "nuit")}`]; }
}

// ---------------------------------------------------------------- vie en ville
class Ville extends Mode {
	static CLE = "metier";
	static DEFIS = [["Choisis une maison", "maison", 1], ["Trouve un métier", "metier", 1], ["Finis trois missions", "mission", 3], ["Gagne un pourboire", "vif", 1], ["Prends ta voiture", "monture", 1], ["Essaie trois métiers", "metiers", 3]];
	constructor(p) { super(p); this.e.essayes ??= []; this.pause = 5; this.salaire = 60; this.serie = 0; }
	get metier() { return this.J.metiers.find((m) => m.cle === this.e.metier); }
	get fois() { return 1 + 0.25 * this.p.niveau("metier"); }
	proches() {
		const l = [], { p } = this;
		for (const b of this.J.bureaux) { const m = this.J.metiers.find((x) => x.cle === b.service); if (m && m.cle !== this.e.metier) l.push({ p: b.p, d: 14, nom: `${m.icone} Devenir ${m.nom.toLowerCase()}`, faire: () => this.embaucher(m) }); else if (b.service === "mairie") l.push({ p: b.p, d: 14, nom: "🏛️ Prime d'habitant", faire: () => { this.prime = p.temps + 600; p.noter(`🏛️ Prime d'habitant +${p.gagner(60 * this.fois)}`); }, si: () => p.temps > (this.prime ?? 0) }); }
		if (!this.e.maison) this.J.maisons.forEach((q, k) => l.push({ p: q, d: 11, nom: `🏠 Prendre la maison ${k + 1}`, faire: () => { this.e.maison = k + 1; p.sons.jouer("niveau"); p.noter("🏠 Tu as les clés de ta maison !", "rare"); p.signaler("maison"); } }));
		return l;
	}
	embaucher(m) { this.finir(); this.e.metier = m.cle; this.pause = 5; this.salaire = 60; this.serie = 0; this.p.sons.jouer("niveau"); this.p.noter(`${m.icone} Te voilà ${m.nom.toLowerCase()} ! Première mission dans 5 s`, "rare"); this.p.signaler("metier"); if (!this.e.essayes.includes(m.cle)) { this.e.essayes.push(m.cle); this.p.signaler("metiers"); } }
	finir() { const m = this.mission; if (!m) return; if (m.o) { this.p.retirer(m.o); this.p.figurants.splice(this.p.figurants.indexOf(m.o), 1); } for (const f of m.f ?? []) f.removeFromParent(); this.mission = null; this.p.jauge(null); }
	donner(suite) {
		const { p, jeu } = this, t = suite ?? this.J.missions[this.e.metier], vieux = this.mission, m = { t, reste: t.duree, suites: suite ? vieux.suites - 1 : t.suite ? t.suite.fois ?? 1 : 0 };
		this.finir();
		if (t.chez) { let k; for (let n = 0; n < 20; n++) { k = Math.floor(Math.random() * this.J.maisons.length); if (k + 1 !== this.e.maison && p.loin(this.J.maisons[k]) > 40) break; } m.q = this.J.maisons[k]; if (t.feu) { const [x, y, z] = m.q; m.f = [p.flamme([x, y - 2, z], 12), p.flamme([x, p.sol(x, z) - 1.5, z], 15)]; } }
		else { const x = -390 + 156 * Math.floor(Math.random() * 6) + 17, z = alea(-360, 360), y = p.sol(x, z, 40), o = jeu.vie.creer(p.reserve(this.e.metier === "police" ? "voleur" : "passant")); o.poser(x, y, z); o.avant.set(x, y, z); p.figurants.push(o); m.q = [x, y + 2, z]; m.o = o; }
		m.trajet = Math.hypot(m.q[0] - jeu.x, m.q[2] - jeu.z) + (suite ? vieux.trajet : 0); m.debut = suite ? vieux.debut : p.temps; this.mission = m; p.noter(t.fr, "rare"); p.sons.jouer("parle");
	}
	avancer(dt) {
		const { p } = this; if (!this.e.metier) return;
		this.salaire -= dt; if (this.salaire <= 0) { this.salaire = 60; p.noter(`💵 Salaire +${p.gagner(this.metier.salaire * this.fois)}`); }
		const m = this.mission; if (!m) { this.pause -= dt; if (this.pause <= 0) this.donner(); return; }
		const pres = Math.hypot(m.q[0] - this.jeu.x, m.q[2] - this.jeu.z) < 14; if (!pres) { p.jauge(null); return; }
		m.reste -= dt; if (m.t.duree > 0.8) p.jauge(1 - m.reste / m.t.duree);
		if (m.f) { for (const f of m.f) f.taille.value = 13 * Math.max(0.1, m.reste / m.t.duree); if (Math.random() < dt * 14) p.gerbes.jaillir(m.q[0] + alea(-3, 3), m.q[1] + 4, m.q[2] + alea(-3, 3), [170, 215, 245], 6, 6); }
		if (m.reste > 0) return;
		if (m.suites > 0) return this.donner(this.J.missions[this.e.metier].suite);
		const t = this.J.missions[this.e.metier], vif = p.temps - m.debut <= tempsVif(this.J, this.e.metier, m.trajet); this.finir(); this.pause = 5; this.serie++;
		const g = p.gagner((t.gain + Math.min(700, m.trajet) * 0.05) * this.fois * (1 + Math.min(0.4, 0.04 * (this.serie - 1))) * (vif ? 1.25 : 1)); p.noter(`✅ ${t.finFr} +${g}${vif ? " · pourboire 💨" : ""}${this.serie >= 3 ? ` · série ${this.serie}` : ""}`, "rare"); p.signaler("mission"); if (vif) p.signaler("vif");
	}
	objectif() {
		const { p } = this; if (this.mission) return { texte: this.mission.t.fr, p: this.mission.q, urgent: true };
		if (!this.e.maison) { const q = this.J.maisons.reduce((a, b) => (p.loin(b) < p.loin(a) ? b : a)); return { texte: "Choisis une maison 🏠", p: q }; }
		if (!this.e.metier) { const b = this.J.bureaux.filter((x) => this.J.metiers.some((m) => m.cle === x.service)).reduce((a, c) => (p.loin(c.p) < p.loin(a.p) ? c : a)); return { texte: "Trouve un métier autour de la place 💼", p: b.p }; }
		return this.conseil() ?? { texte: "Une mission arrive… profite de la ville 🌴" };
	}
	sac() { return [this.metier ? `${this.metier.icone} Métier : ${this.metier.nom.toLowerCase()}` : "Pas encore de métier", this.e.maison ? `🏠 Maison ${this.e.maison}` : "Pas encore de maison", `✅ ${this.e.n.mission ?? 0} missions finies`]; }
}

// ---------------------------------------------------------------- jardin
const EAU = [150, 210, 250], EMOIS = { geante: [120, 220, 110], perlee: [150, 220, 255], lunaire: [190, 190, 255], brumeuse: [214, 220, 226], givree: [196, 236, 255], doree: [255, 205, 70], foudre: [255, 240, 90] };
class Jardin extends Mode {
	static CLE = "terrain";
	static DEFIS = [["Sème quatre graines", "semis", 4], ["Récolte dix plantes", "recolte", 10], ["Récolte une plante mutée", "mutation", 1], ["Trouve les graines d'une serre", "graine", 1], ["Trouve les quatre serres", "graine", 4], ["Améliore trois fois", "achat", 3]];
	constructor(p) {
		super(p); const { e } = this; e.semis ??= {}; e.recoltes ??= []; e.graines ??= [1]; e.index ??= []; this.seconde = 0; this.saison = 0; this.vus = {};
		const mures = Object.values(e.semis).filter((s) => s.f <= Date.now()).length; if (mures) p.noter(`🌻 Pendant ton absence, ${pluriel(mures, "plante")} ${mures > 1 ? "ont" : "a"} mûri !`, "rare");
		for (const k of this.J.carres.keys()) this.dessiner(k);
	}
	get ouverts() { return this.J.ouverts + this.p.niveau("terrain"); }
	get place() { return 10 + 5 * this.p.niveau("sac"); }
	culture(c) { return this.J.cultures[c - 1]; }
	valeur(o) { return recolte(this.J, o.c, this.p.niveau("engrais"), this.e.index.length, o.m); }
	nom(o) { const m = this.J.mutations.find((x) => x.cle === o.m); return `${m ? `${m.icone} ` : ""}${this.culture(o.c).nom}${m ? ` ${m.nom.toLowerCase()}` : ""}`; }
	etape(s) { return etape(this.J, (s.f - s.d) / 1000, (Date.now() - s.d) / 1000); }
	// La graine choisie dans « Ma partie », ou la plus intéressante que l'on connaît et que l'on peut payer.
	graine() {
		const C = this.J.cultures, voulue = C[(this.e.choix ?? 0) - 1]; if (voulue && voulue.prix <= this.e.bourse) return this.e.choix;
		let mieux = 1, note = 0; for (const [k, c] of C.entries()) { const n = (c.valeur - c.prix) / (c.duree + 20); if (this.e.graines.includes(c.rang) && c.prix <= this.e.bourse && n > note) { mieux = k + 1; note = n; } } return mieux;
	}
	choix() {
		const connues = [...this.J.cultures.entries()].filter(([, c]) => this.e.graines.includes(c.rang)), temps = (s) => (s < 60 ? `${s} s` : s < 3600 ? `${Math.round(s / 60)} min` : `${Math.round(s / 3600)} h`);
		return { titre: "Ma graine", liste: [{ nom: "La plus intéressante", detail: "Choisie pour vous selon votre bourse", pris: !this.e.choix, faire: () => { this.e.choix = 0; } }, ...connues.map(([k, c]) => ({ nom: c.nom, detail: `${c.prix ? `graine ${nombre(c.prix)}` : "graine offerte"} · vaut ${nombre(c.valeur)} · ${temps(c.duree)}`, pris: this.e.choix === k + 1, faire: () => { this.e.choix = k + 1; } }))] };
	}
	dessiner(k) {
		const s = this.e.semis[k], n = s ? this.etape(s) : 0, vu = s ? `${s.c}${n}${s.m}` : ""; if ((this.vus[k]?.vu ?? "") === vu) return;
		if (this.vus[k]) { const { x } = this.vus[k]; this.p.retirer(x); this.p.figurants.splice(this.p.figurants.indexOf(x), 1); delete this.vus[k]; }
		if (!s) return;
		const g = this.J.etapes[n - 1] * (s.m === "geante" ? 1.45 : 1), r = this.p.reserve(`${n < 3 ? "jeune" : "culture"}${s.c}`), x = this.jeu.vie.creer({ ...r, e: r.e * g, haut: r.haut * g }), q = this.J.carres[k];
		x.poser(...q); x.avant.set(...q); x.cap = k * 1.9; this.p.figurants.push(x); this.vus[k] = { x, vu };
	}
	proches() {
		const l = [{ p: this.J.marchand, d: 13, nom: `🧺 Tout vendre (${this.e.recoltes.length})`, faire: () => this.vendre(), si: () => this.e.recoltes.length > 0 }];
		for (const s of this.J.serres) if (!this.e.graines.includes(s.rang)) l.push({ p: s.p, d: 14, nom: "🌰 Prendre des graines", faire: () => this.trouver(s) });
		let k = -1, m = 8; for (const [i, q] of this.J.carres.entries()) if (i < this.ouverts) { const d = this.p.loin(q); if (d < m) { m = d; k = i; } }
		if (k < 0) return l;
		const s = this.e.semis[k], q = this.J.carres[k], geste = (nom, faire) => l.push({ p: q, d: 9, avant: 3, nom, faire });
		if (!s) { const c = this.graine(), C = this.culture(c); geste(`🌱 Semer : ${C.nom.toLowerCase()}${C.prix ? ` (${C.prix})` : ""}`, () => this.semer(k, c)); }
		else if (this.etape(s) === this.J.etapes.length) geste(`🌻 Récolter : ${this.nom(s).toLowerCase()}`, () => this.recolter(k));
		else if (!s.a) geste("💧 Arroser", () => { this.arroser(k); this.p.sons.jouer("plouf"); });
		return l;
	}
	semer(k, c) { const C = this.culture(c), d = Date.now(); if (C.prix > this.e.bourse) return; this.e.bourse -= C.prix; this.e.semis[k] = { c, d, f: d + C.duree * 1000, m: "" }; this.p.sons.jouer("ramasse"); this.p.signaler("semis"); this.p.afficher(); this.dessiner(k); }
	arroser(k) { const s = this.e.semis[k], reste = s.f - Date.now(); if (s.a || reste <= 0) return; s.a = true; s.f = Date.now() + reste * (1 - 0.2 - 0.05 * this.p.niveau("arrosoir")); const [x, y, z] = this.J.carres[k]; this.p.gerbes.jaillir(x, y + 3, z, EAU, 14, 4); }
	recolter(k) {
		const { p, e } = this, s = e.semis[k]; if (e.recoltes.length >= this.place) return p.noter("Panier plein : va vendre au marché", "mal");
		delete e.semis[k]; const o = { c: s.c, m: s.m }, cle = `${o.c}-${o.m}`; e.recoltes.push(o); p.sons.jouer("ramasse"); this.dessiner(k); p.signaler("recolte"); if (o.m) p.signaler("mutation");
		if (!e.index.includes(cle)) { e.index.push(cle); p.noter(`📖 Herbier : ${this.nom(o)} +${p.gagner(this.valeur(o), true)}`, o.m ? "rare" : "bien"); }
		else if (o.m) p.noter(`${this.nom(o)} : vaut ×${this.J.mutations.find((x) => x.cle === o.m).fois} !`, "rare");
	}
	vendre() { const L = this.e.recoltes.splice(0), g = this.p.gagner(L.reduce((s, o) => s + this.valeur(o), 0)); this.p.noter(`🧺 ${pluriel(L.length, "récolte")} : +${nombre(g)}`); this.p.signaler("vente"); }
	trouver(s) { this.e.graines.push(s.rang); this.p.sons.jouer("niveau"); this.p.noter(`🌰 Nouvelles graines : ${this.J.cultures.filter((c) => c.rang === s.rang).map((c) => c.nom.toLowerCase()).join(", ")} !`, "rare"); this.p.signaler("graine"); }
	// Tire une mutation parmi celles que permet `si`, et garde la plus précieuse.
	muter(s, si) { let a = this.J.mutations.find((x) => x.cle === s.m); for (const m of this.J.mutations) if (si(m) && Math.random() * 100 < m.chance && (!a || m.fois > a.fois)) a = m; const neuf = a && a.cle !== s.m; s.m = a?.cle ?? ""; return neuf; }
	avancer(dt) {
		this.seconde += dt; this.saison += dt; if (this.seconde < 1) return; this.seconde = 0;
		const { p } = this, tirage = this.saison >= this.J.saison, ciel = p.meteo.nom, nuit = p.monde.U.nuit.value > 0.5; if (tirage) this.saison = 0;
		for (const [k, s] of Object.entries(this.e.semis)) {
			const mure = s.f <= Date.now(); let neuf = false;
			if (!mure && (ciel === "pluie" || ciel === "orage")) this.arroser(k);
			if (!mure && tirage) neuf = this.muter(s, (m) => m.temps === ciel || (m.temps === "nuit" && nuit));
			if (mure && !s.r) { s.r = true; neuf = this.muter(s, (m) => !m.temps); }
			if (neuf) p.sons.jouer("eclat");
			if (s.m && (neuf || Math.random() < 0.4)) { const [x, y, z] = this.J.carres[k]; p.gerbes.jaillir(x, y + 3, z, EMOIS[s.m] ?? EAU, neuf ? 26 : 5, 3); }
			this.dessiner(k);
		}
	}
	objectif() {
		const { e } = this, S = Object.entries(e.semis), mure = S.find(([, s]) => this.etape(s) === this.J.etapes.length), vide = [...Array(this.ouverts).keys()].find((k) => !e.semis[k]);
		if (e.recoltes.length >= this.place) return { texte: "Panier plein : vends au marché 🧺", p: this.J.marchand };
		if (mure) return { texte: `Récolte ce qui est mûr 🌻`, p: this.J.carres[mure[0]] };
		const c = this.conseil(); if (c) return c;
		if (vide !== undefined) return { texte: "Sème dans un carré vide 🌱", p: this.J.carres[vide] };
		if (e.recoltes.length) return { texte: "Vends ta récolte au marché 🧺", p: this.J.marchand };
		const s = this.J.serres.find((x) => !e.graines.includes(x.rang)), soif = S.find(([, x]) => !x.a); if (soif) return { texte: "Arrose tes plantes 💧", p: this.J.carres[soif[0]] };
		return s ? { texte: `Cherche des graines : ${this.p.E.lieux.find((l) => l.cle === s.lieu).nom} 🌰`, p: s.p } : { texte: "Tout pousse ! Reviens dans un moment 🌱" };
	}
	sac() { const S = Object.values(this.e.semis); return [`🧺 Panier : ${this.e.recoltes.length} sur ${this.place}`, `📖 Herbier : ${pluriel(this.e.index.length, "plante")}`, ...S.map((s) => { const reste = Math.ceil((s.f - Date.now()) / 1000); return reste > 0 ? `🌱 ${this.nom(s)} : ${reste < 90 ? `${reste} s` : `${Math.ceil(reste / 60)} min`}` : `🌻 ${this.nom(s)} : à récolter`; })]; }
}

export const MODES = { refuge: Refuge, jardin: Jardin, exploration: Exploration, oeufs: Oeufs, mine: Mine, peche: Peche, nuits: Nuits, ville: Ville };
