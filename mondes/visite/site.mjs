// Réunit la page et les mondes emballés dans build/visite/site : node mondes/visite/site.mjs
import { writeFile, readdir, copyFile, stat, open } from "node:fs/promises";
import { existsSync } from "node:fs";
import { execFileSync } from "node:child_process";

const site = "build/visite/site", modules = "fabrique/apercu/node_modules";
const ORDRE = ["automne", "lavande-jardin", "pastel-jardin", "dinos", "mine", "peche", "nuits", "ville", "fjord", "canyon", "jungle", "volcan"];
const NOMS = { "savane-refuge": "Le refuge de la savane", "oasis-refuge": "Le refuge des dunes", "lavande-jardin": "Le jardin de lavande", "pastel-jardin": "Le jardin des rêves", automne: "Vallée d'automne", dinos: "L'île aux dinosaures", mine: "La mine et la forge", peche: "L'archipel des pêcheurs", nuits: "La forêt des nuits", ville: "La ville", fjord: "Les fjords du Nord", canyon: "Le grand canyon", jungle: "La jungle perdue", volcan: "Le volcan et le glacier" };
for (const f of ["index.html", "style.css", "visite.js", "donnees.js", "matieres.js", "rendu.js", "scene.js", "terrain.js", "vie.js", "gestes.js", "jouer.js", "modes.js", "aventure.js", "regles.js", "sons.js", "effets.js"]) await copyFile(`mondes/visite/${f}`, `${site}/${f}`);
await copyFile(`${modules}/three/build/three.module.min.js`, `${site}/three.module.min.js`);
await copyFile(`${modules}/meshoptimizer/meshopt_decoder.mjs`, `${site}/meshopt_decoder.js`);
await copyFile(`${modules}/meshoptimizer/meshopt_decoder_reference.js`, `${site}/meshopt_decoder_reference.js`);
const presents = (await readdir(site)).filter((f) => f.endsWith(".bin")).map((f) => f.slice(0, -4));
const mondes = [];
for (const nom of presents) {
	const f = await open(`${site}/${nom}.bin`), n = (await f.read(Buffer.alloc(4), 0, 4, 0)).buffer.readUInt32LE(0);
	const E = JSON.parse((await f.read(Buffer.alloc(n), 0, n, 4)).buffer.toString("utf8"));
	await f.close();
	const affiche = `mondes/visite/affiches/${nom}.webp`; // sinon la miniature de sa page Roblox
	if (existsSync(affiche)) await copyFile(affiche, `${site}/${nom}.webp`);
	else execFileSync("python3", ["-I", "-c", "import sys; from PIL import Image; Image.open(sys.argv[1]).convert('RGB').resize((960,540), Image.LANCZOS).save(sys.argv[2],'WEBP',quality=80)", `mondes/affiches/${nom}-miniature.jpg`, `${site}/${nom}.webp`]);
	mondes.push({ nom, nomFr: NOMS[nom] ?? `${E.emoji} ${E.titre}`, titre: E.titre, phrase: E.phrase, mode: E.jeu.mode, octets: (await stat(`${site}/${nom}.bin`)).size, affiche: `${nom}.webp`, numero: E.numero });
}
// les mondes de la fabrique d'abord, le plus récent en tête ; puis les dix mondes écrits à la main
mondes.sort((a, b) => (b.numero ?? 0) - (a.numero ?? 0) || ORDRE.indexOf(a.nom) - ORDRE.indexOf(b.nom));
await writeFile(`${site}/mondes.json`, JSON.stringify(mondes, null, "\t"));
const total = (await Promise.all((await readdir(site)).map((f) => stat(`${site}/${f}`)))).reduce((s, x) => s + x.size, 0);
console.log(`✔ ${mondes.length} monde${mondes.length > 1 ? "s" : ""}, ${(total / 1e6).toFixed(1)} Mo dans ${site}`);
