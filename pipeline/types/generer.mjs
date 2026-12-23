/*
	Écrit toute l'API du moteur Roblox pour le vérificateur de Luau (lancé par controler.sh).

	Source : @rbxts/types (licence MIT), tiré de l'API officielle du moteur. Pour suivre une nouvelle
	version de Roblox : changer son numéro dans package.json.
	Ce qui est flou reste libre (`any`) : un objet trouvé par son nom, un tableau d'options, un
	argument quelconque. Une erreur signalée est donc une vraie contradiction, pas un doute.
*/
import { readFileSync } from "node:fs";
import ts from "typescript";

const lire = (f) =>
	ts.createSourceFile(f, readFileSync(new URL(`node_modules/@rbxts/types/include/${f}`, import.meta.url), "utf8"), ts.ScriptTarget.Latest, true).statements;

const K = ts.SyntaxKind;
const MOTS = new Set(["and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while"]);
// Constructeurs et types de données gardés avec leurs membres ; les autres interfaces valent `any`.
const DONNEES = ["Axes", "BrickColor", "CatalogSearchParams", "CFrame", "Color3", "ColorSequence", "ColorSequenceKeypoint", "Content", "DateTime", "Faces", "FloatCurveKey", "Font", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "OverlapParams", "PathWaypoint", "PhysicalProperties", "Random", "Ray", "RaycastParams", "RaycastResult", "RBXScriptConnection", "Rect", "Region3", "Region3int16", "TweenInfo", "UDim", "UDim2", "Vector2", "Vector2int16", "Vector3", "Vector3int16"];
// Ce que Roblox déclare abandonné n'existe pas ici, donc se signale. Exception : l'ancien filtre de
// RaycastParams, encore accepté ; son remplaçant (IncludeInstances) est trop récent pour s'y fier sans essai.
const TOLEREES = new Set(["FilterType", "FilterDescendantsInstances"]);
const OPERATIONS = {
	Vector3: { add: "Vector3", sub: "Vector3", mul: "Vector3 | number", div: "Vector3 | number", idiv: "Vector3 | number", unm: "" },
	Vector2: { add: "Vector2", sub: "Vector2", mul: "Vector2 | number", div: "Vector2 | number", idiv: "Vector2 | number", unm: "" },
	UDim2: { add: "UDim2", sub: "UDim2", unm: "" },
	Vector3int16: { add: "Vector3int16", sub: "Vector3int16", mul: "Vector3int16", div: "Vector3int16" },
	UDim: { add: "UDim", sub: "UDim", unm: "" },
	CFrame: { add: "Vector3", sub: "Vector3" },
};
const BIBLIOTHEQUE = `
declare game: DataModel
declare workspace: Workspace
declare script: any
declare shared: any
declare function require(module: any): any
declare function tick(): number
declare function time(): number
declare function warn(...: any): ()
declare task: {
	spawn: (f: any, ...any) -> thread,
	defer: (f: any, ...any) -> thread,
	delay: (secondes: number, f: any, ...any) -> thread,
	wait: (secondes: number?) -> number,
	cancel: (fil: thread) -> (),
	synchronize: () -> (),
	desynchronize: () -> (),
}`;

const interfaces = new Map();
const enums = [];
const fichiers = ["roblox.d.ts", "generated/enums.d.ts", "generated/None.d.ts"].map(lire);
for (const s of fichiers.flat()) {
	if (s.kind === K.InterfaceDeclaration) {
		const deja = interfaces.get(s.name.text);
		interfaces.set(s.name.text, { herite: deja?.herite ?? s.heritageClauses?.[0].types[0].expression.text, membres: [...(deja?.membres ?? []), ...s.members] });
	} else if (s.kind === K.ModuleDeclaration && s.name.text === "Enum") {
		for (const e of s.body.statements) {
			if (e.kind === K.ModuleDeclaration) {
				enums.push([e.name.text, e.body.statements.filter((x) => x.kind === K.InterfaceDeclaration).map((x) => x.name.text)]);
			}
		}
	}
}
const nomsEnums = new Set(enums.map((e) => e[0]));
const estClasse = (n) => n === "RBXObject" || n === "Instance" || (interfaces.get(n)?.herite ? estClasse(interfaces.get(n).herite) : false);
const classes = [...interfaces.keys()].filter(estClasse);
const types = new Set([...classes, ...DONNEES]);

function unir(noeuds, retour) {
	const t = [...new Set(noeuds.map((n) => traduire(n, retour)))];
	if (t.includes("any")) return "any";
	const pleins = t.filter((x) => x !== "nil");
	// Une valeur rendue « ou rien » est supposée présente : seul le type compte ici.
	const u = pleins.filter((x) => x !== "()").join(" | ");
	return t.length === pleins.length || retour ? u || "nil" : `(${u})?`;
}

function traduire(n, retour = false) {
	if (!n) return "any";
	switch (n.kind) {
		case K.NumberKeyword: return "number";
		case K.StringKeyword: return "string";
		case K.BooleanKeyword: case K.TypePredicate: return "boolean";
		case K.VoidKeyword: return "()";
		case K.UndefinedKeyword: return "nil";
		case K.ParenthesizedType: return traduire(n.type, retour);
		case K.ArrayType: return `{ ${traduire(n.elementType)} }`;
		case K.UnionType: return unir(n.types, retour);
		case K.LiteralType:
			return { [K.StringLiteral]: "string", [K.NumericLiteral]: "number", [K.TrueKeyword]: "boolean", [K.FalseKeyword]: "boolean", [K.NullKeyword]: "nil" }[n.literal.kind] ?? "any";
		case K.FunctionType: return `(${parametres(n.parameters)}) -> ${traduire(n.type, true)}`;
		case K.TypeReference: break;
		default: return "any";
	}
	const nom = n.typeName.getText().replace(/^globalThis\./, "");
	const [a] = n.typeArguments ?? [];
	if (nom.startsWith("Enum.")) return nomsEnums.has(nom.slice(5)) ? `Enum${nom.slice(5)}` : "any";
	if (nom === "CastsToEnum") return `${traduire(a)} | string | number`;
	if (nom === "Array" || nom === "ReadonlyArray") return `{ ${traduire(a)} }`;
	if (nom === "LuaTuple" && a?.kind === K.TupleType) return `(${a.elements.map((e) => traduire(e.type ?? e, true)).join(", ")})`;
	if (nom === "RBXScriptSignal") return `RBXScriptSignal<${a?.kind === K.FunctionType ? `(${a.parameters.map((p) => (p.dotDotDotToken ? "...any" : objet(p.type))).join(", ")})` : "...any"}>`;
	if (["ContentId", "BinaryString", "SharedString", "ProtectedString"].includes(nom)) return "string";
	if (nom === "Instance") return retour ? "any" : "Instance";
	return types.has(nom) ? nom : "any";
}
// Un objet reçu dont on ne sait que « c'est une Instance » : son genre réel dépend du jeu.
const objet = (t) => (traduire(t, true).replace(/^\{ Instance \}$/, "{ any }"));

function parametres(liste, methode = false) {
	return liste
		.filter((p) => p.name.getText() !== "this")
		.map((p) => {
			if (p.dotDotDotToken) return `...${methode ? ": " : ""}${p.type?.kind === K.TypeReference ? traduire(p.type.typeArguments?.[0]) : "any"}`;
			const t = traduire(p.type);
			const nom = p.name.getText();
			return `${MOTS.has(nom) ? `_${nom}` : nom}: ${p.questionToken && !t.endsWith("?") && t !== "any" ? `(${t})?` : t}`;
		})
		.join(", ");
}

function membres(liste) {
	const surcharges = new Map();
	const lignes = [];
	for (const m of liste) {
		const nom = m.name?.getText().replace(/^"|"$/g, "");
		if (!nom || (ts.getJSDocDeprecatedTag(m) && !TOLEREES.has(nom)) || nom.startsWith("_nominal") || !/^\w+$/.test(nom)) continue;
		const lecture = m.modifiers?.some((x) => x.kind === K.ReadonlyKeyword);
		if (m.kind === K.MethodSignature || m.type?.kind === K.FunctionType) {
			const f = m.type?.kind === K.FunctionType ? m.type : m;
			if (m.kind === K.PropertySignature && !m.type.parameters.some((p) => p.name.getText() === "this")) {
				lignes.push(`\t${nom}: any`); // fonction de rappel à définir (OnServerInvoke…)
			} else {
				surcharges.set(nom, [...(surcharges.get(nom) ?? []), f]);
			}
		} else if (m.kind === K.PropertySignature && !MOTS.has(nom)) {
			lignes.push(`\t${lecture ? "read " : ""}${nom}: ${m.questionToken ? "any" : traduire(m.type, lecture)}`);
		}
	}
	for (const [nom, fs] of surcharges) {
		const p = parametres(fs[0].parameters, true);
		if (nom === "Clone") lignes.push("\tfunction Clone(self): any");
		else if (fs.length > 1) /* surchargée : libre */ lignes.push(`\tfunction ${nom}(self, ...: any): any`);
		else lignes.push(`\tfunction ${nom}(self${p ? `, ${p}` : ""}): ${objet(fs[0].type)}`);
	}
	return lignes;
}

const sortie = [
	"type RBXScriptSignal<T...> = {\n\tConnect: (self: any, f: (T...) -> ...any) -> RBXScriptConnection,\n\tConnectParallel: (self: any, f: (T...) -> ...any) -> RBXScriptConnection,\n\tOnce: (self: any, f: (T...) -> ...any) -> RBXScriptConnection,\n\tWait: (self: any) -> T...,\n}",
	"declare extern type EnumItem with\n\tread Name: string\n\tread Value: number\n\tread EnumType: any\n\tfunction IsA(self, nom: string): boolean\nend",
];
const bloc = (nom, herite, lignes) => sortie.push(`declare extern type ${nom}${herite ? ` extends ${herite}` : ""} with\n${lignes.join("\n")}\nend`);
for (const [nom, choix] of enums) {
	bloc(`Enum${nom}`, "EnumItem", []);
	bloc(`Liste${nom}`, null, [...choix.map((c) => `\tread ${c}: Enum${nom}`), `\tfunction GetEnumItems(self): { Enum${nom} }`, `\tfunction FromName(self, nom: string): Enum${nom}`, `\tfunction FromValue(self, valeur: number): Enum${nom}`]);
}
sortie.push(`declare Enum: {\n${enums.map(([n]) => `\tread ${n}: Liste${n},`).join("\n")}\n}`);
for (const nom of DONNEES) {
	const lignes = membres(interfaces.get(nom).membres);
	for (const [op, autre] of Object.entries(OPERATIONS[nom] ?? {})) {
		lignes.push(`\tfunction __${op}(self${autre && `, autre: ${autre}`}): ${nom}`);
	}
	if (nom === "CFrame") lignes.push("\t__mul: ((CFrame, CFrame) -> CFrame) & ((CFrame, Vector3) -> Vector3)");
	bloc(nom, null, lignes);
}
const AJOUTS = {
	Instance: ["\tread Changed: RBXScriptSignal<...any>"],
	// Objets rangés là par Roblox ou par nos scripts, lus par leur nom.
	Player: ["\tread PlayerGui: PlayerGui"],
	Workspace: ["\tread Monde: any", "\tread MapIlesCelestes: any"],
	Lighting: ["\tread Technology: any"], // interdite aux scripts ; lue sous pcall par les essais réels
	ReplicatedStorage: ["\t[string]: any"],
	ServerStorage: ["\t[string]: any"],
};
const faites = new Set();
const cles = (nom) => interfaces.get(nom).membres.map((m) => m.name.getText().replace(/"/g, "")).filter((n) => classes.includes(n));
function classe(nom) {
	if (faites.has(nom)) return;
	faites.add(nom);
	const { herite, membres: m } = interfaces.get(nom);
	if (herite && estClasse(herite)) classe(herite);
	bloc(nom, estClasse(herite ?? "") ? herite : null, [...membres(m), ...(AJOUTS[nom] ?? [])]);
}
classes.forEach(classe);

// Le résultat dépend du nom donné : main.rs réécrit « Instance.new("Part" » en « _creer.Part( »
// et « game:GetService("Players") » en « _services.Players », décrits ici.
sortie.push(`declare Instance: {\n\tnew: (nom: string, parent: Instance?) -> any,\n\tfromExisting: (Instance) -> any,\n}`);
sortie.push(`declare _creer: {\n${cles("CreatableInstances").map((c) => `\t${c}: (parent: Instance?) -> ${c},`).join("\n")}\n}`);
sortie.push(`declare _services: {\n${cles("Services").map((c) => `\t${c}: ${c},`).join("\n")}\n}`);
// Constructeurs : `new` et fonctions rangées sous le nom du type.
for (const nom of DONNEES) {
	const c = interfaces.get(`${nom}Constructor`)?.membres;
	const seul = fichiers[0].find((s) => s.kind === K.TypeAliasDeclaration && s.name.text === `${nom}Constructor`);
	const parNom = new Map();
	const ajouter = (n, f) => parNom.set(n, [...(parNom.get(n) ?? []), f]);
	if (seul) ajouter("new", seul.type);
	const lignes = [];
	for (const m of c ?? []) {
		if (m.kind === K.ConstructSignature) ajouter("new", m);
		else if (m.kind === K.MethodSignature) ajouter(m.name.getText(), m);
		else if (m.type?.kind === K.FunctionType) ajouter(m.name.getText(), m.type);
		else if (m.kind === K.PropertySignature) lignes.push(`\tread ${m.name.getText()}: ${traduire(m.type)},`);
	}
	for (const [n, fs] of parNom) {
		lignes.push(`\t${n}: ${fs.map((f) => `((${parametres(f.parameters)}) -> ${f.typeParameters && nom !== "BrickColor" ? "any" : types.has(nom) && n === "new" ? nom : traduire(f.type, true)})`).join(" & ")},`);
	}
	if (lignes.length) sortie.push(`declare ${nom}: {\n${lignes.join("\n")}\n}`);
}
sortie.push(BIBLIOTHEQUE.trim());
process.stdout.write(`${sortie.join("\n")}\n`);
