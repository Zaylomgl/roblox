// Planche des animaux et personnages, un de chaque sorte :
//   lune run mondes/apercu/creatures && node mondes/apercu/creatures.mjs   → build/creatures.jpg
//   node mondes/apercu/creatures.mjs objets   → build/objets.jpg
// Grands monuments, chacun bâti seul :
//   lune run mondes/apercu/monuments && node mondes/apercu/creatures.mjs monuments   → build/monuments.jpg
// Celles de la fabrique :
//   lune run mondes/apercu/creatures bestiaire && node mondes/apercu/creatures.mjs mondes/apercus/bestiaire.jpg 4 1600x1500
// Mêmes modèles que dans le jeu (moteur/Chair), dessinés hors de Roblox.
import { createServer } from "node:http";
import { existsSync } from "node:fs";
import { readFile } from "node:fs/promises";
import { createRequire } from "node:module";
const { chromium } = createRequire(new URL("../../fabrique/apercu/", import.meta.url))("playwright");
const args = process.argv.slice(2);
const FORMATS = { creatures: [7, "2100x1500"], objets: [9, "2100x2700"], monuments: [4, "2000x2000"] };
const NOM = FORMATS[args[0]] ? args.shift() : "creatures";
const [sortie = `build/${NOM}.jpg`, COLONNES = FORMATS[NOM][0], taille = FORMATS[NOM][1]] = args;
const [width, height] = taille.split("x").map(Number);
const THREE = "fabrique/apercu/node_modules/three/build/";
const html=`<body style=margin:0><script type=importmap>{"imports":{"three":"/three.js"}}</script><script type=module>
import * as THREE from "three"; const D=await (await fetch("/creatures.json")).json(); const r=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true}); r.setSize(innerWidth,innerHeight); r.shadowMap.enabled=true; r.shadowMap.type=THREE.PCFSoftShadowMap; r.toneMapping=THREE.ACESFilmicToneMapping; document.body.append(r.domElement); r.setScissorTest(true);
const NOM="${NOM}", C=${COLONNES}, R=Math.ceil(D.length/C), W=innerWidth/C, H=innerHeight/R;
D.forEach((ms,i)=>{ const s=new THREE.Scene(); s.background=new THREE.Color(0x9fb4c4); s.add(new THREE.HemisphereLight(0xdfe9ff,0x6a6a50,1.6)); const g=new THREE.Group(); for(const m of ms){ const b=new THREE.BufferGeometry(); b.setAttribute("position",new THREE.Float32BufferAttribute(m.p,3)); b.setAttribute("normal",new THREE.Float32BufferAttribute(m.n,3)); b.setAttribute("color",new THREE.Float32BufferAttribute(m.k.map(v=>Math.pow(v,2.2)),3)); b.setIndex(m.t.map(v=>v-1)); const lueur=m.m==="Neon"; const o=new THREE.Mesh(b,lueur?new THREE.MeshBasicMaterial({vertexColors:true}):new THREE.MeshStandardMaterial({vertexColors:true,roughness:m.m==="Glass"?.15:m.m==="Metal"?.4:.8,metalness:m.m==="Metal"?.25:0,transparent:m.a>0,opacity:1-(m.a||0)})); o.castShadow=o.receiveShadow=!lueur; g.add(o);} s.add(g); const P=new THREE.Box3().setFromObject(g), q=P.getCenter(new THREE.Vector3()); g.position.set(-q.x,NOM==="objets"?-P.min.y:0,-q.z);
 const B=new THREE.Box3().setFromObject(g), c=B.getCenter(new THREE.Vector3()), z=B.getSize(new THREE.Vector3()).length(); const sol=new THREE.Mesh(new THREE.PlaneGeometry(400,400),new THREE.MeshStandardMaterial({color:0x7d8a62})); sol.rotation.x=-Math.PI/2; sol.receiveShadow=true; sol.position.y=NOM==="creatures"?Math.min(0,B.min.y):0; s.add(sol);
 const l=new THREE.DirectionalLight(0xfff0d8,3); l.position.set(c.x-z,c.y+z*1.3,c.z-z*.8); l.target.position.copy(c); s.add(l.target); l.castShadow=true; l.shadow.mapSize.set(2048,2048); Object.assign(l.shadow.camera,{left:-z,right:z,top:z,bottom:-z,far:z*6}); l.shadow.normalBias=z*.004; s.add(l);
 const a=0.65; const cam=new THREE.PerspectiveCamera(28,W/H,.05,1000); const d=z*1.75; cam.position.set(c.x+Math.sin(a+Math.PI)*d*-1,c.y+d*.22,c.z-Math.cos(a)*d); cam.lookAt(c); const x=(i%C)*W,y=(R-1-Math.floor(i/C))*H; r.setViewport(x,y,W,H); r.setScissor(x,y,W,H); r.render(s,cam); }); document.title="fini";</script>`;
const serveur = createServer(async (q, s) => {
	if (q.url === "/") { s.setHeader("content-type", "text/html"); return s.end(html); }
	if (q.url === "/creatures.json") return s.end(await readFile(`build/${NOM}.json`));
	s.setHeader("content-type", "text/javascript");
	const f = THREE + (q.url === "/three.js" ? "three.module.js" : q.url.slice(1));
	s.end(existsSync(f) ? await readFile(f) : "");
}).listen(0);
const nav = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-unsafe-swiftshader"] });
const page = await nav.newPage({ viewport: { width, height } });
page.on("pageerror", (e) => { console.error(e.message); process.exit(1); });
await page.goto(`http://127.0.0.1:${serveur.address().port}/`);
await page.waitForFunction(() => document.title === "fini", null, { timeout: 200000 });
await page.screenshot({ path: sortie, quality: 86, type: "jpeg", timeout: 100000 });
await nav.close(); serveur.close();
console.log(`✔ ${sortie}`);
