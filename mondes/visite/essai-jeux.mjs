// Joue pour de vrai dans la visite : node mondes/visite/essai-jeux.mjs [monde…]
// Un robot suit la flèche, touche le bouton orange et doit réussir ce que chaque jeu demande.
import { readFile } from "node:fs/promises";
import { finir, nav, ouvrir, surveiller, vrai } from "./serveur.mjs";

const p = await (await nav.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true })).newPage(); surveiller(p);
const voulus = process.argv.slice(2), site = JSON.parse(await readFile("build/visite/site/mondes.json", "utf8"));
// Mondes du site qui ont cette sorte de jeu, ceux de la fabrique compris.
const de = (mode) => site.filter((m) => m.mode === mode && (!voulus.length || voulus.includes(m.nom))).map((m) => m.nom);
// Outils du robot, dans la page : le temps y passe sans dessiner.
const robot = () => {
	const v = visite, P = v.partie; v.fini = true; document.getElementById("aide").hidden = true; localStorage.setItem("visite-aide", "1"); P.meteoFixe = true;
	const dernier = { commande: v.commande };
	globalThis.R = {
		v, P, m: P.mode,
		tour(s, dt = 0.05) { for (let t = 0; t < s; t += dt) { v.marcher(dt); if (P.monture) v.moi.y += P.monture.haut; P.avancer(dt); } },
		immobile() { v.commande = () => [0, 0, 0]; },
		vers(q, pres = 5, max = 120, fin = () => false) { // marche vers un point, en contournant ce qui bloque
			v.commande = () => [0, 1, 1]; let t = 0, cote = 1;
			for (; t < max && Math.hypot(v.x - q[0], v.z - q[2]) > pres && !fin(); t += 0.05) { v.lacet = Math.atan2(v.x - q[0], v.z - q[2]); const x = v.x, z = v.z; this.tour(0.05); if (Math.hypot(v.x - x, v.z - z) < 0.15) { v.lacet += 1.3 * cote; if (v.auSol && Math.random() < 0.3) v.sauter(); const c = v.commande; for (let k = 0; k < 8; k++) this.tour(0.05); v.commande = c; if (Math.random() < 0.3) cote = -cote; } }
			this.immobile(); this.tour(0.2); return t;
		},
		agir(texte) { P.lent = 0; this.tour(0.05); const b = document.getElementById("agir"); if (b.hidden || !b.textContent.includes(texte)) throw new Error(`bouton « ${b.hidden ? "caché" : b.textContent} » au lieu de « ${texte} »`); b.dispatchEvent(new PointerEvent("pointerdown", { bubbles: true })); b.dispatchEvent(new PointerEvent("pointerup", { bubbles: true })); },
		poser(q, d = 6) { v.aller(q[0] + d, q[2], q[1] + 3, 0); v.moi.cap = v.lacet = Math.atan2(v.x - q[0], v.z - q[2]); this.immobile(); this.tour(0.2); },
	};
	R.immobile(); return dernier.x;
};
const jouer = async (nom, quoi, f) => { try { const r = await p.evaluate(f); vrai(`${nom} : ${quoi}`, r === true, JSON.stringify(r)); } catch (e) { vrai(`${nom} : ${quoi}`, false, e.message.split("\n")[0]); } };
// Les messages s'effacent en quatre secondes : on les note tous, même sur une machine lente.
await p.addInitScript(() => addEventListener("DOMContentLoaded", () => new MutationObserver((l) => { globalThis.lus = (globalThis.lus ?? "") + l.flatMap((m) => [...m.addedNodes].map((n) => n.textContent)).join(" "); }).observe(document.getElementById("notes"), { childList: true })));
const entrer = async (nom) => {
	await ouvrir(p, nom); await p.evaluate(robot); await p.evaluate(() => R.P.sons.reveiller());
	await jouer(nom, "un air, sans casser la partie", async () => { const { P, v } = R, S = P.sons; for (let k = 0; k < 50 && !S.pret; k++) await new Promise((f) => setTimeout(f, 100)); if (!S.pret) return "son refusé"; S.air = { quand: S.c.currentTime, k: 0, note: 0 }; S.mesure(v.fiche.nom, false); return S.air.k === 1; });
};

for (const nom of de("oeufs")) {
	await entrer(nom);
	await jouer(nom, "prendre un œuf commun, fuir et le rapporter à pied, sans rien acheter", () => {
		const { P, m, v } = R, n = m.nids[0];
		for (const k of [1, 0, 2]) { // trois essais : un arbre sur la ligne droite suffit à se faire rattraper
			const o = P.E.poses[n.oeufs[k] - 1].c; R.poser(o); R.agir("œuf"); if (!m.porte || !P.but) return "pas d'œuf";
			R.tour(0.1); if (!P.but.urgent) return "objectif non urgent"; R.vers(m.J.enclos.centre, 20, 200, () => !m.porte); if (m.e.dinos.length) break; R.tour(20, 0.1);
		}
		return m.e.dinos.length === 1 || { x: v.x, z: v.z, porte: !!m.porte };
	});
	await jouer(nom, "l'œuf éclot et rapporte des pièces", () => { const { P, m } = R, a = P.e.bourse; R.tour(12, 0.1); return m.e.dinos[0].e && m.revenu() >= 1 && P.e.bourse > a + 5 || [m.e, a]; });
	await jouer(nom, "monter sa bête", () => { const { P, v } = R; P.monter(); R.tour(0.5); const ok = !!P.monture && P.vitesse(1) >= 40 && ["selle", "dos"].includes(v.moi.assis); P.descendre(); return ok; });
	await jouer(nom, "la gardienne rapide rattrape le voleur", () => { const { P, m, v } = R, n = m.nids[4]; R.poser(P.E.poses[n.oeufs[0] - 1].c); R.agir("œuf"); R.vers(m.J.enclos.centre, 20, 40, () => !m.porte); const [x, , z] = m.J.enclos.porte; return !m.porte && m.e.dinos.length === 1 && Math.hypot(v.x - x, v.z - z) < 40; });
	await jouer(nom, "l'œuf perdu repousse et la gardienne rentre", () => { const { m } = R, n = m.nids[4]; R.tour(16, 0.1); return n.pris.every((t) => !t) && Math.hypot(n.g.x - n.repos[0], n.g.z - n.repos[2]) < 2; });
}
for (const nom of de("refuge")) {
	await entrer(nom);
	await jouer(nom, "apprivoiser un animal et le ramener à pied, sans rien acheter", () => {
		const { P, m, v } = R, b = m.sauvages.find((x) => x.rang === 1); b.m = ""; R.poser([b.g.x, b.g.y, b.g.z], 10);
		for (let k = 0; k < 4; k++) { R.agir("Nourrir"); R.tour(0.5); } if (!m.suit || !P.but.urgent || m.vivres !== 8) return [!!m.suit, m.vivres];
		P.monter(); if (P.monture) return "en selle avec un animal qui suit"; R.vers(m.J.enclos.centre, 20, 200, () => !m.suit);
		return m.e.betes.length === 1 && P.e.n.apprivoise === 1 && P.e.bourse > 0 || { x: v.x, z: v.z, suit: !!m.suit, vivres: m.vivres };
	});
	await jouer(nom, "le nourrir chez soi : il grandit et rapporte plus", () => { const { m } = R, a = m.revenu(), e = m.vus[0].e; R.poser(m.J.enclos.socles[0], 6); R.tour(3); for (let k = 0; k < 9; k++) { R.agir("Nourrir"); R.tour(0.5); } return m.e.betes[0].n >= 2 && m.revenu() > a && m.vus[0].e > e || m.e.betes; });
	await jouer(nom, "assez grand, il se monte", () => { const { P, m, v } = R; P.monter(); if (P.monture) return "trop jeune"; m.e.betes[0].n = m.J.montable; P.monter(); R.tour(0.5); const ok = !!P.monture && v.moi.assis === "dos"; P.descendre(); return ok; });
	await jouer(nom, "sans provisions, il repart ; le buisson remplit le sac", () => { const { P, m } = R, b = m.sauvages.find((x) => x.rang === 1 && !x.absent), n = m.e.betes.length; R.poser([b.g.x, b.g.y, b.g.z], 8); P.e.niveaux.recette = 4; R.agir("Nourrir"); if (!m.suit) return "pas suivi"; m.vivres = 0; R.tour(14, 0.1); if (m.suit || m.e.betes.length !== n) return "il est resté"; R.poser(m.pres[0].buisson, 5); m.sauvages.forEach((x) => { x.absent ||= 5; }); R.agir("Remplir"); return m.vivres === m.place; });
}
for (const nom of de("jardin")) {
	await entrer(nom);
	await jouer(nom, "semer quatre graines et les arroser", () => { const { P, m } = R; for (let k = 0; k < 4; k++) { R.poser(m.J.carres[k], 1); R.agir("Semer"); R.agir("Arroser"); } return Object.keys(m.e.semis).length === 4 && m.e.semis[3].a && !m.e.semis[4] && P.e.n.semis === 4 || m.e.semis; });
	await jouer(nom, "une plante mûre se récolte, le panier se vend", () => { const { P, m } = R; for (const s of Object.values(m.e.semis)) { s.d -= 60000; s.f -= 60000; } R.tour(1.2); for (let k = 0; k < 4; k++) { R.poser(m.J.carres[k], 1); R.agir("Récolter"); } if (m.e.recoltes.length !== 4) return m.e.recoltes; const a = P.e.bourse; R.poser(m.J.marchand); R.agir("Tout vendre"); return P.e.bourse >= a + 16 && !m.e.recoltes.length || [a, P.e.bourse]; });
	await jouer(nom, "les graines d'une serre changent ce que l'on sème", () => { const { P, m } = R; P.e.bourse = 500; R.poser(m.J.serres[0].p, 9); R.agir("graines"); R.poser(m.J.carres[0], 1); R.agir("Semer"); return m.e.graines.includes(2) && m.culture(m.e.semis[0].c).rang === 2 && P.e.bourse < 500 || [m.e.graines, m.e.semis]; });
	await jouer(nom, "l'orage arrose et foudroie", () => { const { P, m } = R; m.J.mutations.find((x) => x.cle === "foudre").chance = 100; P.meteo.changer("orage"); m.saison = 999; R.tour(1.2); return m.e.semis[0].a && m.e.semis[0].m === "foudre" || m.e.semis[0]; });
	await jouer(nom, "partir, puis retrouver ses plantes mûres", () => { const { P, m } = R; m.e.semis[0].f = Date.now() - 1; P.sauver(); return P.garder(P.cle).graines.includes(2); });
	await p.reload(); await p.waitForFunction(() => globalThis.visite); await p.evaluate(robot);
	await jouer(nom, "la page rouverte annonce et rend la récolte", () => { const { m } = R; if (!globalThis.lus?.includes("Pendant ton absence")) return "pas d'annonce"; R.poser(m.J.carres[0], 1); R.agir("Récolter"); return m.e.recoltes.length === 1 && m.e.recoltes[0].m === "foudre"; });
	await jouer(nom, "choisir sa graine, même la plus lente", () => { const { P, m } = R; m.e.graines = [1, 2, 3, 4, 5]; P.e.bourse = 1e5; m.choix().liste.at(-1).faire(); R.poser(m.J.carres[1], 1); R.agir("Semer"); if (m.e.semis[1].c !== 10) return m.e.semis[1]; P.e.bourse = 0; R.poser(m.J.carres[2], 1); R.agir("Semer"); return m.e.semis[2].c === 1; });
}
for (const nom of de("mine")) {
	await entrer(nom);
	await jouer(nom, "piocher trois cuivres, avec un coup critique tous les cinq coups", () => { const { P, m } = R; for (const f of m.filons.filter((x) => x.rang === 1).slice(0, 6)) { if ((m.e.sac[1] ?? 0) >= 3) break; R.poser(f.p); for (let k = 0; k < 6 && !f.vide; k++) { R.agir("Piocher"); R.tour(0.45); } if (!f.vide) return "filon intact"; } return m.e.sac[1] >= 3 && P.e.n.critique >= 1 || [m.e.sac, P.e.n]; });
	await jouer(nom, "le filon repousse", () => { const { m } = R; R.tour(8, 0.1); return m.filons.every((f) => !f.vide); });
	await jouer(nom, "un minerai trop dur demande une meilleure pioche", () => { const { m } = R, f = m.filons.find((x) => x.rang === 5); R.poser(f.p); R.agir("Piocher"); return f.pv === f.max && document.getElementById("notes").textContent.includes("niveau 12"); });
	await jouer(nom, "forger puis vendre", () => { const { P, m } = R; R.poser(m.J.enclume); R.agir("Forger"); if (m.e.objets.length !== 1) return "rien de forgé"; const v = m.e.objets[0].v; R.poser(m.J.marchand); R.agir("Tout vendre"); return P.e.bourse >= v && v >= 19 && m.charge === 0 || [P.e, v]; });
}
for (const nom of de("peche")) {
	await entrer(nom);
	const auBord = () => { const { m, v } = R, q = m.J.marchands[0]; for (let r = 10; r < 160; r += 8) for (let a = 0; a < 6.28; a += 0.4) { v.aller(q[0] + Math.cos(a) * r, q[2] + Math.sin(a) * r, q[1] + 3, 0); for (let c = 0; c < 6.28; c += 0.8) { v.moi.cap = v.lacet = c; if (m.eauDevant() && m.eau(m.eauDevant()) === 1) return true; } } return false; };
	await p.evaluate(`globalThis.auBord = ${auBord}`);
	await jouer(nom, "attraper trois poissons en touchant dans le vert", () => { const { m } = R; if (!auBord()) return "pas d'eau"; for (let k = 0; k < 3; k++) { R.agir("Lancer"); if (!m.fige) return "pas de ligne"; for (let t = 0; t < 8 && !m.presse; t += 0.05) R.tour(0.05); if (!m.presse) return "rien ne mord"; const L = m.ligne; for (let t = 0; t < 5; t += 0.02) { R.tour(0.02, 0.02); const x = parseFloat(document.getElementById("barre").lastElementChild.style.left) / 100; if (L.debut > 0.3 && x > L.zone + 0.03 && x < L.zone + L.f.zone - 0.03) break; } R.agir("Tire"); R.tour(1); } return m.e.panier.length === 3 && m.serie === 3 || m.e.panier; });
	await jouer(nom, "un poisson oublié s'échappe", () => { const { m } = R; R.agir("Lancer"); for (let t = 0; t < 14 && m.ligne; t += 0.05) R.tour(0.05); return !m.ligne && m.serie === 0 && m.e.panier.length === 3 && document.getElementById("barre").hidden; });
	await jouer(nom, "vendre au marchand", () => { const { P, m } = R; R.poser(m.J.marchands[0]); R.agir("Vendre"); return P.e.bourse > 10 && !m.e.panier.length; });
}
for (const nom of de("nuits")) {
	await entrer(nom);
	await jouer(nom, "rien ne menace avant la première bûche", () => { const { m } = R; R.tour(5); return m.phase === "attente" && !m.bete && m.vie === 100; });
	await jouer(nom, "ramasser du bois et nourrir le feu", () => { const { m } = R; for (const b of m.buches.slice(0, 2)) { R.poser(b.p); R.agir("bûche"); } const a = m.feu; R.poser(m.J.feu, 12); R.agir("Nourrir"); return m.phase === "jour" && m.bois === 0 && m.feu > a + 15 || [m.phase, m.bois, a, m.feu]; });
	await jouer(nom, "la nuit tombe, la lumière du feu protège", () => { const { m, v } = R; m.reste = 0.1; m.feu = 100; R.poser(m.J.feu, 12); R.tour(45, 0.1); return m.phase === "nuit" && !!m.bete && m.vie === 100 && Math.hypot(m.bete.x - v.x, m.bete.z - v.z) > 40 || [m.phase, m.vie]; });
	await jouer(nom, "la Bête mord celui qui s'éloigne", () => { const { m } = R; R.poser([m.J.feu[0] + 150, m.J.feu[1] + 20, m.J.feu[2]]); const a = m.vie; let min = a; for (let t = 0; t < 30 && min >= a - 20; t += 0.1) { R.tour(0.1, 0.1); min = Math.min(min, m.vie); } return min < a - 20 || min; });
	await jouer(nom, "le jour revient avec sa récompense", () => { const { P, m } = R; R.poser(m.J.feu, 12); m.feu = 90; m.present = true; const a = P.e.bourse; m.reste = 0.1; R.tour(0.5); return m.phase === "jour" && !m.bete && P.e.bourse >= a + 40 && m.nuit === 2 || [m.phase, P.e.bourse]; });
	await jouer(nom, "ramener un campeur, ouvrir un coffre", () => { const { m, P } = R; R.poser(m.campeurs[0].p); R.agir("campeur"); R.poser(m.coffres[0].p); R.agir("coffre"); return m.secourus === 1 && P.e.n.coffre === 1; });
	await jouer(nom, "planter une torche la nuit", () => { const { m } = R; m.reste = 0.1; R.tour(0.3); m.bois = 4; const [x, y, z] = m.J.feu; let ok = false; for (let a = 0; a < 6.28 && !ok; a += 0.5) { R.poser([x + Math.cos(a) * 130, y + 20, z + Math.sin(a) * 130]); P: { const b = document.getElementById("agir"); R.P.lent = 0; R.tour(0.05); if (b.textContent.includes("torche")) { R.agir("torche"); ok = true; } break P; } } return ok && m.torches.length === 1 && m.bois === 1 || m.torches.length; });
}
for (const nom of de("ville")) {
	await entrer(nom);
	await jouer(nom, "choisir une maison", () => { const { m } = R; R.poser(m.J.maisons[3], 4); R.agir("maison"); return m.e.maison > 0; });
	for (const cle of ["livreur", "taxi", "facteur", "police", "pompier", "medecin", "boulanger", "jardinier"]) {
		await p.evaluate((c) => { globalThis.cle = c; }, cle);
		await jouer(nom, `métier ${cle} : une mission jusqu'au bout`, () => { const { P, m } = R, b = m.J.bureaux.find((x) => x.service === cle); R.poser(b.p); R.agir("Devenir"); R.tour(6); if (!m.mission) return "pas de mission"; const a = P.e.bourse, n = P.e.n.mission ?? 0; for (let k = 0; k < 6 && (P.e.n.mission ?? 0) === n; k++) { R.poser(m.mission.q, 5); R.tour(5); } return P.e.n.mission === n + 1 && P.e.bourse >= a + 22 || [P.e.n, P.e.bourse - a]; });
	}
	await jouer(nom, "rouler en voiture", () => { const { P, v } = R; v.depart(); P.monter(); if (!P.monture) return "pas de voiture"; v.commande = () => [0, 1, 1]; let mieux = 0; for (const c of [0, 1.57, 3.14, -1.57]) { v.lacet = c; const x = v.x, z = v.z; R.tour(1.5); mieux = Math.max(mieux, Math.hypot(v.x - x, v.z - z)); } R.immobile(); const ok = P.monture.etre.groupe.visible; P.descendre(); return ok && mieux > 60 || mieux; });
}
for (const nom of de("exploration")) {
	await entrer(nom);
	await jouer(nom, "les trente éclats se ramassent", () => { const { P, v } = R; for (const e of P.eclats) { v.aller(e.p[0], e.p[2], e.p[1] + 2, 0); R.tour(0.1); } return P.eclats.length === 30 && P.e.eclats.length === 30 && P.e.bourse > 2500 || P.e.eclats.length; });
	if (nom !== "fjord") continue;
	await jouer(nom, "monter à cheval et planer", () => { const { P, v } = R; v.depart(); P.monter(); R.tour(0.3); const cheval = !!P.monture; P.descendre(); const l = P.E.lieux.find((x) => x.cle === "belvedere"); v.aller(l.x, l.z, l.y + 14, 0); v.y += 60; v.auSol = false; v.vy = 0; R.tour(0.2); v.sauter(true); const aile = !!P.aile, y = v.y; R.tour(1); return cheval && aile && y - v.y < 14 || [cheval, aile, y - v.y]; });
	await jouer(nom, "parler à un habitant et porter un paquet", () => { const { P } = R, h = P.habitants[0]; P.fermerAile(); P.temps += 60; R.poser(h.p); R.agir("Parler"); if (document.getElementById("parole").hidden || !P.offre) return "pas de parole"; const but = P.offre.a; R.agir("Porter"); if (P.e.service?.vers !== but.lieu) return "pas de service"; R.poser(but.p); const a = P.e.bourse; R.agir("Parler"); return !P.e.service && P.e.bourse > a && P.e.n.service === 1; });
	await jouer(nom, "acheter une amélioration au vrai prix", () => { const { P } = R, a = P.achat("vitesse"), avant = P.e.bourse, v = P.vitesse(1); P.ameliorer(a); return P.e.bourse === avant - a.prix[0] && P.vitesse(1) > v; });
	await jouer(nom, "chaque temps et chaque son passent sans erreur", async () => { const { v, P } = R; P.sons.voulu = true; P.sons.reveiller(); await new Promise((r) => setTimeout(r, 300)); if (!P.sons.pret) return P.sons.c?.state; for (const s of ["piece", "eclat", "pioche", "cri", "plouf", "tonnerre", "touche", "moteur"]) P.sons.jouer(s); for (const s of ["herbe", "pierre", "neige", "sable", "bois", "eau"]) P.sons.pas(s); P.meteo.choix = []; for (const t of ["pluie", "orage", "neige", "brume", "cendres", "sable", "feuilles", "nuageux", "clair"]) { P.meteo.changer(t); R.tour(7, 0.1); v.image(v.dernier + 40); if (P.meteo.nom !== t || P.meteo.part < 1) return t; } return true; });
	const avant = await p.evaluate(() => { const { P } = R; P.sauver(); return [P.e.bourse, P.e.niveaux.vitesse]; }); await p.reload(); await p.waitForFunction(() => globalThis.visite); await p.evaluate(robot);
	vrai(`${nom} : la partie est gardée après une nouvelle ouverture`, JSON.stringify(await p.evaluate(() => [R.P.e.bourse, R.P.e.niveaux.vitesse])) === JSON.stringify(avant));
	await p.locator("#bourse").tap(); vrai(`${nom} : la bourse ouvre « Ma partie »`, await p.locator("#achats button").count() >= 3 && await p.locator("#defis li").count() >= 6);
	await p.locator("#partie-zero").tap(); await p.locator("#partie-zero").tap(); await p.waitForFunction(() => globalThis.visite && !visite.fini); vrai(`${nom} : recommencer à zéro`, await p.evaluate(() => visite.partie.e.bourse < 100 && !visite.partie.e.eclats.length));
}
await finir();
