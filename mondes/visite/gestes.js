// Gestes des habitants et des animaux : la même chose que Chair.pose (moteur/Chair.luau), en
// JavaScript. `node mondes/visite/verifier.mjs` compare les deux sur des centaines de poses.
const { sin, cos, max, min, abs, PI: pi, sqrt } = Math;
const reste = (a, b) => ((a % b) + b) % b;
const RIEN = {};

function ferme(t) { // clin d'œil
	const c = min(reste(t, 4.3), reste(t * 1.31 + 1.9, 7.1));
	return c < 0.17 ? sin((c / 0.17) * pi) : 0;
}

function pencher(plan) { // de combien l'encolure descend pour brouter
	const W = plan.large, cou = plan.cou, T = plan.tete;
	const dy = W * 0.18 + cou, dz = W * 0.3 + cou * 0.45 + plan.long * 0.1;
	const long = sqrt(dy * dy + dz * dz) + T * 0.55;
	return -(Math.atan2(dy, dz) + Math.asin(max(0, min(0.93, (plan.haut + W * 0.1 - T * 0.25) / long))));
}

// → [angle x, angle y, angle z, montée]
export function pose(nom, phase, t, pas, allure, regard, plan, g = RIEN) {
	const debut = nom.slice(0, 4), genre = plan.g, arriere = nom.at(-2) === "P", gauche = nom.endsWith("G");
	const marche = min(1, allure * 6), cycle = pas + (phase ?? 0), assis = g.assis ?? 0;
	if (debut === "lueu") return [0, 0, 0, 0]; // ce qui brille suit simplement son porteur
	if (debut === "roue") return [reste(pi - pas, 2 * pi) - pi, 0, 0, 0];
	if (debut === "paup") return [-ferme(t) * 0.95, 0, 0, 0];
	if (debut === "mach") return [-0.025 * (1 + sin(t * 1.4)) - (g.cri ?? 0) * 0.5 - (g.broute ?? 0) * (0.1 + 0.1 * sin(t * 7)), 0, 0, 0];
	if (debut === "orei") {
		const d = reste(t * 0.83 + (nom === "oreilleG" ? 0 : 1.7), 3.6), vif = d < 0.35 ? sin((d / 0.35) * pi * 3) * 0.22 : 0;
		return [allure * 0.45, vif + regard * 0.3, vif * 0.5, 0];
	}
	if (genre === "lapin") {
		if (debut === "corp") return [sin(cycle) * 0.3 * marche + sin(t * 3) * 0.012 + assis * 0.5, 0, 0, max(0, sin(cycle)) * 0.32 * plan.haut * marche];
		if (debut === "tete") return [-sin(cycle) * 0.2 * marche - assis * 0.4 + sin(t * 0.9) * 0.05, regard, 0, 0];
		if (debut === "cano") return [-max(0, sin(cycle)) * 0.7 * marche, 0, 0, 0];
		if (debut === "patt") return [arriere ? (-0.15 - 0.5 * sin(cycle)) * marche - assis * 0.5 : sin(cycle) * 0.75 * marche - assis * 0.35, 0, 0, 0];
		return [sin(t * 2) * 0.05, sin(t * 5) * 0.08, 0, 0];
	}
	if (genre === "humain") {
		const salut = g.salut ?? 0, parle = g.parle ?? 0, prises = plan.poseBras;
		if (debut === "jamb") return [sin(cycle) * (0.3 + 0.4 * allure) * marche, 0, 0, 0];
		if (debut === "moll") return [-(0.05 + max(0, cos(cycle + 0.35)) * (0.35 + 0.75 * allure)) * marche, 0, 0, 0];
		if (debut === "bras") {
			const droit = nom === "brasD", z = (droit ? 1 : -1) * (0.05 + sin(t * 1.3) * 0.012);
			if (prises !== undefined) return [prises + sin(t * 2.2) * 0.04, 0, 0, 0];
			const x = sin(cycle) * (0.12 + 0.45 * allure) * marche + 0.03;
			return droit ? [x * (1 - salut), 0, z + salut * 1.95, 0] : [x + parle * (0.25 + 0.12 * sin(t * 2.3)), 0, z, 0];
		}
		if (debut === "avan") {
			if (prises !== undefined) return [0.25, 0, 0, 0];
			const x = 0.16 + (0.2 + 0.85 * allure) * marche + max(0, sin(cycle)) * 0.2 * marche;
			return nom === "avantD" ? [x * (1 - salut), 0, salut * (0.55 + 0.38 * sin(t * 9)), 0] : [x + parle * (0.95 + 0.3 * sin(t * 3.1 + 1)), parle * 0.3 * sin(t * 1.7), 0, 0];
		}
		if (debut === "tete") return [(g.leve ?? 0) * 0.45 + sin(t * 0.9) * 0.03 + parle * sin(t * 3.4) * 0.05, regard + sin(t * 0.37) * 0.12 * (1 - allure), sin(t * 0.53) * 0.03, 0];
		return [-0.1 * allure + sin(t * 1.4) * 0.008, sin(cycle) * 0.07 * marche, sin(t * 0.45) * 0.018 * (1 - marche), abs(sin(pas)) * 0.05 * marche];
	}
	if (debut === "patt" || debut === "jamb") {
		const a = sin(cycle) * (0.24 + 0.4 * allure) * marche;
		return [assis > 0 ? a * (1 - assis) + assis * (arriere ? 0.58 : -0.67) : a, 0, 0, 0];
	}
	if (debut === "jarr") return [-max(0, cos(cycle)) * (0.2 + 0.55 * allure) * marche * (1 - assis) - assis * 1.5, 0, 0, 0];
	if (debut === "cano") {
		const plie = max(0, cos(cycle)) * (0.3 + 0.75 * allure) * marche * (1 - assis);
		return [arriere ? plie * 0.9 + assis * 1.5 : -plie, 0, 0, 0];
	}
	if (debut === "bras") return [sin(cycle) * (0.1 + 0.45 * allure) * marche, 0, sin(t * 1.3) * 0.015, 0];
	if (nom.startsWith("cou")) {
		const broute = g.broute ?? 0, x = sin(pas * 2) * 0.05 * allure + sin(t * 0.8) * 0.02 - assis * 0.45 - allure * 0.12;
		return [broute > 0 ? x + broute * (pencher(plan) + 0.05 * sin(t * 2.1)) : x, regard * 0.4, 0, 0];
	}
	if (debut === "tete") {
		let x = sin(t * 0.9) * 0.04 + sin(pas * 2) * 0.05 * allure - (g.picore ?? 0) * (0.75 + 0.35 * sin(t * 9));
		if ((g.broute ?? 0) > 0) x -= g.broute * (pencher(plan) + 0.85);
		return [x + (g.cri ?? 0) * 0.3 - assis * 0.12, regard + sin(t * 0.37) * 0.1 * (1 - allure), 0, 0];
	}
	if (debut === "queu") {
		const vif = !plan.griffes && plan.touffue && assis > 0 ? 1 : 0;
		return [sin(t * 0.7) * 0.05 + allure * 0.25, sin(t * (1.6 + vif * 5) + cycle) * (0.12 + 0.12 * allure + 0.15 * vif), 0, 0];
	}
	if (debut === "aile") {
		if (plan.ouvertes) return [0, 0, (gauche ? -1 : 1) * (sin(t * 11) * 0.45 + 0.1), 0];
		if (plan.battement) return [0, 0, (gauche ? -1 : 1) * sin(t * 2.4 + pas * 0.8) * (0.06 + 0.2 * allure) * plan.battement, 0]; // grandes ailes
		const d = reste(t, 13), ebat = d < 0.9 ? sin((d / 0.9) * pi) * (0.5 + 0.3 * sin(t * 26)) : 0;
		return [0, 0, (gauche ? -1 : 1) * ebat, 0];
	}
	if (debut === "oeuf") { // immobile, puis il frémit : quelque chose bouge dedans
		const v = max(0, sin(t * 0.7) - 0.9) * 10;
		return [sin(t * 17) * 0.05 * v, 0, sin(t * 23) * 0.07 * v, 0];
	}
	if (debut === "tent") return [sin(t * 0.8 + (phase ?? 0)) * 0.14, sin(t * 0.55 + (phase ?? 0) * 2) * 0.16, 0, 0];
	const allures = plan.allures ?? RIEN, haut = genre === "quadrupede" ? plan.haut : allures.galop ? allures.jambes * (plan.k ?? 1) : 0;
	if (haut) return [sin(pas * 2 + 0.6) * 0.09 * allure * marche + sin(t * 1.4) * 0.006 + assis * 0.67, 0, 0, abs(sin(pas)) * 0.05 * haut * marche - assis * 0.6 * haut];
	if (genre === "dino") return [sin(t * 1.4) * 0.008 - 0.06 * allure, 0, sin(cycle) * 0.05 * marche, abs(cos(pas)) * 0.16 * (plan.k ?? 1) * marche];
	const dandine = (allures.dandine ?? 0) * marche;
	return [sin(t * 1.4) * 0.006, 0, sin(cycle) * dandine, abs(cos(pas)) * dandine * 2 * (plan.k ?? 1)];
}
