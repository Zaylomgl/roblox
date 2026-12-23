// Lit un monde emballé par emballer.mjs.
import { MeshoptDecoder as rapide } from "./meshopt_decoder.js";

// Certains hébergements interdisent WebAssembly : la version tout en JavaScript, plus lente, prend le relais.
const permis = rapide.supported ? rapide.ready.then(() => true, () => false) : false;
async function decodeur() {
	if (await permis) return rapide;
	return (await import("./meshopt_decoder_reference.js")).MeshoptDecoder;
}

// Reçoit le fichier morceau par morceau, pour montrer où en est le téléchargement.
async function recevoir(adresse, attendu, avance) {
	const reponse = await fetch(adresse);
	if (!reponse.ok) throw new Error(`le fichier du monde ne répond pas (${reponse.status})`);
	if (!reponse.body?.getReader) return reponse.arrayBuffer();
	const lecteur = reponse.body.getReader(), morceaux = [];
	let recu = 0;
	for (;;) {
		const { done, value } = await lecteur.read();
		if (done) break;
		morceaux.push(value);
		recu += value.length;
		avance(Math.min(1, recu / attendu));
	}
	const tout = new Uint8Array(recu);
	let p = 0;
	for (const m of morceaux) { tout.set(m, p); p += m.length; }
	return tout.buffer;
}

export async function lireMonde(adresse, attendu, avance) {
	const [tampon, MeshoptDecoder] = await Promise.all([recevoir(adresse, attendu, avance), decodeur()]);
	const n = new DataView(tampon).getUint32(0, true), base = 4 + n;
	const E = JSON.parse(new TextDecoder().decode(new Uint8Array(tampon, 4, n)));
	const octets = (r) => new Uint8Array(tampon, base + r.o, r.l);
	return {
		E,
		sommets(r) { const d = new Uint8Array(r.n * r.p); if (r.n) MeshoptDecoder.decodeVertexBuffer(d, r.n, r.p, octets(r)); return d; },
		faces(r) { const d = new Uint8Array(r.n * r.p); MeshoptDecoder.decodeIndexBuffer(d, r.n, r.p, octets(r)); return r.p === 2 ? new Uint16Array(d.buffer) : new Uint32Array(d.buffer); },
		image: (r) => createImageBitmap(new Blob([octets(r)], { type: "image/webp" }), { premultiplyAlpha: "none", colorSpaceConversion: "none" }),
	};
}
