--[[
	Grille de qualité avant sortie d'un jeu de la Fabrique.

	Usage : lune run fabrique/qualite -- <nom-du-jeu> [--sans-apercu]

	Deux parties, écrites dans jeux/<nom>-sortie.md :
	1. ce que la machine vérifie seule (rapport du validateur, rythme de la partie…) ;
	2. ce que seul un humain peut juger en jouant dans Roblox Studio. Une case cochée
	   ([x]) ou une note écrite au bout d'une ligne restent quand on relance la commande.

	Verdict : « À CORRIGER » (code de sortie 1), « À ESSAYER » (la machine n'a plus rien à
	redire, il reste à jouer) ou « PRÊT ». Un verdict ne promet pas des joueurs : il dit
	seulement que rien de connu ne manque.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local assemblage = require("./lib/assemblage")
local equilibrage = require("./lib/equilibrage")

local nom, sansApercu = nil, false
for _, argument in process.args do
	if argument == "--sans-apercu" then
		sansApercu = true
	elseif argument ~= "--" then
		nom = argument
	end
end
if not nom then
	print("Usage : lune run fabrique/qualite -- <nom-du-jeu>")
	process.exit(2)
end

local function lireJson(chemin: string): any
	return if fs.isFile(chemin) then serde.decode("json", fs.readFile(chemin)) else nil
end

local jeu = nil
for _, element in lireJson("jeux/catalogue.json") or {} do
	if element.nom == nom then
		jeu = element
	end
end
if not jeu then
	print(`✖ « {nom} » n'est pas dans jeux/catalogue.json`)
	process.exit(2)
end

--------------------------------------------------------------------------------
-- 1. Contrôles automatiques
--------------------------------------------------------------------------------

local controles = {} -- { nom, valeur, attendu, ok }
local function controler(intitule: string, valeur: string, attendu: string, ok: boolean)
	table.insert(controles, { nom = intitule, valeur = valeur, attendu = attendu, ok = ok })
end

local rapport = lireJson(`reports/{nom}.json`)
if rapport then
	local r, a, s = rapport.resume, rapport.accessibilite, rapport.statistiques
	controler(
		"Erreurs et avertissements du validateur",
		`{r.erreur} et {r.avertissement}`,
		"0 et 0",
		r.erreur + r.avertissement == 0
	)
	controler(
		"Objets à ramasser atteignables",
		`{a.collectiblesAccessibles} / {a.collectiblesTotal}`,
		"tous",
		a.collectiblesAccessibles == a.collectiblesTotal
	)
	controler("Pièces (fluidité sur téléphone)", tostring(s.pieces), "moins de 4000", s.pieces < 4000)
	controler("Lumières avec ombres (coûteuses)", tostring(s.lumieresAvecOmbres), "0", s.lumieresAvecOmbres == 0)
else
	controler("Rapport du validateur", "absent", `lancer ./pipeline/run.sh maps/{nom}.lua`, false)
end

if jeu.format == "evolution" then
	local regles = equilibrage.charger(assemblage.reglesEvolution(jeu.etapes, jeu.theme, "fabrique/gabarits"))
	for _, critere in equilibrage.juger(equilibrage.simuler(regles)) do
		controler(critere.nom .. " (simulé)", critere.valeur, critere.attendu, critere.ok)
	end
else
	controler("Étapes", tostring(jeu.etapes), "8 au moins", jeu.etapes >= 8)
end
if not sansApercu then
	local apercu = fs.isFile(`jeux/apercus/{nom}.jpg`)
	controler("Aperçu en images", if apercu then "présent" else "absent", "présent", apercu)
end

local machine = true
for _, c in controles do
	machine = machine and c.ok
end

--------------------------------------------------------------------------------
-- 2. Ce que seul un humain peut vérifier
--------------------------------------------------------------------------------

local HUMAIN = {
	"L'image est nette et lisible, ni trop sombre ni trop lumineuse",
	"En arrivant, je comprends quoi faire en moins de 10 secondes sans explication",
	"Aucune erreur rouge dans la fenêtre Output pendant 10 minutes de jeu",
	"Les sons sont supportables au bout de 10 minutes",
	"Sur téléphone (Studio : Device Emulator), les boutons se lisent et ne se chevauchent pas",
	"Une chute me ramène au bon endroit",
	"Quelqu'un d'autre a joué 10 minutes et avait envie de continuer",
}
if jeu.format == "evolution" then
	table.insert(HUMAIN, 3, "Quand j'évolue, le personnage grandit sans être projeté ni coincé dans le sol")
	table.insert(HUMAIN, 4, "Le portail me bloque, puis s'ouvre quand j'ai assez de puissance")
	table.insert(HUMAIN, 5, "Renaître me remet au départ, et je progresse nettement plus vite ensuite")
else
	table.insert(HUMAIN, 3, "Je franchis les 3 premières étapes sans m'énerver, et la fin me résiste un peu")
	table.insert(HUMAIN, 4, "Les barres tournantes et le tapis roulant font ce qu'on attend d'eux")
end

local experience = lireJson("pipeline/experience.json")
local propre = experience and experience.jeux and experience.jeux[nom]

local fichier = `jeux/{nom}-sortie.md`
local coches, notes = {}, {} -- [point] = vrai si coché / texte ajouté après le point
if fs.isFile(fichier) then
	for _, ligne in string.split(fs.readFile(fichier), "\n") do
		local marque, texte = string.match(ligne, "^%- %[([xX ])%] (.+)$")
		for _, point in HUMAIN do
			if texte and string.sub(texte, 1, #point) == point then
				coches[point] = marque ~= " "
				notes[point] = string.sub(texte, #point + 1)
			end
		end
	end
end
local reste = 0
for _, texte in HUMAIN do
	if not coches[texte] then
		reste += 1
	end
end

--------------------------------------------------------------------------------
-- Verdict et fichier
--------------------------------------------------------------------------------

local verdict
if not machine then
	verdict = "À CORRIGER : un contrôle automatique au moins ne passe pas."
elseif reste > 0 then
	verdict = `À ESSAYER : tous les contrôles automatiques passent, il reste {reste} point(s) à vérifier en jouant.`
elseif not propre then
	verdict =
		"À ESSAYER : tout est vérifié, il manque la page Roblox de ce jeu (JOUR-J.md, étape « Créer la page »)."
else
	verdict = "PRÊT : publier reste une décision du propriétaire."
end

local lignes = {
	`# Sortie de « {jeu.titre} »`,
	"",
	`**Verdict : {verdict}**`,
	"",
	`Écrit par \`lune run fabrique/qualite -- {nom}\`. Fiche du jeu : [\`{nom}.md\`]({nom}.md) · déroulé de la journée : [\`JOUR-J.md\`](../JOUR-J.md).`,
	"",
	"## Vérifié par la machine",
	"",
	"| | Contrôle | Mesuré | Attendu |",
	"|---|---|---|---|",
}
for _, c in controles do
	table.insert(lignes, `| {if c.ok then "✔" else "✖"} | {c.nom} | {c.valeur} | {c.attendu} |`)
end
table.insert(lignes, "")
if jeu.format == "evolution" then
	table.insert(
		lignes,
		"Les durées sont simulées avec les vraies règles du jeu et un joueur prudent (1,2 orbe par seconde). Un joueur rapide ira jusqu'à deux fois plus vite. Les valeurs attendues sont des choix du projet, pas des chiffres de Roblox."
	)
	table.insert(lignes, "")
end
for _, ligne in
	{
		"## À vérifier en jouant dans Roblox Studio",
		"",
		"Remplacer `[ ]` par `[x]` quand c'est bon ; écrire au bout de la ligne ce qui ne va pas.",
		"",
	}
do
	table.insert(lignes, ligne)
end
for _, texte in HUMAIN do
	table.insert(lignes, `- [{if coches[texte] then "x" else " "}] {texte}{notes[texte] or ""}`)
end
for _, ligne in
	{
		"",
		"## Page Roblox",
		"",
		if propre
			then `Reliée : place {propre.placeId} (univers {propre.universeId}).`
			else "Pas encore créée. Tant que ce jeu n'a pas sa page, le publier est refusé : il remplacerait un autre jeu.",
		"",
	}
do
	table.insert(lignes, ligne)
end
fs.writeFile(fichier, table.concat(lignes, "\n"))

print(`▶ Qualité de « {jeu.titre} » ({nom})`)
for _, c in controles do
	print(`  {if c.ok then "✔" else "✖"} {c.nom} : {c.valeur} (attendu : {c.attendu})`)
end
print(`  … {#HUMAIN - reste} / {#HUMAIN} points vérifiés en jouant`)
print(`Verdict : {verdict}`)
print(`→ {fichier}`)
process.exit(if machine then 0 else 1)
