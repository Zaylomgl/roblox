// Sons de la visite, fabriqués par le navigateur : aucun fichier à télécharger.
// Le téléphone n'autorise le son qu'après un premier toucher : voir `reveiller`.
const alea = (a, b) => a + Math.random() * (b - a);
export const GAMMES = { // notes d'une gamme de cinq sons, note de base, durée d'un temps : un air calme par monde
	fjord: [[0, 2, 3, 7, 10], 196, 0.62], canyon: [[0, 3, 5, 7, 10], 165, 0.56], jungle: [[0, 2, 4, 7, 9], 220, 0.42], automne: [[0, 2, 5, 7, 9], 233, 0.6], volcan: [[0, 1, 5, 7, 8], 147, 0.6],
	dinos: [[0, 2, 4, 7, 9], 196, 0.38], mine: [[0, 3, 5, 7, 10], 147, 0.46], peche: [[0, 2, 4, 7, 9], 247, 0.5], nuits: [[0, 2, 3, 7, 8], 131, 0.72], ville: [[0, 2, 4, 7, 9], 262, 0.36],
	"lavande-jardin": [[0, 2, 4, 7, 9], 208, 0.52], "pastel-jardin": [[0, 2, 4, 6, 9], 247, 0.58],
};
const PAR_NOM = { oeufs: "dinos", mine: "mine", peche: "peche", nuits: "nuits", jardin: "lavande-jardin", refuge: "dinos" }; // mondes de la fabrique : `lavande-oeufs`…
// [forme, note de départ, note d'arrivée, durée, force, retard]
const EFFETS = {
	piece: [["triangle", 990, 990, 0.07, 0.3], ["triangle", 1480, 1480, 0.2, 0.3, 0.07]],
	ramasse: [["sine", 520, 880, 0.14, 0.35]],
	eclat: [["sine", 880, 880, 0.5, 0.22], ["sine", 1320, 1320, 0.6, 0.2, 0.09], ["sine", 1760, 1760, 0.8, 0.18, 0.18]],
	niveau: [["triangle", 523, 523, 0.12, 0.3], ["triangle", 659, 659, 0.12, 0.3, 0.11], ["triangle", 784, 784, 0.12, 0.3, 0.22], ["triangle", 1047, 1047, 0.4, 0.3, 0.33]],
	rate: [["square", 220, 130, 0.3, 0.12]],
	parle: [["sine", 300, 360, 0.07, 0.25], ["sine", 380, 330, 0.07, 0.25, 0.1], ["sine", 320, 400, 0.09, 0.25, 0.2]],
	pioche: [["square", 1900, 1500, 0.05, 0.1], ["triangle", 720, 640, 0.16, 0.22]],
	critique: [["square", 2300, 1900, 0.06, 0.14], ["triangle", 1080, 1060, 0.4, 0.3]],
	enclume: [["triangle", 1250, 1240, 0.7, 0.3], ["triangle", 1870, 1860, 0.5, 0.2], ["triangle", 1250, 1240, 0.7, 0.3, 0.3]],
	photo: [["square", 2400, 1200, 0.04, 0.12], ["square", 1500, 900, 0.05, 0.12, 0.09]],
	touche: [["sine", 1200, 1600, 0.08, 0.35], ["sine", 1200, 1600, 0.08, 0.35, 0.14]],
	cri: [["sawtooth", 170, 65, 1.1, 0.3], ["sawtooth", 122, 48, 1.2, 0.26]],
	eclot: [["sine", 700, 1300, 0.1, 0.3, 0.05], ["sine", 900, 1700, 0.12, 0.3, 0.2]],
	mal: [["sawtooth", 260, 70, 0.35, 0.22]],
	hennit: [["sawtooth", 900, 420, 0.5, 0.07], ["triangle", 780, 380, 0.55, 0.14]],
	moteur: [["sawtooth", 60, 130, 0.6, 0.18], ["square", 45, 98, 0.6, 0.1]],
};
// bruits : [filtre, fréquence, durée, force]
const BRUITS = { casse: ["lowpass", 900, 0.35, 0.5], plouf: ["bandpass", 700, 0.45, 0.5], feu: ["lowpass", 500, 0.6, 0.5], aile: ["bandpass", 420, 0.5, 0.35], tonnerre: ["lowpass", 130, 3.4, 1.6], bois: ["bandpass", 320, 0.12, 0.7] };
const PAS = { herbe: ["bandpass", 1700, 0.08, 0.13], pierre: ["bandpass", 900, 0.05, 0.2], neige: ["highpass", 2600, 0.11, 0.1], sable: ["bandpass", 2300, 0.12, 0.09], bois: ["bandpass", 260, 0.07, 0.45], eau: ["bandpass", 800, 0.16, 0.22] };

export class Sons {
	constructor(voulu = true) { this.voulu = voulu; this.nappes = {}; this.chant = 0; }
	// À appeler depuis un toucher ou une touche.
	reveiller() {
		const Audio = globalThis.AudioContext ?? globalThis.webkitAudioContext;
		if (!this.voulu || !Audio) return;
		if (!this.c) {
			const c = this.c = new Audio(), n = c.sampleRate * 2, b = this.souffle = c.createBuffer(1, n, c.sampleRate), d = b.getChannelData(0);
			for (let k = 0; k < n; k++) d[k] = Math.random() * 2 - 1;
			this.tout = c.createGain(); this.tout.gain.value = 0.55; this.tout.connect(c.destination);
			for (const [nom, type, f] of [["vent", "lowpass", 420], ["mer", "lowpass", 620], ["pluie", "highpass", 1500], ["foyer", "bandpass", 240]]) {
				const s = c.createBufferSource(), q = c.createBiquadFilter(), g = c.createGain(); s.buffer = b; s.loop = true; s.playbackRate.value = alea(0.8, 1.1);
				q.type = type; q.frequency.value = f; g.gain.value = 0; s.connect(q).connect(g).connect(this.tout); s.start(); this.nappes[nom] = { g, q };
			}
		}
		if (this.c.state === "suspended") this.c.resume().catch(() => {});
	}
	regler(voulu) { this.voulu = voulu; if (voulu) this.reveiller(); else this.c?.suspend().catch(() => {}); }
	dormir() { this.c?.suspend().catch(() => {}); }
	get pret() { return this.voulu && this.c?.state === "running"; }
	ton(forme, de, a, duree, force, retard = 0) {
		const c = this.c, t = c.currentTime + retard, o = c.createOscillator(), g = c.createGain();
		o.type = forme; o.frequency.setValueAtTime(de, t); if (a !== de) o.frequency.exponentialRampToValueAtTime(a, t + duree);
		g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(force, t + Math.min(0.012, duree / 4)); g.gain.exponentialRampToValueAtTime(0.0008, t + duree);
		o.connect(g).connect(this.tout); o.start(t); o.stop(t + duree + 0.02);
	}
	bruit(type, f, duree, force) {
		const c = this.c, t = c.currentTime, s = c.createBufferSource(), q = c.createBiquadFilter(), g = c.createGain();
		s.buffer = this.souffle; s.loop = true; q.type = type; q.frequency.value = f * alea(0.88, 1.12); q.Q.value = type === "bandpass" ? 1.4 : 0.6;
		g.gain.setValueAtTime(force, t); g.gain.exponentialRampToValueAtTime(0.0008, t + duree); s.connect(q).connect(g).connect(this.tout); s.start(t, Math.random()); s.stop(t + duree + 0.02);
	}
	jouer(nom) { if (!this.pret) return; for (const e of EFFETS[nom] ?? []) this.ton(...e); if (BRUITS[nom]) this.bruit(...BRUITS[nom]); }
	note(f) { if (this.pret) { this.ton("sine", f, f, 1.3, 0.4); this.ton("triangle", f * 2, f * 2, 0.8, 0.12); } }
	pas(sol) { if (this.pret) this.bruit(...PAS[sol]); }
	// Fond sonore : a = { vent, mer, pluie, foyer, nuit, vie } entre 0 et 1, monde, dt en secondes.
	ambiance(dt, monde, a) {
		if (!this.pret) return;
		const t = this.c.currentTime, houle = 0.6 + 0.4 * Math.sin(t * 0.8), rafale = 0.6 + 0.4 * Math.sin(t * 0.23) * Math.sin(t * 0.61);
		for (const [nom, v] of [["vent", a.vent * rafale * 0.2], ["mer", a.mer * houle * 0.3], ["pluie", a.pluie * 0.16], ["foyer", a.foyer * alea(0.15, 0.5)]]) this.nappes[nom].g.gain.setTargetAtTime(v, t, 0.5);
		this.chant -= dt;
		if (this.chant <= 0) {
			this.chant = a.nuit ? alea(0.6, 1.6) : alea(1.5, 6);
			if (Math.random() < a.vie * (1 - a.pluie)) {
				if (a.nuit) for (let k = 0; k < 4; k++) this.ton("sine", 4300, 4300, 0.03, 0.018, k * 0.05); // grillons
				else { const f = alea(2200, 3900), n = 2 + Math.floor(Math.random() * 4); for (let k = 0; k < n; k++) this.ton("sine", f * alea(0.9, 1.1), f * alea(0.8, 1.25), 0.09, 0.03, k * alea(0.1, 0.16)); } // oiseaux
			}
		}
		if (this.sansAir) return;
		this.air ??= { quand: t + 1, k: 0, note: 0 };
		if (this.air.quand < t - 1) this.air.quand = t + 0.2;
		while (this.air.quand < t + 0.4) this.mesure(monde, a.nuit);
	}
	mesure(monde, nuit) { // un pas de l'air : une basse tous les huit temps, une mélodie qui se promène
		const [gamme, base, duree] = GAMMES[monde] ?? GAMMES[PAR_NOM[/[a-z]+$/.exec(monde)]] ?? GAMMES.automne, A = this.air, r = A.quand - this.c.currentTime, note = (n) => base * 2 ** ((gamme[((n % 5) + 5) % 5] + 12 * Math.floor(n / 5)) / 12);
		if (A.k % 8 === 0) { const b = [0, 3, 1, 2][(A.k / 8) % 4]; this.ton("sine", note(b) / 2, note(b) / 2, duree * 7, 0.09, r); this.ton("triangle", note(b + 2) / 2, note(b + 2) / 2, duree * 6, 0.03, r); }
		if (A.k % 64 < 48 && Math.random() < (A.k % 2 ? 0.34 : 0.72)) { A.note = Math.max(-1, Math.min(9, A.note + Math.round(alea(-2.4, 2.4)))); this.ton("triangle", note(A.note), note(A.note), duree * 2.4, nuit ? 0.035 : 0.05, r); }
		A.k++; A.quand += duree;
	}
}
