-- Calculs sans effet de bord. Le même profil, le même contexte et les mêmes tirages donnent les mêmes résultats.
-- selene: allow(undefined_variable)
local Catalogue = if script then require(script.Parent.Catalogue) else require("./Catalogue")
local Formules = {}

function Formules.fini(n)
	return type(n) == "number" and n > -math.huge and n < math.huge
end

function Formules.multiplicateurRenaissance(renaissances)
	return 1 + 0.5 * renaissances
end

function Formules.coutRenaissance(renaissances)
	return {
		argent = 650000 + 450000 * renaissances + 750000 * math.max(0, renaissances - 3),
		distance = math.min(4400, 2450 + 500 * renaissances),
	}
end

local function plafond(renaissances)
	return if renaissances < 3 then 4499 else 6400
end

-- Le bonus de portée cesse de croître après la troisième renaissance pour garder la prairie accessible.
function Formules.distanceBase(puissance: number, avion, renaissances: number): number?
	local id = if type(avion) == "table" then avion.id else avion
	local fiche = Catalogue.AVION_PAR_ID[id]
	if not fiche or not Formules.fini(puissance) or not Formules.fini(renaissances) then
		return nil
	end
	local bonus = math.min(0.18 * fiche.portee, math.sqrt(math.max(0, puissance)))
	return math.min(plafond(renaissances), math.floor((fiche.portee + bonus) * (1 + 0.18 * math.min(3, renaissances))))
end

function Formules.anneauxMax(distanceBase)
	if not Formules.fini(distanceBase) or distanceBase <= 0 then
		return 0
	end
	return math.clamp(math.floor(distanceBase / 150) + 2, 0, 12)
end

function Formules.distance(
	puissance: number,
	avion,
	renaissances: number,
	qualite: number,
	anneaux: number,
	evenement: string?
): number?
	local base = Formules.distanceBase(puissance, avion, renaissances)
	if not base or not Formules.fini(qualite) or not Formules.fini(anneaux) then
		return nil
	end
	local nombre = math.clamp(math.floor(anneaux), 0, Formules.anneauxMax(base))
	local fiche = Catalogue.EVENEMENTS.parId[evenement]
	local vent = fiche and fiche.distance or 1
	-- 84 % à 0,8 et au moins 98,5 % au-dessus de 0,95, avant les plafonds.
	local q = math.clamp(qualite, 0, 1)
	local precision = 0.6 + 0.3 * q + 0.1 * math.clamp((q - 0.8) / 0.15, 0, 1)
	if q == 1 then
		precision = 1
	end
	return math.min(plafond(renaissances), math.floor(base * precision * (1 + 0.025 * nombre) * vent))
end

function Formules.zonesCompletes(profil)
	local nombre = 0
	for _, zone in ipairs(Catalogue.ZONES) do
		local liste = Catalogue.especesDe(zone.id)
		local complete = true
		for i = 1, 6 do
			if not profil.index[liste[i].id] then
				complete = false
				break
			end
		end
		if complete then
			nombre += 1
		end
	end
	return nombre
end

local function valeur(creature)
	return Catalogue.ESPECES[creature.espece].revenu
		* Catalogue.TAILLES[creature.taille].multiplicateur
		* Catalogue.MUTATIONS[creature.mutation].multiplicateur
end
function Formules.bonusPermanent(profil)
	return Formules.multiplicateurRenaissance(profil.renaissances) * (1 + 0.1 * Formules.zonesCompletes(profil))
end
function Formules.revenuCreature(creature, profil, bonus)
	return math.round(valeur(creature) * (bonus or Formules.bonusPermanent(profil)))
end
function Formules.revenuTotal(profil, contexte, sansEvenement)
	local bonus = Formules.bonusPermanent(profil)
	local total = 0
	for _, creature in ipairs(profil.enclos) do
		total += math.round(valeur(creature) * bonus)
	end
	local amis = contexte and contexte.amis
	local nombre = if Formules.fini(amis) then math.clamp(math.floor(amis), 0, 5) else 0
	local fiche = contexte
		and not contexte.horsLigne
		and not sansEvenement
		and Catalogue.EVENEMENTS.parId[contexte.evenement]
	local facteur = fiche and fiche.revenu or 1
	return math.round(total * (1 + 0.1 * nombre) * facteur)
end
function Formules.prixVente(creature)
	return math.round(valeur(creature) * 5)
end

-- La chance multiplie le poids des espèces rares et supérieures avant normalisation.
function Formules.poids(fiche, chance)
	if fiche.rarete == "commun" or fiche.rarete == "peu_commun" then
		return fiche.poids
	end
	return fiche.poids * chance
end
local function variante(ordre, dictionnaire, tirage, ajustements)
	local cumul = 0
	for _, id in ipairs(ordre) do
		cumul += (ajustements and ajustements[id]) or dictionnaire[id].chance
		if tirage < cumul then
			return id
		end
	end
	return ordre[#ordre]
end
function Formules.tirerCreature(zoneId, chance, rng, evenement)
	local liste = Catalogue.especesDe(zoneId)
	if not liste or not Formules.fini(chance) or chance < 0 or chance > 100 or type(rng) ~= "function" then
		return nil
	end
	local a, b, c = rng(), rng(), rng()
	for _, n in ipairs({ a, b, c }) do
		if not Formules.fini(n) or n < 0 or n >= 1 then
			return nil
		end
	end
	if a == nil or b == nil or c == nil then
		return nil
	end
	local ficheEvenement = Catalogue.EVENEMENTS.parId[evenement]
	local facteur = ficheEvenement and ficheEvenement.chanceAvion or 1
	local somme, horsSecrets, horsSecretsBonifies = 0, 0, 0
	for _, fiche in ipairs(liste) do
		local poids = Formules.poids(fiche, chance)
		somme += poids
		if facteur ~= 1 and fiche.rarete ~= "secret" then
			horsSecrets += poids
			horsSecretsBonifies += Formules.poids(fiche, chance * facteur)
		end
	end
	-- Le bonus redistribue les chances entre les autres raretés. Le poids et
	-- la probabilité des Secret, après normalisation, restent ceux de l'avion.
	local normalisation = if facteur == 1 then 1 else horsSecrets / horsSecretsBonifies
	local cible = a * somme
	local choix = liste[#liste]
	for _, fiche in ipairs(liste) do
		local poids = if fiche.rarete == "secret"
			then Formules.poids(fiche, chance)
			else Formules.poids(fiche, chance * facteur) * normalisation
		cible -= poids
		if cible < 0 then
			choix = fiche
			break
		end
	end
	return {
		espece = choix.id,
		taille = variante(Catalogue.ORDRE_TAILLES, Catalogue.TAILLES, b, ficheEvenement and ficheEvenement.tailles),
		mutation = variante(
			Catalogue.ORDRE_MUTATIONS,
			Catalogue.MUTATIONS,
			c,
			ficheEvenement and ficheEvenement.mutations
		),
	}
end

local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }
function Formules.abreger(nombre)
	if not Formules.fini(nombre) then
		return "?"
	end
	local signe = if nombre < 0 then "-" else ""
	local n = math.abs(nombre)
	local i = 1
	while n >= 999.95 and i < #suffixes do
		n /= 1000
		i += 1
	end
	local texte = string.format("%.1f", math.round(n * 10) / 10)
	return signe .. string.gsub(texte, "%.0$", "") .. suffixes[i]
end
return Formules
