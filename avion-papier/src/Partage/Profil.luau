-- Reconstruit un profil sérialisable par liste blanche, sans référence aux données d'origine.
-- selene: allow(undefined_variable)
local Catalogue = if script then require(script.Parent.Catalogue) else require("./Catalogue")
-- selene: allow(undefined_variable)
local Formules = if script then require(script.Parent.Formules) else require("./Formules")
local Profil = {}
local function tableOuVide(t)
	return if type(t) == "table" then t else {}
end
local function entier(v, max, defaut)
	if not Formules.fini(v) or v < 0 then
		return defaut or 0
	end
	return math.min(math.floor(v), max)
end

function Profil.nouveau(maintenant)
	return {
		version = 1,
		argent = 0,
		argentTotal = 0,
		puissance = 0,
		niveauSalle = 1,
		avion = "fleche",
		avions = { fleche = true },
		renaissances = 0,
		meilleureDistance = 0,
		distanceCycle = 0,
		lancers = 0,
		perfects = 0,
		emplacements = Catalogue.EMPLACEMENTS.depart,
		enclos = {},
		sac = {},
		index = {},
		tirelire = 0,
		dernierPassage = math.floor(maintenant),
		quotidien = { jour = -1, serie = 0 },
		paliers = {},
		quetes = { jour = -1, liste = {}, especes = {} },
		codes = {},
		tutoriel = 0,
		reglages = { sons = true, musique = true },
		prochainUid = 1,
		volsChance = 0,
	}
end

function Profil.indexer(profil, creature)
	local entree = profil.index[creature.espece] or { mutations = {}, geant = false }
	entree.mutations[creature.mutation] = true
	if creature.taille == "geant" then
		entree.geant = true
	end
	profil.index[creature.espece] = entree
end

local function restaurerIndex(p, d)
	local ancien = tableOuVide(d.index)
	for id in pairs(Catalogue.ESPECES) do
		local entree = ancien[id]
		if entree == true or type(entree) == "table" then
			local source = tableOuVide(entree)
			local mutations = {}
			for mutation in pairs(Catalogue.MUTATIONS) do
				if tableOuVide(source.mutations)[mutation] == true then
					mutations[mutation] = true
				end
			end
			p.index[id] = { geant = source.geant == true, mutations = mutations }
		end
	end
end

local function restaurerInventaire(p, d)
	local vus = {}
	local function lire(source, destination, limite)
		local liste = tableOuVide(source)
		for i = 1, limite do
			local c = tableOuVide(liste[i])
			if not Catalogue.ESPECES[c.espece] then
				continue
			end
			local uid = entier(c.uid, 0x1FFFFFFFFFFFFF)
			if uid == 0 or uid >= Catalogue.ARGENT_MAX or vus[uid] then
				uid = p.prochainUid
				while vus[uid] do
					uid += 1
				end
			end
			vus[uid] = true
			p.prochainUid = math.max(p.prochainUid, uid + 1)
			local copie = {
				uid = uid,
				espece = c.espece,
				taille = if Catalogue.TAILLES[c.taille] then c.taille else "normal",
				mutation = if Catalogue.MUTATIONS[c.mutation] then c.mutation else "aucune",
			}
			table.insert(destination, copie)
			Profil.indexer(p, copie)
		end
	end
	lire(d.enclos, p.enclos, p.emplacements)
	lire(d.sac, p.sac, Catalogue.SAC_MAX)
end

local function restaurerCalendrier(p, d, jour)
	local quotidien = tableOuVide(d.quotidien)
	local date = entier(quotidien.jour, jour + 1, -1)
	if date >= 0 and date <= jour then
		p.quotidien = { jour = date, serie = entier(quotidien.serie, 7) }
	end
	local quetes = tableOuVide(d.quetes)
	if quetes.jour ~= jour then
		return
	end
	local vus = {}
	local liste = {}
	for i = 1, 3 do
		local q = tableOuVide(tableOuVide(quetes.liste)[i])
		local modele = Catalogue.QUETE_PAR_ID[q.id]
		if not modele or vus[q.id] then
			return
		end
		vus[q.id] = true
		local progres = entier(q.progres, modele.cible)
		liste[i] = { id = q.id, progres = progres, reclamee = q.reclamee == true }
	end
	p.quetes.jour = jour
	p.quetes.liste = liste
	for id in pairs(Catalogue.ESPECES) do
		if tableOuVide(quetes.especes)[id] == true then
			p.quetes.especes[id] = true
		end
	end
end

function Profil.migrer(donnees, maintenant)
	local d = tableOuVide(donnees)
	local p = Profil.nouveau(maintenant)
	p.argent = entier(d.argent, Catalogue.ARGENT_MAX)
	p.argentTotal = math.max(p.argent, entier(d.argentTotal, Catalogue.ARGENT_MAX))
	p.tirelire = entier(d.tirelire, Catalogue.ARGENT_MAX)
	p.puissance = entier(d.puissance, Catalogue.PUISSANCE_MAX)
	p.niveauSalle = math.max(1, entier(d.niveauSalle, #Catalogue.SALLE))
	p.renaissances = entier(d.renaissances, 1000000)
	p.meilleureDistance = entier(d.meilleureDistance, if p.renaissances < 3 then 4499 else 6400)
	p.distanceCycle = entier(d.distanceCycle, p.meilleureDistance)
	p.lancers = entier(d.lancers, Catalogue.ARGENT_MAX)
	p.perfects = entier(d.perfects, p.lancers)
	p.emplacements = math.max(Catalogue.EMPLACEMENTS.depart, entier(d.emplacements, Catalogue.EMPLACEMENTS.max))
	p.dernierPassage = entier(d.dernierPassage, p.dernierPassage, p.dernierPassage)
	p.prochainUid = math.max(1, entier(d.prochainUid, Catalogue.ARGENT_MAX))
	p.tutoriel = entier(d.tutoriel, 3)
	p.volsChance = entier(d.volsChance, 1000)
	for cle in pairs(p.reglages) do
		p.reglages[cle] = tableOuVide(d.reglages)[cle] ~= false
	end
	for id in pairs(Catalogue.CODES) do
		if tableOuVide(d.codes)[id] == true then
			p.codes[id] = true
		end
	end
	for _, avion in ipairs(Catalogue.AVIONS) do
		if tableOuVide(d.avions)[avion.id] == true and p.renaissances >= avion.renaissancesRequises then
			p.avions[avion.id] = true
		end
	end
	if p.avions[d.avion] then
		p.avion = d.avion
	end
	restaurerIndex(p, d)
	restaurerInventaire(p, d)
	restaurerCalendrier(p, d, math.floor(maintenant / 86400))
	-- Les paliers et le ticket de lancement ne survivent jamais à une reconnexion.
	return p
end
return Profil
