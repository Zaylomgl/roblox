// Petit serveur et navigateur pour les essais de la visite.
import { createRequire } from "node:module";
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";

const { chromium } = createRequire(import.meta.url)("playwright");
const TYPES = { html: "text/html", js: "text/javascript", mjs: "text/javascript", css: "text/css", json: "application/json", webp: "image/webp" };
export const pannes = { coupe: false, strict: false };
// Règles d'un hébergement sévère : rien d'extérieur, pas de WebAssembly.
const REGLES = "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src https://fonts.gstatic.com; img-src 'self' data: blob:; connect-src 'self'";
const serveur = createServer(async (q, r) => {
	const f = q.url.split("?")[0].slice(1) || "index.html";
	if (pannes.coupe && f.endsWith(".bin")) { r.statusCode = 503; r.end(); return; }
	if (pannes.strict) r.setHeader("content-security-policy", REGLES);
	try { r.setHeader("content-type", TYPES[f.split(".").pop()] ?? "application/octet-stream"); r.end(await readFile(`build/visite/site/${f}`)); } catch { r.statusCode = 404; r.end(); }
}).listen(0);
export const base = `http://127.0.0.1:${serveur.address().port}/`;
export const nav = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist", "--autoplay-policy=no-user-gesture-required"] });
export const erreurs = [];
let fautes = 0;
export const vrai = (nom, ok, plus = "") => { if (!ok) fautes++; console.log(`${ok ? "✔" : "✖"} ${nom}${ok ? "" : ` ${plus}`}`); };
export const ouvrir = async (p, nom) => { await p.goto(`${base}#${nom}`); await p.waitForFunction((n) => globalThis.visite?.fiche.nom === n && !globalThis.visite.fini, nom, { timeout: 120000 }); };
export function surveiller(p) {
	p.on("pageerror", (e) => erreurs.push(e.message));
	p.on("console", (m) => { if (m.type() === "error" && !/fonts\.g|ERR_|503/.test(m.text() + m.location().url)) erreurs.push(m.text()); });
}
export async function finir() {
	vrai("aucune erreur dans la page", !erreurs.length, erreurs.join(" | "));
	await nav.close(); serveur.close();
	process.exit(fautes ? 1 : 0);
}
