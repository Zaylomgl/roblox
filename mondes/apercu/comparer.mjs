// Avant / après : ce qu'un changement a fait aux images d'un monde, et les vues à regarder d'abord.
//   node mondes/apercu/comparer.mjs <nom> …          image du dossier de travail contre celle du dernier commit
//   node mondes/apercu/comparer.mjs --avant=<commit> <nom> …     contre celle d'un autre commit
//   node mondes/apercu/comparer.mjs --classement     les vues de tous les mondes, la plus vide en premier
//
// Pour chaque vue changée, build/avant-apres/<nom>.jpg montre l'ancienne, la nouvelle, et en rouge les
// endroits qui ont bougé. Une vue nettement plus vide, plus terne ou plus plate est signalée par « ⚠ » :
// c'est une invitation à regarder, pas un verdict.
import { execFileSync } from "node:child_process";
import { existsSync, mkdirSync, readdirSync, writeFileSync } from "node:fs";
import { adresse, fermer, mesurer, page, VUES } from "./mesures.mjs";

const args = process.argv.slice(2);
const noms = args.filter((a) => !a.startsWith("--"));
const ref = args.find((a) => a.startsWith("--avant="))?.slice(8) ?? "HEAD";
const DOSSIER = "build/avant-apres";
const CHANGE = 0.003; // part de la vue qui doit bouger pour qu'on en parle (un monument vu de loin : 0,5 %)

if (args.includes("--classement")) {
	const vues = [];
	for (const f of readdirSync("mondes/apercus").filter((f) => f.endsWith(".jpg"))) {
		const nom = f.slice(0, -4);
		if (!existsSync(`mondes/definitions/${nom}.luau`)) continue;
		(await mesurer(`mondes/apercus/${f}`, VUES)).forEach((m, k) => vues.push({ nom, vue: k + 1, ...m }));
	}
	vues.sort((a, b) => b.vide - a.vide);
	console.log("vide  contraste  couleur  image");
	for (const v of vues) {
		console.log(`${v.vide.toFixed(2)}  ${v.contraste.toFixed(2)}       ${v.couleur.toFixed(2)}     ${v.nom}, vue ${v.vue}`);
	}
	await fermer();
	process.exit(0);
}

mkdirSync(DOSSIER, { recursive: true });
for (const nom of noms) {
	const apres = `mondes/apercus/${nom}.jpg`;
	const avant = `${DOSSIER}/${nom}-avant.jpg`;
	let ancienne;
	try {
		ancienne = execFileSync("git", ["show", `${ref}:${apres}`], { maxBuffer: 1 << 26, stdio: ["ignore", "pipe", "ignore"] });
	} catch {
		console.log(`· ${nom} : nouvelle image, rien à comparer`);
		continue;
	}
	writeFileSync(avant, ancienne);
	const [a, b] = [await mesurer(avant, VUES), await mesurer(apres, VUES)];
	const { parts, planche } = await page.evaluate(
		async ([sa, sb, vues, seuil]) => {
			const charger = async (s) => {
				const i = new Image();
				i.src = s;
				await i.decode();
				return i;
			};
			const [ia, ib] = [await charger(sa), await charger(sb)];
			const [L, H] = [640, 360];
			const lire = (image, [x, y, l, h], larg, haut) => {
				const t = document.createElement("canvas");
				[t.width, t.height] = [larg, haut];
				const c = t.getContext("2d");
				c.imageSmoothingQuality = "high";
				c.drawImage(image, x * image.naturalWidth, y * image.naturalHeight, l * image.naturalWidth, h * image.naturalHeight, 0, 0, larg, haut);
				return t;
			};
			const lignes = [];
			const parts = vues.map((v, k) => {
				const [cl, ch] = [160, 90];
				const [pa, pb] = [ia, ib].map((i) => lire(i, v, cl, ch).getContext("2d").getImageData(0, 0, cl, ch).data);
				const points = [];
				for (let q = 0; q < cl * ch; q++) {
					const e = Math.abs(pa[q * 4] - pb[q * 4]) + Math.abs(pa[q * 4 + 1] - pb[q * 4 + 1]) + Math.abs(pa[q * 4 + 2] - pb[q * 4 + 2]);
					if (e > 45) points.push(q);
				}
				const part = points.length / (cl * ch);
				if (part >= seuil) lignes.push([k, v, points, cl]);
				return part;
			});
			if (!lignes.length) return { parts, planche: null };
			const t = document.createElement("canvas");
			[t.width, t.height] = [L * 3, H * lignes.length];
			const c = t.getContext("2d");
			lignes.forEach(([k, v, points, cl], n) => {
				c.drawImage(lire(ia, v, L, H), 0, n * H);
				c.drawImage(lire(ib, v, L, H), L, n * H);
				c.globalAlpha = 0.45;
				c.drawImage(lire(ib, v, L, H), L * 2, n * H);
				c.globalAlpha = 0.75;
				c.fillStyle = "#ff2020";
				for (const q of points) c.fillRect(L * 2 + (q % cl) * (L / cl), n * H + Math.floor(q / cl) * (L / cl), L / cl, L / cl);
				c.globalAlpha = 1;
				c.font = "bold 22px sans-serif";
				["avant", "après", "ce qui a bougé"].forEach((texte, j) => {
					c.fillStyle = "#000a";
					c.fillRect(L * j + 8, n * H + 8, 250, 32);
					c.fillStyle = "#fff";
					c.fillText(`vue ${k + 1} : ${texte}`, L * j + 16, n * H + 32);
				});
			});
			return { parts, planche: t.toDataURL("image/jpeg", 0.88) };
		},
		[await adresse(avant), await adresse(apres), VUES, CHANGE],
	);
	parts.forEach((part, k) => {
		if (part < CHANGE) return;
		const torts = [];
		if (b[k].vide > a[k].vide + 0.05) torts.push(`plus vide (${a[k].vide.toFixed(2)} → ${b[k].vide.toFixed(2)})`);
		if (b[k].couleur < a[k].couleur * 0.85) torts.push(`plus terne (${a[k].couleur.toFixed(2)} → ${b[k].couleur.toFixed(2)})`);
		if (b[k].contraste < a[k].contraste * 0.85) torts.push(`plus plate (${a[k].contraste.toFixed(2)} → ${b[k].contraste.toFixed(2)})`);
		console.log(`${torts.length ? "⚠" : "·"} ${nom} vue ${k + 1} : ${(part * 100).toFixed(1).replace(".", ",")} % a bougé${torts.length ? `, ${torts.join(", ")}` : ""}`);
	});
	if (planche) {
		const sortie = `${DOSSIER}/${nom}.jpg`;
		writeFileSync(sortie, Buffer.from(planche.split(",")[1], "base64"));
		console.log(`  → ${sortie}`);
	} else {
		console.log(`· ${nom} : aucune vue n'a changé`);
	}
}
await fermer();
