-- Seul le serveur appelle ces commandes. Les arguments sont contrôlés avant la première mutation.
-- Refus : nombre_invalide, heure_invalide, contexte_invalide, hasard_invalide, id_inconnu,
-- vol_en_cours, lancer_invalide, argent_insuffisant, distance_insuffisante, renaissance_requise,
-- deja_possede, avion_non_possede, maximum_atteint, enclos_plein, sac_plein, filtre_invalide,
-- deja_reclame, trop_tot, quete_incomplete, code_inconnu, inventaire_vide.
-- selene: allow(undefined_variable)
local Catalogue = if script then require(script.Parent.Catalogue) else require("./Catalogue")
-- selene: allow(undefined_variable)
local Formules = if script then require(script.Parent.Formules) else require("./Formules")
-- selene: allow(undefined_variable)
local Profil = if script then require(script.Parent.Profil) else require("./Profil")
local Regles = {}
local function entier(n)
	return Formules.fini(n) and n >= 0 and n % 1 == 0 and n <= 9007199254740991
end
local function identifiant(id)
	return type(id) == "string" and #id <= 48
end
-- On ne parcourt jamais un tableau arbitraire transmis comme contexte.
local clesContexte = {
	amis = true,
	evenement = true,
	pass = true,
	horsLigne = true,
	debutEvenement = true,
	finEvenement = true,
}
local function contexteValide(c)
	if type(c) == "table" then
		for cle in pairs(c) do
			if not clesContexte[cle] then
				return false
			end
		end
		if c.pass ~= nil then
			if type(c.pass) ~= "table" then
				return false
			end
			for id, actif in pairs(c.pass) do
				if Catalogue.PASS[id] == nil or type(actif) ~= "boolean" then
					return false
				end
			end
		end
	end
	return c == nil
		or (
			type(c) == "table"
			and (c.amis == nil or entier(c.amis))
			and (c.horsLigne == nil or type(c.horsLigne) == "boolean")
			and (c.evenement == nil or (type(c.evenement) == "string" and Catalogue.EVENEMENTS.parId[c.evenement] ~= nil))
			and (
				(c.debutEvenement == nil and c.finEvenement == nil)
				or (
					c.evenement ~= nil
					and entier(c.debutEvenement)
					and entier(c.finEvenement)
					and c.debutEvenement < c.finEvenement
				)
			)
		)
end
function Regles.tirerEvenement(rng)
	if type(rng) ~= "function" then
		return nil
	end
	local tirage = rng()
	if not Formules.fini(tirage) or tirage < 0 or tirage >= 1 then
		return nil
	end
	local ordre = Catalogue.EVENEMENTS.ordre
	local cumul = 0
	for _, id in ipairs(ordre) do
		cumul += Catalogue.EVENEMENTS.parId[id].chance
		if tirage < cumul then
			return id
		end
	end
	return ordre[#ordre]
end

local function progresser(p, genre, n)
	for _, q in ipairs(p.quetes.liste) do
		local modele = Catalogue.QUETE_PAR_ID[q.id]
		if modele.type == genre then
			q.progres = math.min(modele.cible, q.progres + n)
		end
	end
end
local function crediter(p, montant)
	local recu = math.min(montant, Catalogue.ARGENT_MAX - p.argent)
	p.argent += recu
	p.argentTotal = math.min(Catalogue.ARGENT_MAX, p.argentTotal + recu)
	progresser(p, "argent", recu)
	return recu
end

function Regles.avancer(p, maintenant, contexte)
	if not entier(maintenant) or maintenant < p.dernierPassage then
		return false, "heure_invalide"
	end
	if not contexteValide(contexte) then
		return false, "contexte_invalide"
	end
	local duree = maintenant - p.dernierPassage
	if contexte and contexte.horsLigne then
		duree = math.min(duree, 3600 * Catalogue.HORS_LIGNE_HEURES_MAX)
		contexte = nil
	end
	local revenu = Formules.revenuTotal(p, contexte, true)
	local gain = duree * revenu
	if contexte and contexte.debutEvenement then
		-- Intersection de deux intervalles semi-ouverts : [dernier passage, maintenant[ et [début, fin[.
		local debut = math.max(p.dernierPassage, contexte.debutEvenement)
		local fin = math.min(maintenant, contexte.finEvenement)
		if fin > debut then
			gain += (fin - debut) * (Formules.revenuTotal(p, contexte) - revenu)
		end
	end
	gain = math.min(Catalogue.ARGENT_MAX - p.tirelire, gain)
	p.tirelire += gain
	p.dernierPassage = maintenant
	return true, gain
end

local function encaisser(p)
	local recu = crediter(p, p.tirelire)
	p.tirelire -= recu
	return recu
end
function Regles.collecter(p)
	if p.tirelire > 0 and p.argent >= Catalogue.ARGENT_MAX then
		return false, "maximum_atteint"
	end
	return true, encaisser(p)
end

function Regles.entrainer(p, secondes, contexte)
	if not entier(secondes) or secondes > 3600 then
		return false, "nombre_invalide"
	end
	if not contexteValide(contexte) then
		return false, "contexte_invalide"
	end
	if p.vol then
		return false, "vol_en_cours"
	end
	local gain =
		math.min(Catalogue.PUISSANCE_MAX - p.puissance, secondes * Catalogue.SALLE[p.niveauSalle].gainParSeconde)
	p.puissance += gain
	return true, gain
end

local function plein(p)
	return #p.enclos >= p.emplacements and #p.sac >= Catalogue.SAC_MAX
end

local function accueillir(p, c)
	c.uid = p.prochainUid
	p.prochainUid += 1
	Profil.indexer(p, c)
	if #p.enclos < p.emplacements then
		table.insert(p.enclos, c)
		return "enclos", 0
	elseif #p.sac < Catalogue.SAC_MAX then
		table.insert(p.sac, c)
		return "sac", 0
	end
	return "vendue", crediter(p, Formules.prixVente(c))
end

function Regles.preparerLancer(p, qualite, contexte)
	if p.vol then
		return false, "vol_en_cours"
	end
	if not Formules.fini(qualite) then
		return false, "nombre_invalide"
	end
	if not contexteValide(contexte) then
		return false, "contexte_invalide"
	end
	local avion = Catalogue.AVION_PAR_ID[p.avion]
	local base = Formules.distanceBase(p.puissance, avion, p.renaissances)
	local ticket = table.freeze({ distanceBase = base, anneauxMax = Formules.anneauxMax(base) })
	local evenement = if contexte then contexte.evenement else nil
	local chance = avion.chance
	local boost = p.volsChance > 0
	p.vol = {
		ticket = ticket,
		qualite = math.clamp(qualite, 0, 1),
		avion = p.avion,
		puissance = p.puissance,
		evenement = evenement,
		chance = if boost then chance * 2 else chance,
		boost = boost,
	}
	return true, ticket
end

function Regles.annulerLancer(p)
	if not p.vol then
		return false, "lancer_invalide"
	end
	p.vol = nil
	return true, 0
end

function Regles.atterrir(p, lancer, anneaux, rng, maintenant, contexte)
	local vol = p.vol
	if not vol or not rawequal(vol.ticket, lancer) then
		return false, "lancer_invalide"
	end
	if not Formules.fini(anneaux) then
		return false, "nombre_invalide"
	end
	if not entier(maintenant) or maintenant < p.dernierPassage then
		return false, "heure_invalide"
	end
	if not contexteValide(contexte) or (contexte and contexte.horsLigne) then
		return false, "contexte_invalide"
	end
	local distance = Formules.distance(vol.puissance, vol.avion, p.renaissances, vol.qualite, anneaux, vol.evenement)
	if not distance then
		return false, "lancer_invalide"
	end
	local zone = Catalogue.zoneDe(distance)
	local creature = Formules.tirerCreature(zone.id, vol.chance, rng, vol.evenement)
	if not creature then
		return false, "hasard_invalide"
	end
	local record = distance > p.meilleureDistance
	local nouvelle = p.index[creature.espece] == nil
	Regles.avancer(p, maintenant, contexte)
	p.vol = nil
	if vol.boost then
		p.volsChance -= 1
	end
	p.lancers += 1
	p.distanceCycle = math.max(p.distanceCycle, distance)
	p.meilleureDistance = math.max(p.meilleureDistance, distance)
	progresser(p, "lancers", 1)
	progresser(p, "distance", distance)
	if vol.qualite > 0.95 then
		p.perfects += 1
		progresser(p, "perfects", 1)
	end
	if not p.quetes.especes[creature.espece] then
		p.quetes.especes[creature.espece] = true
		progresser(p, "especes", 1)
	end
	local encaisse = encaisser(p)
	local destination, vente = accueillir(p, creature)
	return true,
		{
			distance = distance,
			zone = zone.id,
			creature = table.clone(creature),
			rarete = Catalogue.ESPECES[creature.espece].rarete,
			destination = destination,
			record = record,
			nouvelleEspece = nouvelle,
			encaisse = encaisse + vente,
			vente = vente, -- montant de la vente seule, déjà inclus dans encaisse
		}
end

function Regles.acheterAvion(p, id)
	local avion = identifiant(id) and Catalogue.AVION_PAR_ID[id]
	if not avion then
		return false, "id_inconnu"
	end
	if p.avions[id] then
		return false, "deja_possede"
	end
	if p.renaissances < avion.renaissancesRequises then
		return false, "renaissance_requise"
	end
	if p.argent < avion.prix then
		return false, "argent_insuffisant"
	end
	p.argent -= avion.prix
	p.avions[id] = true
	p.avion = id
	return true, id
end
function Regles.equiperAvion(p, id)
	if not identifiant(id) or not Catalogue.AVION_PAR_ID[id] then
		return false, "id_inconnu"
	end
	if not p.avions[id] then
		return false, "avion_non_possede"
	end
	p.avion = id
	return true, id
end
function Regles.ameliorerSalle(p)
	local suivant = Catalogue.SALLE[p.niveauSalle + 1]
	if not suivant then
		return false, "maximum_atteint"
	end
	if p.argent < suivant.prix then
		return false, "argent_insuffisant"
	end
	p.argent -= suivant.prix
	p.niveauSalle += 1
	return true, p.niveauSalle
end
function Regles.acheterEmplacement(p)
	local prix = Catalogue.EMPLACEMENTS.prix(p.emplacements + 1)
	if not prix then
		return false, "maximum_atteint"
	end
	if p.argent < prix then
		return false, "argent_insuffisant"
	end
	p.argent -= prix
	p.emplacements += 1
	return true, p.emplacements
end

local function trouver(liste, uid)
	if entier(uid) then
		for i, c in ipairs(liste) do
			if c.uid == uid then
				return i
			end
		end
	end
	return nil
end
local function transferer(source, destination, uid, limite, erreur)
	local i = trouver(source, uid)
	if not i then
		return false, "id_inconnu"
	end
	if #destination >= limite then
		return false, erreur
	end
	table.insert(destination, table.remove(source, i))
	return true, uid
end
function Regles.placer(p, uid)
	return transferer(p.sac, p.enclos, uid, p.emplacements, "enclos_plein")
end
function Regles.ranger(p, uid)
	return transferer(p.enclos, p.sac, uid, Catalogue.SAC_MAX, "sac_plein")
end
function Regles.vendre(p, uid)
	for _, liste in ipairs({ p.sac, p.enclos }) do
		local i = trouver(liste, uid)
		if i then
			local prix = Formules.prixVente(liste[i])
			if prix > Catalogue.ARGENT_MAX - p.argent then
				return false, "maximum_atteint"
			end
			table.remove(liste, i)
			return true, crediter(p, prix)
		end
	end
	return false, "id_inconnu"
end
function Regles.vendreTout(p, filtre)
	local tout = filtre == nil or filtre == "tout"
	if not tout then
		local connu = false
		for _, r in ipairs(Catalogue.RARETES) do
			if r.id == filtre then
				connu = true
				break
			end
		end
		if not connu then
			return false, "filtre_invalide"
		end
	end
	local montant = 0
	local vendre = {}
	for i, c in ipairs(p.sac) do
		if tout or Catalogue.ESPECES[c.espece].rarete == filtre then
			montant += Formules.prixVente(c)
			table.insert(vendre, i)
		end
	end
	if montant > Catalogue.ARGENT_MAX - p.argent then
		return false, "maximum_atteint"
	end
	for i = #vendre, 1, -1 do
		table.remove(p.sac, vendre[i])
	end
	return true, crediter(p, montant)
end

function Regles.meilleurEnclos(p)
	if #p.enclos == 0 and #p.sac == 0 then
		return false, "inventaire_vide"
	end
	local tous = table.clone(p.enclos)
	for _, c in ipairs(p.sac) do
		table.insert(tous, c)
	end
	local revenus = {}
	local bonus = Formules.bonusPermanent(p)
	for _, c in ipairs(tous) do
		revenus[c.uid] = Formules.revenuCreature(c, p, bonus)
	end
	table.sort(tous, function(a, b)
		if revenus[a.uid] == revenus[b.uid] then
			return a.uid < b.uid
		end
		return revenus[a.uid] > revenus[b.uid]
	end)
	p.enclos = {}
	p.sac = {}
	for i, c in ipairs(tous) do
		table.insert(if i <= p.emplacements then p.enclos else p.sac, c)
	end
	return true, #p.enclos
end

function Regles.renaitre(p)
	if p.vol then
		return false, "vol_en_cours"
	end
	if p.renaissances >= 1000000 then
		return false, "maximum_atteint"
	end
	local cout = Formules.coutRenaissance(p.renaissances)
	if p.distanceCycle < cout.distance then
		return false, "distance_insuffisante"
	end
	if p.argent < cout.argent then
		return false, "argent_insuffisant"
	end
	p.argent, p.tirelire, p.puissance, p.distanceCycle = 0, 0, 0, 0
	p.avions = { fleche = true }
	p.avion = "fleche"
	p.renaissances += 1
	return true, p.renaissances
end

local function recompenser(p, lot, rng)
	if lot.type == "argent" then
		if lot.montant > Catalogue.ARGENT_MAX - p.argent then
			return false, "maximum_atteint"
		end
		return true, crediter(p, lot.montant)
	end
	if lot.type == "chance" then
		local ajout = math.min(1000 - p.volsChance, lot.vols)
		if ajout < lot.vols then
			return false, "maximum_atteint"
		end
		p.volsChance += ajout
		return true, ajout
	end
	if plein(p) then
		return false, "sac_plein"
	end
	local creature = Formules.tirerCreature(Catalogue.zoneDe(p.meilleureDistance).id, 1, rng)
	if not creature then
		return false, "hasard_invalide"
	end
	creature.taille = lot.taille or creature.taille
	creature.mutation = lot.mutation or creature.mutation
	accueillir(p, creature)
	return true, table.clone(creature)
end

function Regles.reclamerQuotidien(p, maintenant, rng)
	if not entier(maintenant) or maintenant < p.dernierPassage then
		return false, "heure_invalide"
	end
	local jour = math.floor(maintenant / 86400)
	if p.quotidien.jour >= jour then
		return false, "deja_reclame"
	end
	local serie = if jour == p.quotidien.jour + 1 then p.quotidien.serie % 7 + 1 else 1
	local ok, resultat = recompenser(p, Catalogue.QUOTIDIEN[serie], rng)
	if ok then
		p.quotidien = { jour = jour, serie = serie }
	end
	return ok, resultat
end
function Regles.reclamerPalier(p, indice, secondesSession, rng)
	local lot = entier(indice) and Catalogue.PALIERS_TEMPS[indice]
	if not lot then
		return false, "id_inconnu"
	end
	if not entier(secondesSession) then
		return false, "nombre_invalide"
	end
	if secondesSession < lot.secondes then
		return false, "trop_tot"
	end
	local cle = tostring(indice)
	if p.paliers[cle] then
		return false, "deja_reclame"
	end
	local ok, resultat = recompenser(p, lot, rng)
	if ok then
		p.paliers[cle] = true
	end
	return ok, resultat
end
local function copier(t)
	local resultat = {}
	for cle, v in pairs(t) do
		if cle ~= "vol" then
			resultat[cle] = if type(v) == "table" then copier(v) else v
		end
	end
	return resultat
end
function Regles.quetesDuJour(p, maintenant, rng)
	if not entier(maintenant) or maintenant < p.dernierPassage then
		return false, "heure_invalide"
	end
	local jour = math.floor(maintenant / 86400)
	if p.quetes.jour > jour then
		return false, "heure_invalide"
	end
	if p.quetes.jour ~= jour then
		if type(rng) ~= "function" then
			return false, "hasard_invalide"
		end
		local choix = table.clone(Catalogue.QUETES)
		local liste = {}
		for i = 1, 3 do
			local n = rng()
			if not Formules.fini(n) or n < 0 or n >= 1 then
				return false, "hasard_invalide"
			end
			local modele = table.remove(choix, math.floor(n * #choix) + 1)
			liste[i] = { id = modele.id, progres = 0, reclamee = false }
		end
		p.quetes = { jour = jour, liste = liste, especes = {} }
	end
	return true, copier(p.quetes.liste)
end
function Regles.reclamerQuete(p, id)
	if not identifiant(id) or not Catalogue.QUETE_PAR_ID[id] then
		return false, "id_inconnu"
	end
	if p.quetes.jour < math.floor(p.dernierPassage / 86400) then
		return false, "heure_invalide"
	end
	for _, q in ipairs(p.quetes.liste) do
		if q.id ~= id then
			continue
		end
		if q.reclamee then
			return false, "deja_reclame"
		end
		local modele = Catalogue.QUETE_PAR_ID[id]
		if q.progres < modele.cible then
			return false, "quete_incomplete"
		end
		if modele.recompense > Catalogue.ARGENT_MAX - p.argent then
			return false, "maximum_atteint"
		end
		q.reclamee = true
		return true, crediter(p, modele.recompense)
	end
	return false, "id_inconnu"
end
function Regles.utiliserCode(p, code)
	if not identifiant(code) or not Catalogue.CODES[code] then
		return false, "code_inconnu"
	end
	if p.codes[code] then
		return false, "deja_reclame"
	end
	local ok, resultat = recompenser(p, Catalogue.CODES[code], nil)
	if ok then
		p.codes[code] = true
	end
	return ok, resultat
end

-- Le joueur peut économiser pour une renaissance dès que la distance est validée.
function Regles.prochainAchat(p)
	local choix = nil
	local function proposer(genre, prix, id)
		if prix and (not choix or prix < choix.prix) then
			choix = { type = genre, prix = prix, id = id }
		end
	end
	local cout = Formules.coutRenaissance(p.renaissances)
	if p.distanceCycle >= cout.distance and p.renaissances < 1000000 then
		proposer("renaissance", cout.argent)
	end
	local salle = Catalogue.SALLE[p.niveauSalle + 1]
	if salle and p.puissance < Catalogue.PUISSANCE_MAX then
		proposer("salle", salle.prix)
	end
	proposer("emplacement", Catalogue.EMPLACEMENTS.prix(p.emplacements + 1))
	for _, avion in ipairs(Catalogue.AVIONS) do
		if
			not p.avions[avion.id]
			and avion.renaissancesRequises <= p.renaissances
			and avion.portee > Catalogue.AVION_PAR_ID[p.avion].portee
		then
			proposer("avion", avion.prix, avion.id)
		end
	end
	return choix
end

function Regles.resume(p, contexte)
	if not contexteValide(contexte) then
		return false, "contexte_invalide"
	end
	local resultat = copier(p)
	resultat.revenu = Formules.revenuTotal(p, contexte)
	local base = Formules.distanceBase(p.puissance, p.avion, p.renaissances)
	resultat.distanceMax = Formules.distance(
		p.puissance,
		p.avion,
		p.renaissances,
		1,
		Formules.anneauxMax(base),
		contexte and contexte.evenement
	)
	resultat.prochainAchat = Regles.prochainAchat(p)
	return true, resultat
end
return Regles
