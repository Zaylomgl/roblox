--[[
	Compose un monde complet à partir d'un paysage, d'un mode de jeu et d'une graine :
	  1. le relief et le sol, écrits en toutes lettres
	  2. les lieux et les sentiers, cherchés sur ce relief (modes/<mode>.luau)
	  3. les textes : titre, page Roblox, histoire
	  4. les photos (cadrage.luau) : elles servent aussi de note de beauté
	  5. des contrôles : un monde impraticable ou sans belle vue est refusé, avec la raison
	Une graine donne toujours le même monde. L'appelant essaie la graine suivante après un refus.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local cadrage = require("./cadrage")
local carte = require("./carte")
local ecrire = require("./ecrire")
local monde = require("../lib/monde")
local reliefs = require("./reliefs")
local sol = require("./sol")
local tirage = require("./tirage")
local voyage = require("../lib/voyage")

local C = {}

C.MODES = { "exploration", "oeufs", "peche", "mine", "nuits", "jardin", "refuge" }
-- Notes minimales (voir cadrage.luau) de la meilleure photo, et de l'affiche, qui a moins de choix :
-- ses personnages doivent tenir debout, au soleil et sans arbre devant.
C.NOTE, C.AFFICHE = 2.2, 1.85

local function lister(dossier: string): { string }
	local r = {}
	for _, f in fs.readDir(dossier) do
		table.insert(r, (string.gsub(f, "%.luau$", "")))
	end
	table.sort(r)
	return r
end
C.PAYSAGES = lister("mondes/fabrique/biomes")

function C.paysage(nom: string)
	return require("./biomes/" .. nom)
end

function C.mode(nom: string)
	return require("./modes/" .. nom)
end

function C.titres(mode: string, paysage: string): { string }
	local m = C.mode(mode)
	return m.titres({ B = C.paysage(paysage), contenu = m.contenus and m.contenus[paysage] })
end

-- Ce que l'on sait composer : un mode de jeu ne va qu'aux paysages qui ont leur contenu (contenus/).
function C.possibles(): { { mode: string, paysage: string } }
	local r = {}
	for _, m in C.MODES do
		local contenus = C.mode(m).contenus
		for _, p in C.PAYSAGES do
			if not contenus or contenus[p] then
				table.insert(r, { mode = m, paysage = p })
			end
		end
	end
	return r
end

local function executer(source: string)
	return luau.load(source, { codegenEnabled = true, injectGlobals = true })()
end

--[[
	`d` : { nom, paysage, mode, graine, relief?, titre?, numero? }
	Rend { source, def, R, mesures } ou nil et la raison du refus.
]]
function C.composer(d)
	local B, mode = C.paysage(d.paysage), C.mode(d.mode)
	local contenu = mode.contenus and mode.contenus[d.paysage]
	if mode.contenus and not contenu then
		return nil, `le mode {d.mode} n'a pas de contenu pour {d.paysage} (mondes/fabrique/contenus/{d.mode}.luau)`
	end
	local T = tirage(d.graine)
	local ctx = {
		B = B,
		contenu = contenu,
		T = T,
		graine = d.graine,
		carte = carte,
		reliefs = reliefs,
		sol = sol,
		cote = T.signe(), -- l'affiche en miroir ou non : deux mondes voisins ne se ressemblent pas
	}
	function ctx.dehors(R, cadre, devant, cote)
		return cadrage.dehors(R, cadre, devant, cote * ctx.cote)
	end
	-- tirer même si le relief est imposé : la suite des tirages reste la même, donc le même monde
	local tire = T.choix(mode.reliefs(ctx))
	ctx.relief = d.relief or tire
	local relief = mode.relief(ctx)
	local entete = if relief.entete then relief.entete .. "\n" else ""
	ctx.brut = function() -- relief nu, avant les lieux et les sentiers
		return monde.Relief.nouveau({
			graine = d.graine,
			taille = mode.taille,
			mer = relief.mer or 0,
			ravines = relief.ravines,
			falaises = relief.falaises,
			forme = executer(`{entete}return {relief.forme}`),
			matiere = function()
				return "Grass"
			end,
		})
	end

	local def, mesures = mode.composer(ctx)
	if not def then
		return nil, mesures
	end
	def.nom, def.mode, def.graine, def.taille = d.nom, d.mode, d.graine, mode.taille
	local titre = T.choix(mode.titres(ctx)) -- toujours tiré : un titre imposé ne change pas le reste du monde
	def.titre = d.titre or titre
	def.titres = { B.couleursTitre[1], B.couleursTitre[2] }
	def.emoji = def.emoji or B.emoji
	def.fabrique = { paysage = d.paysage, relief = ctx.relief, version = 2, numero = d.numero }
	def.forme, def.matiere, def.foret = ecrire.code(relief.forme), ecrire.code(def.matiere), ecrire.code(def.foret)
	def.ravines, def.falaises = relief.ravines, relief.falaises
	def.bloc = if B.sol.roche[1] ~= "Rock" then B.sol.roche[1] else nil -- rochers tombés au pied des parois
	for _, cle in
		{
			"sousSol",
			"solChemin",
			"herbeVillage",
			"mailleArbres",
			"nature",
			"style",
			"eau",
			"climat",
			"prenoms",
			"plume",
		}
	do
		def[cle] = if def[cle] == nil then B[cle] else def[cle]
	end
	def.especes, def.couleurs = def.especes or B.especes, def.couleurs or B.couleurs
	def.plantes, def.faune, def.aurore = def.plantes or B.plantes, B.faune, B.aurore
	def.lumiere = table.clone(def.lumiere or T.choix(B.lumieres))
	if mode.brume then -- un mode dont le spectacle est loin demande un air plus clair
		def.lumiere.atmosphere = table.clone(def.lumiere.atmosphere)
		def.lumiere.atmosphere.brume *= mode.brume
		def.lumiere.atmosphere.densite = math.round(def.lumiere.atmosphere.densite * 85) / 100
	end

	local commentaire = `--[[ {def.titre} : monde écrit par la fabrique (mondes/fabrique/), et libre d'être retouché.\n`
		.. `	Le refaire : lune run mondes/fabriquer --paysage={d.paysage} --mode={d.mode} --relief={ctx.relief} --graine={d.graine} --nom={d.nom} --titre="{def.titre}"\n]]`
	local function source()
		return ecrire.definition(def, commentaire, relief.entete)
	end

	-- Le monde fini, avec ses arbres : on compte ce qui existe vraiment.
	local R = monde.Relief.nouveau(executer(source()))
	local m = monde.Parcours.merveilles(R)
	def.grottes, def.arches = #R.grottes, #R.arches
	mesures.grottes, mesures.arches, mesures.sommets = #R.grottes, #R.arches, #m.sommets

	local portes = {}
	for _, course in monde.Parcours.courses(R) do
		table.insert(portes, course.portes[1])
	end
	local sujets, places = mode.sujets(ctx, def), {}
	for _, s in sujets.miniature do
		table.insert(places, { s[2], s[3] })
	end
	local cadres, vue = cadrage.choisir(R, carte.nouvelle(R), cadrage.soleil(def.lumiere), portes, {
		vedettes = mode.vedettes,
		vues = mode.vues and mode.vues(ctx),
		affiches = mode.affiches and mode.affiches(ctx, R),
		cables = voyage.chercherTyros(R, def.tyroliennes),
		ras = mode.ras,
		cote = ctx.cote,
		places = places,
		fosse = mode.fosse and mode.fosse(ctx),
	})
	mesures.arbres = vue.nbArbres
	if #cadres < 4 or (cadres[1].genre ~= "sol" and cadres[1].genre ~= "affiche") then
		return nil, "pas assez de points de vue"
	end
	mesures.photo, mesures.photos = cadres[1].note, {}
	def.photos = {}
	for _, k in cadres do
		table.insert(def.photos, { photo = k.cadre })
		table.insert(mesures.photos, `{k.lieu} {string.format("%.2f", k.note)}`)
	end
	-- note de beauté : l'affiche compte pour moitié, les trois autres vues pour le reste
	mesures.beaute = cadres[1].note / 2 + (cadres[2].note + cadres[3].note + cadres[4].note) / 6
	local a = table.clone(cadres[1].cadre)
	a[2] = if cadres[1].genre == "affiche" then a[2] else 6
	local icone = table.clone(a)
	icone[2], icone[7] = sujets.hautIcone or 5, 50
	for _, image in { sujets.miniature, sujets.icone } do
		for _, s in image do
			s[3], s[4] = s[3] * ctx.cote, s[4] * ctx.cote
		end
	end
	def.affiche = {
		miniature = { camera = a, sujets = sujets.miniature },
		icone = { camera = icone, sujets = sujets.icone },
	}
	local belle, note = 0, mode.note or C.NOTE
	for _, k in cadres do
		belle = math.max(belle, k.note)
	end
	if belle < note or mesures.photo < math.min(note, C.AFFICHE) then
		return nil, `aucune belle vue ({string.format("%.2f, affiche %.2f", belle, mesures.photo)})`
	end

	local refus = C.controler(R, m, mesures, d.mode)
	if refus then
		return nil, refus
	end
	return { source = source(), def = def, R = R, mesures = mesures }
end

-- Ce que les tests exigent d'un monde, vérifié ici pour refuser tôt et dire pourquoi.
function C.controler(R, m, mesures, mode: string): string?
	local long, pont, total, suite = 0, 0, 0, 0
	for _, points in R.chemins do
		suite = 0
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local d = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
			total += d
			suite = if a.pont then suite + d else 0
			pont += if a.pont then d else 0
			long = math.max(long, suite)
			if not a.pont and not b.pont then
				if math.abs(R.hauteur(a.x, a.z) - R.hauteur(b.x, b.z)) > d * 1.1 + 0.5 then
					return "marche infranchissable sur un sentier"
				end
			end
		end
	end
	mesures.sentiers, mesures.ponts = total, pont / total
	if long > (C.mode(mode).pont or 300) then
		return `pont de {math.round(long)} studs`
	elseif not m.cercle and mode ~= "nuits" then
		return "pas de place pour les pierres chantantes"
	elseif #m.sommets < 1 then
		return "aucun sommet accessible"
	elseif mode == "exploration" and mesures.grottes < 2 then
		return "moins de deux grottes"
	elseif
		mesures.arbres
		< (if mode == "exploration" then 500 else 250)
			* (if R.def.fabrique.paysage == "savane" or R.def.fabrique.paysage == "oasis" then 0.6 else 1)
	then
		return `{mesures.arbres} arbres seulement`
	end
	local plantes = {}
	for _, p in m.plantes do
		plantes[p.espece] = (plantes[p.espece] or 0) + 1
	end
	for k = 1, 4 do
		if (plantes[k] or 0) < 2 then
			return "une plante à cueillir manque"
		end
	end
	return nil
end

return C
