// Matières vues de près : une pile d'images répétables (voir matieres.py), partagée par tous les mondes.
import * as THREE from "three";

const N = 512;
let pile = null; // gardée en mémoire : on ne la refait pas à chaque monde

export async function chargerMatieres(adresse) {
	if (pile) return;
	const image = await createImageBitmap(await (await fetch(adresse)).blob(), { colorSpaceConversion: "none" });
	const couches = image.height / N, d = new Uint8Array(N * N * 4 * couches);
	const toile = document.createElement("canvas"); toile.width = 2 * N; toile.height = N;
	const c = toile.getContext("2d", { willReadFrequently: true });
	for (let k = 0; k < couches; k++) {
		c.drawImage(image, 0, -k * N);
		const s = c.getImageData(0, 0, 2 * N, N).data, h = new Float32Array(N * N), o = k * N * N * 4;
		let moyenne = 0;
		for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { h[y * N + x] = s[(y * 2 * N + x) * 4]; moyenne += s[(y * 2 * N + N + x) * 4]; }
		moyenne /= N * N;
		for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
			const q = o + (y * N + x) * 4, g = (a, b) => h[(b & (N - 1)) * N + (a & (N - 1))];
			d[q] = Math.max(0, Math.min(255, 128 + (g(x + 1, y) - g(x - 1, y)) * 0.8)); // pente
			d[q + 1] = Math.max(0, Math.min(255, 128 + (g(x, y + 1) - g(x, y - 1)) * 0.8));
			d[q + 2] = Math.min(255, (s[(y * 2 * N + N + x) * 4] / moyenne) * 110); // clarté, 110 = moyenne
			d[q + 3] = h[y * N + x];
		}
		await new Promise((r) => setTimeout(r));
	}
	image.close();
	pile = { d, couches };
}

export function textureMatieres() {
	const t = new THREE.DataArrayTexture(pile.d, N, N, pile.couches);
	t.wrapS = t.wrapT = THREE.RepeatWrapping; t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter;
	t.generateMipmaps = true; t.anisotropy = 8; t.needsUpdate = true;
	return t;
}

// Côté carte graphique. `couche` : roche 0, herbe 1, neige 2, litière 3, sable 4, terre 5, bitume 6,
// bois 7, enduit 8, pierre 9, tissu 10, métal 11.
export const LIRE_MATIERE = `
precision highp sampler2DArray; uniform sampler2DArray matieres;
vec4 fine(vec2 u, float k){ vec4 t=texture(matieres,vec3(u,k)); return vec4(t.rg*2.-1.004,t.b*2.318,t.a); }
// deux tailles mêlées : le motif ne se répète plus à l'œil
vec4 melee(vec2 u, float k){ vec4 a=fine(u,k); if(leger>.5) return a; vec4 b=fine(mat2(.8,-.6,.6,.8)*u*.31+.37,k); return vec4(a.rg+b.rg*.5,a.b*mix(1.,b.b,.55),mix(a.a,b.a,.3)); }
// pente du monde pour une face orientée n : le motif est posé à plat sur la face
struct Mat { vec3 pente; float clair, haut; };
Mat enveloppe(vec3 p, vec3 n, float e, float k){ vec3 h=abs(n); h=pow(h,vec3(6.)); h/=h.x+h.y+h.z; Mat m=Mat(vec3(0.),0.,0.); vec4 t;
	if(h.y>.02){ t=melee(p.xz*e,k); m.pente+=vec3(t.r,0.,t.g)*h.y; m.clair+=t.b*h.y; m.haut+=t.a*h.y; }
	if(h.x>.02){ t=melee(p.zy*e,k); m.pente+=vec3(0.,t.g,t.r)*h.x; m.clair+=t.b*h.x; m.haut+=t.a*h.x; }
	if(h.z>.02){ t=melee(p.xy*e,k); m.pente+=vec3(t.r,t.g,0.)*h.z; m.clair+=t.b*h.z; m.haut+=t.a*h.z; }
	return m; }
`;
