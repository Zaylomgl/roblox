// Règles du jeu rejouées dans la visite. Les nombres viennent du vrai jeu (E.jeu, voir regles.luau) ;
// `node mondes/visite/verifier.mjs` compare ces calculs à ceux des Modes de Roblox.

// Tirage au sort : le premier de la liste est le plus courant, une amélioration favorise les autres.
export function tirer(liste, pas, niveau, v) {
	const poids = liste.map((q, k) => q.chance * (k ? 1 + pas * niveau : 1));
	let seuil = v * poids.reduce((a, b) => a + b, 0);
	for (const [k, p] of poids.entries()) { seuil -= p; if (seuil < 0) return k + 1; }
	return 1;
}
export const qualite = (J, niveau, v) => tirer(J.qualites, 0.15, niveau, v);
export const rarete = (J, niveau, v) => tirer(J.raretes, 0.2, niveau, v);
export const piece = (J, r, q) => Math.floor(J.minerais[r - 1].valeur * 3 * J.qualites[q - 1].fois);
export function mutation(J, v) {
	let seuil = v * 100;
	for (const m of J.mutations) { seuil -= m.chance; if (seuil < 0) return m.cle; }
	return "";
}
// Jardin : ce que vaut une récolte (engrais, taille de l'herbier, mutation), et l'âge d'une plante.
export const recolte = (J, c, engrais, index, m) => J.cultures[c - 1].valeur * (1 + 0.15 * engrais) * (1 + 0.02 * index) * (J.mutations.find((x) => x.cle === m)?.fois ?? 1);
export const etape = (J, duree, age) => (age >= duree ? J.etapes.length : 1 + Math.floor((age / Math.max(1, duree)) * (J.etapes.length - 1)));
// Refuge : ce que nourrit un lancer, ce qu'il faut à un animal pour grandir, ce qu'il rapporte.
export const force = (n) => 1.45 ** n;
export const repas = (J, r, n) => J.rangs[r - 1].faim * 0.8 * 1.35 ** (n - 1);
export const animal = (J, r, n, m) => J.rangs[r - 1].revenu * (1 + 0.25 * (n - 1)) * (m === "dore" ? 3 : J.mutations.find((x) => x.cle === m)?.fois ?? 1);
export const genreDeNuit = (n) => (n % 5 === 0 ? "rouge" : n % 5 === 3 ? "brume" : n % 5 === 4 ? "etoiles" : "calme");
// En dessous de ce temps, le client laisse un pourboire.
export function tempsVif(J, metier, trajet) { const m = J.missions[metier]; return 7 + trajet / 26 + m.duree + (m.suite ? (m.suite.fois ?? 1) * m.suite.duree : 0); }
// Zone verte et vitesse du curseur pour ferrer un poisson de rareté k.
export const ferrage = (k) => ({ zone: 0.34 - 0.04 * k, vitesse: 0.75 + 0.14 * k, temps: 6 });
export const curseur = (t, vitesse) => { const x = (t * vitesse) % 2; return x > 1 ? 2 - x : x; };

// Ce que vaut une récompense : le prix de la prochaine amélioration la moins chère.
export function echelle(jeu, niveaux) {
	let bas = Infinity, haut = jeu.gainLieu * 2;
	for (const a of jeu.achats) { const n = niveaux[a.cle] ?? 0; if (n < a.prix.length) bas = Math.min(bas, a.prix[n]); else haut = Math.max(haut, a.prix.at(-1) * 0.2); }
	return Math.max(jeu.gainLieu, bas === Infinity ? haut : bas);
}

const CALCULS = { animal: (J, t) => animal(J, t.n, t.v, t.m), repas: (J, t) => repas(J, t.n, t.v), force: (_, t) => force(t.n), recolte: (J, t) => recolte(J, t.n, t.v, t.index, t.m), etape: (J, t) => etape(J, t.n, t.v), qualite: (J, t) => qualite(J, t.n, t.v), piece: (J, t) => piece(J, t.n, t.v), rarete: (J, t) => rarete(J, t.n, t.v), mutation: (J, t) => mutation(J, t.v), vif: (J, t) => tempsVif(J, t.n, t.v), nuit: (_, t) => genreDeNuit(t.n) };
// → le premier calcul qui diffère du jeu, ou null
export const ecartAvecLeJeu = (J, temoins) => temoins.find((t) => { const r = CALCULS[t.quoi](J, t); return typeof r === "number" ? Math.abs(r - t.r) > 1e-6 : r !== t.r; }) ?? null;
