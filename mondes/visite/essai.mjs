// Essai de la visite comme sur un téléphone : node mondes/visite/essai.mjs [monde…]
// Doigts, carte, visite guidée, avis, panne de réseau, mise en page à trois tailles, marche vers chaque lieu.
import { createRequire } from "node:module";
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";

const { chromium } = createRequire(import.meta.url)("playwright");
const TYPES = { html: "text/html", js: "text/javascript", mjs: "text/javascript", css: "text/css", json: "application/json", webp: "image/webp" };
let coupe = false, strict = false;
// Règles d'un hébergement sévère : rien d'extérieur, pas de WebAssembly.
const REGLES = "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src https://fonts.gstatic.com; img-src 'self' data: blob:; connect-src 'self'";
const serveur = createServer(async (q, r) => {
	const f = q.url.split("?")[0].slice(1) || "index.html";
	if (coupe && f.endsWith(".bin")) { r.statusCode = 503; r.end(); return; }
	if (strict) r.setHeader("content-security-policy", REGLES);
	try { r.setHeader("content-type", TYPES[f.split(".").pop()] ?? "application/octet-stream"); r.end(await readFile(`build/visite/site/${f}`)); } catch { r.statusCode = 404; r.end(); }
}).listen(0);
const base = `http://127.0.0.1:${serveur.address().port}/`;
const nav = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"] });
let fautes = 0;
const vrai = (nom, ok, plus = "") => { if (!ok) fautes++; console.log(`${ok ? "✔" : "✖"} ${nom}${ok ? "" : ` ${plus}`}`); };
const ouvrir = async (p, nom) => { await p.goto(`${base}#${nom}`); await p.waitForFunction((n) => globalThis.visite?.fiche.nom === n && !globalThis.visite.fini, nom, { timeout: 120000 }); };

const ctx = await nav.newContext({ viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true, permissions: ["clipboard-read", "clipboard-write"] });
const p = await ctx.newPage(), erreurs = [];
p.on("pageerror", (e) => erreurs.push(e.message)); p.on("console", (m) => { if (m.type() === "error" && !/fonts\.g|ERR_|503/.test(m.text() + m.location().url)) erreurs.push(m.text()); });
await p.goto(base); await p.waitForSelector("#mondes a");
vrai("accueil : dix mondes", await p.locator("#mondes a").count() === 10);
coupe = true; await p.locator("#mondes a").nth(1).tap(); await p.waitForFunction(() => /n'a pas pu/.test(document.getElementById("attente-etat").textContent));
vrai("panne de réseau : message clair et retour", await p.locator("#attente-retour").isVisible());
await p.locator("#attente-retour").tap(); vrai("retour à l'accueil", await p.locator("#accueil").waitFor({ timeout: 3000 }).then(() => true, () => false)); coupe = false;
await ouvrir(p, "dinos"); await p.evaluate(() => { visite.auto = 0; visite.regler(0); });
vrai("mode d'emploi au premier passage", await p.locator("#aide").isVisible()); await p.locator("#aide-ok").tap();
const cdp = await ctx.newCDPSession(p), doigts = (type, ...l) => cdp.send("Input.dispatchTouchEvent", { type, touchPoints: l.map(([x, y, id]) => ({ x, y, id })) });
const etat = () => p.evaluate(() => ({ x: visite.x, y: visite.y, z: visite.z, l: visite.lacet, d: visite.distance, vy: visite.vy }));
let a = await etat(); await doigts("touchStart", [90, 600, 1]); await doigts("touchMove", [90, 545, 1]); await p.waitForTimeout(3000); await p.locator("#manche").isVisible().then((v) => vrai("manche visible sous le pouce", v)); await doigts("touchEnd");
let b = await etat(); vrai("marcher au pouce", Math.hypot(a.x - b.x, a.z - b.z) > 5, JSON.stringify([a, b]));
await doigts("touchStart", [250, 400, 1]); await doigts("touchMove", [330, 400, 1]); await doigts("touchEnd"); a = await etat(); vrai("regarder au doigt", Math.abs(a.l - b.l) > 0.2);
await doigts("touchStart", [240, 400, 1], [330, 400, 2]); await doigts("touchMove", [270, 400, 1], [300, 400, 2]); await doigts("touchEnd"); b = await etat(); vrai("deux doigts reculent l'image", b.d > a.d + 2, `${a.d} → ${b.d}`);
await p.locator("#sauter").tap(); await p.waitForFunction(() => !visite.auSol, null, { timeout: 5000 }).then(() => vrai("sauter", true), () => vrai("sauter", false));
await p.locator("#voler").tap(); vrai("voler", await p.evaluate(() => visite.vol) && await p.locator("#monter").isVisible()); await p.locator("#voler").tap();
await p.locator("#guide").tap(); await p.waitForFunction(() => visite.guide?.pret); vrai("visite guidée", (await p.locator("#lieu").textContent()).includes("Lieu 1")); await p.locator("#guide").tap(); vrai("fin de la visite guidée", await p.evaluate(() => !visite.guide));
await p.locator("#b-carte").tap(); const cible = await p.evaluate(() => { const l = visite.E.lieux[3], r = document.getElementById("carte").getBoundingClientRect(), T = visite.E.taille; return [r.left + (l.x / T + 0.5) * r.width, r.top + (l.z / T + 0.5) * r.height]; });
await p.touchscreen.tap(...cible); vrai("toucher un lieu sur la carte", await p.evaluate(() => { const l = visite.E.lieux[3]; return Math.hypot(visite.x - l.x, visite.z - l.z) < l.r + 25; }));
await p.locator("#b-vivants").tap(); await p.locator("#vivants button").first().tap(); vrai("faire venir une créature", await p.evaluate(() => !!visite.vie.invite?.groupe.visible));
await p.locator("#b-avis").tap(); await p.locator("#avis-noter").tap(); vrai("avis vide refusé", /Touchez d'abord/.test(await p.locator("#avis-etat").textContent()));
await p.getByRole("button", { name: "J'adore" }).tap(); await p.locator("#avis-texte").fill("Le volcan <b>fume</b> bien"); await p.locator("#avis-noter").tap();
vrai("avis noté, texte affiché tel quel", (await p.locator("#avis-liste li").first().textContent()).includes("<b>fume</b>"));
await p.locator("#avis-copier").tap(); await p.waitForTimeout(300); const colle = await p.evaluate(() => navigator.clipboard.readText()); vrai("avis copiés", /J'adore — Le volcan/.test(colle), colle);
await p.locator("#avis-texte").fill("pas fini"); await p.reload(); await p.waitForFunction(() => globalThis.visite); vrai("avis et brouillon gardés", await p.evaluate(() => document.getElementById("avis-texte").value === "pas fini" && JSON.parse(localStorage["visite-avis"]).length === 1)); vrai("mode d'emploi montré une seule fois", !(await p.locator("#aide").isVisible()));
await p.locator("#b-reglages").tap(); await p.getByRole("button", { name: "Nuit" }).tap(); vrai("nuit", await p.evaluate(() => visite.nuit && visite.monde.U.nuit.value === 1));
await p.locator("#r-photo").tap(); vrai("boutons cachés pour la photo", !(await p.locator("#haut").isVisible())); await p.touchscreen.tap(195, 500); vrai("un toucher les ramène", await p.locator("#haut").isVisible());
// matières : les douze couches sont là, chacune a du relief ; brins d'herbe et mots des panneaux dessinés
const m = await p.evaluate(() => {
	const t = visite.monde.U.matieres.value.image, N = 512, plates = [];
	for (let k = 0; k < t.depth; k++) { let mini = 255, maxi = 0; for (let q = 0; q < N * N; q += 37) { const v = t.data[(k * N * N + q) * 4 + 3]; mini = Math.min(mini, v); maxi = Math.max(maxi, v); } if (maxi - mini < 60) plates.push(k); }
	visite.auto = 2; visite.regler(2); visite.visiter(visite.E.lieux[1]); visite.sale = true; visite.image(visite.dernier + 20);
	let brins = 0; visite.monde.scene.traverse((o) => { if (o.geometry?.attributes.brin) brins = o.geometry.instanceCount; });
	return { couches: t.depth, plates, brins, mots: visite.E.ecrits.length };
});
vrai("douze matières en relief", m.couches === 12 && !m.plates.length, JSON.stringify(m)); vrai("brins d'herbe autour du visiteur", m.brins > 300, m.brins); vrai("mots des panneaux", m.mots > 3);
// mise en page : rien ne dépasse, rien ne se chevauche
for (const [nom, l, h] of [["téléphone debout", 390, 844], ["petit téléphone", 320, 568], ["téléphone couché", 844, 390], ["ordinateur", 1440, 900]]) {
	await p.setViewportSize({ width: l, height: h }); await p.waitForTimeout(400);
	const r = await p.evaluate(() => {
		const L = [...document.querySelectorAll("#jeu > div:not(#aide):not(#manche) button, #guide")].filter((e) => e.offsetParent && e.getBoundingClientRect().width).map((e) => ({ n: e.textContent, r: e.getBoundingClientRect() })), f = [];
		for (const x of L) { if (x.r.left < -1 || x.r.right > innerWidth + 1 || x.r.bottom > innerHeight + 1) f.push(`${x.n} dépasse`); if (x.r.height < 43) f.push(`${x.n} trop petit`); for (const y of L) if (x !== y && x.r.left < y.r.right - 1 && y.r.left < x.r.right - 1 && x.r.top < y.r.bottom - 1 && y.r.top < x.r.bottom - 1) f.push(`${x.n} sur ${y.n}`); }
		if (document.documentElement.scrollWidth > innerWidth) f.push("page trop large"); return f;
	});
	vrai(`mise en page, ${nom}`, !r.length, r.join(" ; "));
}
// marche automatique vers chaque lieu : seuls les monuments pleins peuvent arrêter le visiteur
const PLEINS = { jungle: ["Temple du jaguar"], automne: ["Vieux moulin"], fjord: ["Église en bois debout"], peche: ["Fosse noire"] };
await p.setViewportSize({ width: 200, height: 120 });
const voulus = process.argv.slice(2);
for (const nom of voulus.length ? voulus : ["dinos", "mine", "peche", "nuits", "ville", "automne", "fjord", "canyon", "jungle", "volcan"]) {
	await ouvrir(p, nom);
	const loin = await p.evaluate(() => {
		const V = globalThis.visite, L = []; V.fini = true; V.commande = () => [0, 1, 1];
		for (const l of V.E.lieux) {
			V.visiter(l); let min = 1e9;
			for (let k = 0; k < 300 && min > 8; k++) { V.lacet = Math.atan2(V.x - l.x, V.z - l.z); const x = V.x, z = V.z; V.marcher(0.05); if (Math.hypot(V.x - x, V.z - z) < 0.1) { V.lacet += 1.2; for (let q = 0; q < 6; q++) V.marcher(0.05); } min = Math.min(min, Math.hypot(V.x - l.x, V.z - l.z)); if (!Number.isFinite(V.y) || V.y < V.E.y0) L.push(`${l.nom} : tombé`); }
			if (min > 20) L.push(l.nom);
		}
		return L;
	});
	const f = loin.filter((n) => !(PLEINS[nom] ?? []).includes(n)); vrai(`${nom} : à pied vers chaque lieu`, !f.length, f.join(", "));
}
// même page, sous les règles sévères et sans mémoire du navigateur
strict = true;
const q = await (await nav.newContext({ viewport: { width: 390, height: 700 } })).newPage();
await q.addInitScript(() => Object.defineProperty(globalThis, "localStorage", { get() { throw new Error("interdit"); } }));
q.on("pageerror", (e) => erreurs.push(`hébergement sévère : ${e.message}`));
await ouvrir(q, "nuits"); await q.waitForTimeout(1500);
vrai("hébergement sévère : le monde s'ouvre quand même", await q.evaluate(async () => { const w = await WebAssembly.compile(new Uint8Array([0, 97, 115, 109, 1, 0, 0, 0])).then(() => true, () => false); return !w && visite.monde && !document.getElementById("jeu").hidden; }));
vrai("aucune erreur dans la page", !erreurs.length, erreurs.join(" | "));
await nav.close(); serveur.close();
process.exit(fautes ? 1 : 0);
