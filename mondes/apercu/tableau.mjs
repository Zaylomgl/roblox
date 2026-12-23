// Tableau de bord des mondes et guide illustré du premier essai, en une seule page.
//   lune run mondes/tableau && lune run mondes/apercu/ecrans <chaque monde> fr-fr
//   node mondes/apercu/tableau.mjs   → build/tableau.html (images comprises, s'ouvre partout)
// Écrans et schémas sont des dessins faits hors de Roblox, et la page le dit.
import fs from "node:fs";
import { createRequire } from "node:module";
const { chromium } = createRequire(new URL("../../fabrique/apercu/", import.meta.url))("playwright");

const GENRES = {
  refuge: ["Nourris, apprivoise et fais grandir", "Voit-on bien quel animal on nourrit ? A-t-on envie de le voir grandir ?"],
  jardin: ["Sème, récolte et vends", "Voit-on bien quand une plante est mûre ? Avez-vous envie de revenir demain ?"],
  oeufs: ["Vole l'œuf et cours", "Une gardienne vous poursuit-elle vraiment ? Avez-vous eu envie de recommencer ?"],
  mine: ["Creuse, forge, vends", "Le rythme des coups est-il agréable ? Avez-vous compris où vendre ?"],
  peche: ["Pêche et collectionne", "Le ferrage est-il trop facile, trop dur ? Avez-vous voulu le poisson suivant ?"],
  nuits: ["Survivez ensemble au feu", "Avez-vous eu un peu peur ? Fait-il trop sombre ?"],
  ville: ["Une maison, un métier, une voiture", "La voiture se conduit-elle bien ? Les missions sont-elles claires ?"],
  exploration: ["Explore, galope, plane", "Le paysage donne-t-il envie d'aller plus loin ? Est-ce fluide ?"],
};
const echapper = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/"/g, "&quot;");
const donnees = (f) => `data:image/${f.endsWith("png") ? "png" : "jpeg"};base64,${fs.readFileSync(f).toString("base64")}`;

function dessiner(vue) {
  let h = `<body style="margin:0;font-family:Montserrat,Arial;font-weight:700"><div style="position:relative;width:${vue.l}px;height:${vue.h}px;overflow:hidden;background:linear-gradient(#8fc4ea,#dbeefa 45%,#79a65a 46%,#5d8a44)">`;
  for (const b of vue.boites) {
    const [x1, y1, x2, y2] = b.coupe;
    const cote = { Left: "flex-start", Right: "flex-end" }[b.cote] ?? "center";
    h += `<div style="position:absolute;left:${b.x}px;top:${b.y}px;width:${b.l}px;height:${b.h}px;clip-path:inset(${Math.max(0, y1 - b.y)}px ${Math.max(0, b.x + b.l - x2)}px ${Math.max(0, b.y + b.h - y2)}px ${Math.max(0, x1 - b.x)}px);background:rgba(${b.fond},${1 - b.voile});border-radius:${b.rayon}px;color:rgb(${b.encre});font-size:${b.corps}px;line-height:1.12;display:flex;align-items:center;justify-content:${cote};text-align:${b.cote.toLowerCase()}"><span>${echapper(b.texte)}</span></div>`;
  }
  return h + "</div>";
}

const mondes = JSON.parse(fs.readFileSync("build/tableau.json"));
const navigateur = await chromium.launch();
const page = await navigateur.newPage({ deviceScaleFactor: 1.5 });
async function ecran(nom, titre, appareil) {
  const vue = JSON.parse(fs.readFileSync(`build/ecrans/${nom}.json`)).find((v) => v.titre === titre && v.appareil === appareil);
  await page.setViewportSize({ width: vue.l, height: vue.h });
  await page.setContent(dessiner(vue));
  return `data:image/jpeg;base64,${(await page.screenshot({ type: "jpeg", quality: 82 })).toString("base64")}`;
}

// Schémas du guide : ce qu'il faut repérer, pas une copie exacte de l'écran.
const schema = (corps, alt) => `<svg viewBox="0 0 320 180" role="img" aria-label="${alt}"><rect width="320" height="180" rx="10" fill="#e9edf2"/>${corps}</svg>`;
const main = (x, y) => `<circle cx="${x}" cy="${y}" r="17" fill="none" stroke="#d9480f" stroke-width="4"/>`;
const fenetre = (dedans) => `<rect x="14" y="14" width="292" height="152" rx="6" fill="#fff" stroke="#9aa5b1"/><rect x="14" y="14" width="292" height="26" rx="6" fill="#3b4754"/>${dedans}`;
const mot = (x, y, t, c = "#24303c", s = 12) => `<text x="${x}" y="${y}" font-size="${s}" fill="${c}" font-family="Arial" text-anchor="middle">${t}</text>`;
const ETAPES = [
  ["Enregistrez le fichier du monde", "Choisissez d'abord <b>01-dinos.rbxl</b>. Le fichier arrive dans le dossier « Téléchargements » de l'ordinateur.",
    schema(fenetre(`<rect x="130" y="62" width="60" height="66" rx="5" fill="#4c8bf5"/>${mot(160, 101, "rbxl", "#fff", 15)}${mot(160, 148, "01-dinos.rbxl")}${mot(70, 32, "Téléchargements", "#fff")}`), "Un fichier nommé 01-dinos.rbxl dans le dossier Téléchargements")],
  ["Ouvrez-le avec un double clic", "Roblox Studio démarre. C'est le logiciel gratuit de création de Roblox ; s'il manque, l'ordinateur vous demande avec quoi ouvrir le fichier : dites-le-moi. Un grand panneau « Cliquez sur Play » flotte au-dessus d'un sol <b>vide</b> : c'est normal, le sol se dessine au lancement.",
    schema(fenetre(`${mot(66, 32, "Roblox Studio", "#fff")}<rect x="24" y="48" width="272" height="110" fill="#bcd9ee"/><rect x="24" y="118" width="272" height="40" fill="#cfd6dc"/>${mot(160, 142, "sol vide, c'est normal")}`), "La fenêtre de Roblox Studio avec un sol vide")],
  ["Cliquez sur Play", "C'est le triangle, dans la barre du haut. Choisissez « Play », pas « Play Here ».",
    schema(fenetre(`${mot(66, 32, "Roblox Studio", "#fff")}<rect x="24" y="46" width="272" height="34" fill="#dfe5ea"/><path d="M152 53 l18 10 l-18 10z" fill="#2f9e44"/>${mot(160, 104, "Play")}${main(160, 63)}`), "Le bouton Play, un triangle vert dans la barre du haut")],
  ["Attendez la fin de « Création du monde… »", "Comptez jusqu'à une minute. Votre personnage apparaît ensuite au village.",
    schema(`<rect x="14" y="14" width="292" height="152" rx="6" fill="#1b222b"/>${mot(160, 84, "Création du monde…", "#fff", 17)}<rect x="80" y="102" width="160" height="10" rx="5" fill="#3b4754"/><rect x="80" y="102" width="96" height="10" rx="5" fill="#69d391"/>`, "Un écran sombre avec une barre qui avance")],
  ["Jouez dix minutes sans rien chercher à vérifier", "Suivez la petite fiche « Premiers pas », à gauche. Voici à peu près ce que vous verrez :", null],
  ["Ouvrez le bilan d'essai", "Avant d'arrêter, cliquez sur le bouton <b>📋</b>, à droite. Une fiche dit ce qui marche et ce qui ne marche pas. Ce bouton n'existe que dans Roblox Studio : les joueurs ne le verront jamais.",
    schema(`<rect x="14" y="14" width="292" height="152" rx="6" fill="#bcd9ee"/><rect x="40" y="34" width="196" height="112" rx="8" fill="#1b222b"/>${mot(138, 56, "Bilan d'essai", "#ffce5c", 14)}${mot(138, 80, "✅ Sol : complet", "#fff")}${mot(138, 100, "✅ Arbres : modèles détaillés", "#fff")}${mot(138, 120, "✅ Aucune erreur", "#fff")}<rect x="258" y="74" width="32" height="32" rx="8" fill="#3b4754"/>${mot(274, 97, "📋", "#fff", 17)}${main(274, 90)}`, "Une fiche de bilan ouverte, et le bouton qui l'ouvre à droite")],
  ["Prenez une photo de cette fiche", "Sur Windows : touches Windows + Maj + S. Sur Mac : Cmd + Maj + 4. Prenez-en une deuxième du paysage qui vous plaît le plus.",
    schema(fenetre(`<rect x="60" y="56" width="200" height="86" fill="none" stroke="#d9480f" stroke-width="3" stroke-dasharray="8 6"/>${mot(160, 104, "la partie à photographier")}`), "Un cadre en pointillés autour de la partie à photographier")],
  ["Arrêtez avec le carré rouge, puis envoyez-moi vos notes", "Trois phrases suffisent : ce qui vous a plu, ce qui vous a gêné, le moment où vous avez voulu arrêter.",
    schema(fenetre(`${mot(66, 32, "Roblox Studio", "#fff")}<rect x="24" y="46" width="272" height="34" fill="#dfe5ea"/><rect x="152" y="54" width="17" height="17" fill="#e03131"/>${mot(160, 104, "Stop")}${main(160, 63)}`), "Le bouton Stop, un carré rouge")],
];

let guide = "";
for (const [k, [titre, texte, dessin]] of ETAPES.entries()) {
  const image = dessin ?? `<img src="${await ecran("dinos", "jeu", "tablette")}" alt="Écran de jeu : fiche Premiers pas à gauche, boussole en haut, boutons à droite">`;
  guide += `<li><div><h3>${titre}</h3><p>${texte}</p></div><figure>${image}</figure></li>`;
}

let cartes = "";
for (const m of mondes) {
  const [genre, question] = GENRES[m.mode];
  const chiffres = [`${m.lieux} lieux`, `${m.pieces.toLocaleString("fr-BE")} pièces`];
  if (m.rythme) chiffres.push(`premier achat : ${m.rythme.achat} min`, `première renaissance : ${m.rythme.renaissance} min`);
  cartes += `<article><img src="${donnees(`mondes/apercus/${m.cle}.jpg`)}" alt="Aperçu dessiné de ${echapper(m.titre)}"><div class="corps">
<h3>${echapper(m.titre)}</h3><p class="genre">${genre}</p>
<p class="chiffres">${chiffres.join(" · ")}</p>
<details><summary>Les premiers pas du joueur</summary><ol>${m.etapes.map((e) => `<li>${echapper(e)}</li>`).join("")}</ol></details>
<details><summary>L'écran sur un petit téléphone</summary><img src="${await ecran(m.cle, "jeu", "petit téléphone")}" alt="Écran de jeu sur téléphone"><img src="${await ecran(m.cle, "carnet menu", "petit téléphone")}" alt="Carnet sur téléphone"></details>
<p class="question"><b>À me dire :</b> ${question}</p></div></article>`;
}
await navigateur.close();

const html = `<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Les ${mondes.length} mondes : état et premier essai</title><style>
:root{--encre:#1f2a33;--doux:#5b6873;--papier:#f6f4ef;--carte:#fff;--trait:#dcd7cc;--accent:#a8430b}
@media(prefers-color-scheme:dark){:root{--encre:#edeae3;--doux:#a9b2ba;--papier:#171b1f;--carte:#21272d;--trait:#38414a;--accent:#ff9d5c}}
*{box-sizing:border-box}body{margin:0;background:var(--papier);color:var(--encre);font:17px/1.55 system-ui,sans-serif}
main{max-width:1080px;margin:auto;padding:28px 16px 64px}h1{font-size:clamp(28px,6vw,42px);line-height:1.12;margin:0 0 12px;text-wrap:balance}
h2{font-size:25px;margin:52px 0 6px}h3{font-size:19px;margin:0 0 4px}p{margin:0 0 10px;max-width:68ch}img,svg{display:block;width:100%;height:auto;border-radius:8px}
.note{border-top:1px solid var(--trait);border-bottom:1px solid var(--trait);padding:14px 0;color:var(--doux)}
.guide{list-style:none;counter-reset:n;padding:0;margin:20px 0 0}.guide>li{counter-increment:n;display:grid;grid-template-columns:1fr 340px;gap:24px;padding:22px 0;border-top:1px solid var(--trait);align-items:center}
.guide h3::before{content:counter(n) ". ";color:var(--accent)}figure{margin:0}
.grille{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:20px;margin-top:20px;align-items:start}
article{background:var(--carte);border:1px solid var(--trait);border-radius:12px;overflow:hidden}article>img{border-radius:0;aspect-ratio:16/9;object-fit:cover}.corps{padding:16px}
.genre{font-weight:600;margin:0 0 6px}.chiffres{font-size:14px;color:var(--doux)}details{border-top:1px solid var(--trait);padding:10px 0}summary{cursor:pointer;min-height:28px}details img{margin-top:10px}details ol{margin:8px 0 0;padding-left:22px}
.question{border-top:1px solid var(--trait);padding-top:12px;margin:0}@media(max-width:700px){.guide>li{grid-template-columns:1fr;gap:12px}}
</style></head><body><main><h1>Les ${mondes.length} mondes : où ils en sont, comment les essayer</h1>
<p>Les ${mondes.length} mondes passent les contrôles automatiques. Aucun n'a encore été ouvert dans le vrai Roblox : c'est la prochaine étape, et elle prend une dizaine de minutes.</p>
<p class="note">Les paysages, les écrans et les schémas de cette page sont des dessins faits hors de Roblox. Le vrai rendu sera différent. Les durées viennent d'un robot qui joue sans se tromper : un vrai joueur met plus de temps.</p>
<h2>Le premier essai, pas à pas</h2><p>Il faut un ordinateur. Un téléphone ne suffit pas pour cette étape.</p><ol class="guide">${guide}</ol>
${fs.existsSync("build/creatures.jpg") ? `<h2>Les animaux et les habitants</h2><p>Un exemple de chaque sorte. Ils marchent, respirent et tournent la tête vers le joueur.</p><img src="${donnees("build/creatures.jpg")}" alt="Dinosaures, poissons, animaux et personnages des mondes">` : ""}
${fs.existsSync("build/objets.jpg") ? `<h2>Les objets</h2><p>Un exemple de chaque sorte, dessiné hors de Roblox. Si l'appareil du joueur les refuse, une version plus simple reste en place.</p><img src="${donnees("build/objets.jpg")}" alt="Voitures, bateaux, mobilier, trésors et chapeaux des mondes">` : ""}
<h2>Les ${mondes.length} mondes</h2><div class="grille">${cartes}</div></main></body></html>`;
// espace insécable devant la ponctuation double
fs.writeFileSync("build/tableau.html", html.replace(/ ([:?!;»])/g, "\u00a0$1").replace(/« /g, "«\u00a0"));
console.log(`✔ build/tableau.html : ${Math.round(fs.statSync("build/tableau.html").size / 1024)} Ko`);
