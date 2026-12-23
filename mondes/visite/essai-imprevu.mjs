// Joueur imprévisible dans la visite : node mondes/visite/essai-imprevu.mjs [monde…]
// Un robot touche à tout dans le désordre (boutons, menus, monture, vol, eau, voyages, saut) et l'état
// de la partie doit rester sain après chaque geste. GRAINE=n rejoue exactement la même suite.
import { readFile } from "node:fs/promises";
import { erreurs, finir, nav, ouvrir, surveiller, vrai } from "./serveur.mjs";

const p = await (await nav.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true })).newPage(); surveiller(p);
const voulus = process.argv.slice(2), site = JSON.parse(await readFile("build/visite/site/mondes.json", "utf8"));
const graine = Number(process.env.GRAINE ?? 7), gestes = Number(process.env.GESTES ?? 400);

for (const { nom, mode } of site.filter((m) => !voulus.length || voulus.includes(m.nom))) {
	await ouvrir(p, nom); erreurs.length = 0;
	const r = await p.evaluate(({ graine, gestes, mode }) => {
		const v = visite, P = v.partie, m = P.mode, $ = (id) => document.getElementById(id);
		v.fini = true; $("aide").hidden = true; P.meteoFixe = true;
		let alea = graine; const hasard = (n) => { alea = (Math.imul(alea, 1103515245) + 12345) & 0x7fffffff; return (alea >> 16) % n; };
		const tour = (s, dt = 0.05) => { for (let t = 0; t < s; t += dt) { v.marcher(dt); if (P.monture) v.moi.y += P.monture.haut; P.avancer(dt); } };
		const toucher = (b) => { for (const t of ["pointerdown", "pointerup"]) b.dispatchEvent(new PointerEvent(t, { bubbles: true, pointerId: 1 })); b.click(); };
		const INTERDITS = new Set(["sortir", "partie-zero", "avis-copier", "r-photo"]); // quitter, effacer, presse-papiers
		const boutons = () => [...document.querySelectorAll("#jeu button")].filter((b) => !INTERDITS.has(b.id) && !b.disabled && b.offsetParent);
		const lieux = P.E.lieux, G = {
			bouton() { const l = boutons(), b = l[hasard(l.length)]; if (!b) return; const n = b.id || b.textContent; toucher(b); return n; },
			agir() { const b = $("agir"); if (!b.hidden) toucher(b); return b.textContent; },
			monter() { P.monter(); if (!hasard(3)) P.monter(); },
			sauter() { v.sauter(true); tour(0.3); v.sauter(true); },
			tomber() { v.y += 90; v.auSol = false; v.vy = 0; tour(0.2); v.sauter(true); },
			marcher() { const a = hasard(628) / 100; v.lacet = a; v.commande = () => [0, 1, 1]; tour(1 + hasard(4)); v.commande = () => [0, 0, 0]; },
			aller() { const l = lieux[hasard(lieux.length)]; v.aller(l.x + hasard(60) - 30, l.z + hasard(60) - 30, l.y + 3, 0); return l.cle; },
			attendre() { tour(hasard(6) + 1, 0.1); },
			argent() { P.e.bourse += 10 ** hasard(5); },
			nager() { const T = v.monde.terrain; for (let k = 0; k < 60; k++) { const x = hasard(1600) - 800, z = hasard(1600) - 800, e = v.monde.niveauEau(x, z), f = T.sol(x, z, 5000, v.s).y; if (Number.isFinite(e) && f > -1e4 && f < e - 6) { v.aller(x, z, e - 3, 0); v.commande = () => [0, 1, 0]; tour(1.5); v.commande = () => [0, 0, 0]; if (v.y < v.monde.niveauEau(v.x, v.z) - 1) vus.nage++; return "dans l'eau"; } } },
			action() { // tout ce que le mode propose autour d'un de ses objets
				const J = m.J ?? {}, q = [...(J.marchands ?? []), ...(J.carres ?? []), ...(m.nids ?? []).flatMap((n) => n.oeufs.map((o) => P.E.poses[o - 1].c)), ...(m.filons ?? []).map((f) => f.p), ...(m.sauvages ?? []).map((b) => [b.g.x, b.g.y, b.g.z]), ...(m.sauvages ? m.J.enclos.socles : []), ...(J.maisons ?? []), ...(m.buches ?? []).map((b) => b.p)];
				if (!q.length) return; const c = q[hasard(q.length)]; v.aller(c[0] + 4, c[2], c[1] + 3, 0); P.lent = 0; tour(0.1); return G.agir();
			},
		};
		if (mode === "oeufs") m.e.dinos = [{ r: 3, e: true }]; // de quoi monter dès le début
		if (mode === "refuge") { m.e.betes = [{ r: 3, n: 6, x: 0, m: "" }]; m.dessiner(); }
		G.retour = () => { if (m.porte || m.suit) { const [x, y, z] = m.J.enclos.centre; v.aller(x, z, y + 3, 0); tour(0.5); } };
		const noms = [...Object.keys(G), "bouton", "bouton", "agir", "action", "action"], journal = [], vus = { nage: 0, monture: 0, aile: 0, porte: 0, panneau: 0 };
		const sain = () => {
			const dit = (ok, quoi) => { if (!ok) throw new Error(quoi); };
			dit([v.x, v.y, v.z].every(Number.isFinite), `position ${[v.x, v.y, v.z]}`);
			dit(v.y > (P.E.sol?.bas ?? -400), `sous le monde : ${v.y}`);
			dit(Number.isInteger(P.e.bourse) && P.e.bourse >= 0, `bourse ${P.e.bourse}`);
			dit(!(P.monture && P.aile), "en selle ET sous l'aile");
			dit(!(P.monture && (m.porte || m.suit)), "en selle avec un œuf dans les bras, ou un animal qui suit");
			dit(!!P.monture === !!v.moi.assis, `assis = ${v.moi.assis}, monture = ${!!P.monture}`);
			dit([...document.querySelectorAll("#panneau > div:not(.tete)")].filter((d) => !d.hidden).length <= 1, "deux menus ouverts");
			vus.monture += !!P.monture; vus.aile += !!P.aile; vus.porte += !!(m.porte || m.suit); vus.panneau += !$("panneau").hidden;
		};
		try { for (let k = 0; k < gestes; k++) { const g = noms[hasard(noms.length)]; journal.push(`${k} ${g}`); const d = G[g](); if (d) journal[journal.length - 1] += ` ${d}`; tour(0.2); sain(); } } catch (e) { return { faute: e.message, journal: journal.slice(-8), pile: e.stack?.split("\n")[1] }; }
		// La monture regarde là où elle va (elle avançait de côté le 23/12/2026).
		let sens = "à pied", cas = 0;
		if (P.monture) P.descendre(); P.fermerAile(); m.rompre?.();
		v.depart(); tour(0.5); P.monter();
		if (P.monture) for (const a of [0, 1.57, 3.14, 4.71]) {
			v.depart(); v.lacet = a; v.commande = () => [0, 1, 1]; tour(0.6); const x = v.x, z = v.z; tour(0.5);
			const dx = v.x - x, dz = v.z - z, d = Math.hypot(dx, dz); if (d < 4 || (-Math.sin(a) * dx - Math.cos(a) * dz) / d < 0.98) continue; // il longe un mur
			cas++; const e = P.monture.etre.place.elements, n = Math.hypot(e[8], e[10]);
			sens = (-e[8] * dx - e[10] * dz) / d / n; if (sens < 0.95) break;
		}
		v.commande = () => [0, 0, 0];
		return { vus, sens, cas };
	}, { graine, gestes, mode }).catch((e) => ({ faute: e.message }));
	vrai(`${nom} : ${gestes} gestes dans le désordre`, !r.faute, JSON.stringify(r)); if (r.vus) console.log(`  vécu : ${JSON.stringify(r.vus)}`);
	if (!r.faute) vrai(`${nom} : la monture regarde là où elle va`, r.sens === "à pied" ? !["oeufs", "refuge", "jardin", "ville", "exploration"].includes(mode) : r.cas >= 2 && r.sens > 0.95, JSON.stringify([r.sens, r.cas]));
	vrai(`${nom} : page sans erreur`, !erreurs.length, erreurs.slice(0, 3).join(" | ")); erreurs.length = 0;
}
await finir();
