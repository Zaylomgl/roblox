--[[
	Rythme de progression : un joueur raisonnable, sans amis ni événement, joue avec les vrais
	prix, les vraies distances et les vraies vitesses, et achète ce qui rembourse le plus vite.
	Donne la date de chaque achat et de la première renaissance.

	C'est une moyenne calculée, pas une partie : temps de geste et part de réussite sont estimés
	(`GESTE`, `REUSSITE`). Sert à repérer les murs et les niveaux que personne n'atteindra.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local monde = require("./monde")

local M = {}
local DETOUR = 1.25 -- on ne marche pas en ligne droite
local REUSSITE = 0.85 -- part des ferrages réussis

local function lire(chemin)
	return luau.load(fs.readFile(chemin), {
		debugName = chemin,
		environment = {
			math = math,
			string = string,
			table = table,
			ipairs = ipairs,
			pairs = pairs,
			type = type,
			tostring = tostring,
			Enum = require("@lune/roblox").Enum,
			Vector3 = require("@lune/roblox").Vector3,
			CFrame = require("@lune/roblox").CFrame,
			Color3 = require("@lune/roblox").Color3,
		},
	})()
end

local function distance(def, l)
	local d = def.lieux[1]
	return math.sqrt((l.x - d.x) ^ 2 + (l.z - d.z) ^ 2) * DETOUR
end
local function moyenne(liste, niveau, pas)
	local total, somme = 0, 0
	for k, q in liste do
		local p = q.chance * (if k == 1 then 1 else 1 + pas * niveau)
		total += p
		somme += p * q.fois
	end
	return somme / total
end

-- Gains par seconde selon le mode, les niveaux d'améliorations et l'avancée.
local GAINS = {
	mine = function(def, Mode, n)
		local mieux = 0
		local force, vitesse, place = 1.45 ^ n.pioche, 18 + 1.5 * n.vitesse, 12 + 5 * n.sac
		for _, l in def.lieux do
			local minerai = l.rang and def.jeu.minerais[l.rang]
			if minerai and n.pioche >= Mode.PIOCHE[l.rang] then
				local coups = math.ceil(minerai.durete / force)
				local parMinerai = (coups * 0.6 + 2.2) / 1.15
				local temps = 2 * distance(def, l) / vitesse + place * parMinerai + place / 3 * 1.1 + 6
				local gain = place * minerai.valeur * moyenne(def.jeu.qualites, n.forge, 0.15)
				mieux = math.max(mieux, gain / temps)
			end
		end
		return mieux
	end,
	peche = function(def, _, n)
		local mieux = 0
		local vitesse, place = 18 + 1.5 * n.vitesse, 8 + 4 * n.sac
		for _, l in def.lieux do
			if l.rang and n.canne >= def.jeu.canne[l.rang] then
				local parPoisson = (3.4 * (1 - 0.08 * n.moulinet) + 2.2) / REUSSITE
				local temps = 2 * (distance(def, l) + 60) / vitesse + place * parPoisson + 6
				local gain = place * def.jeu.eaux[l.rang].valeur * 1.15 * moyenne(def.jeu.raretes, n.canne, 0.2)
				mieux = math.max(mieux, gain / temps)
			end
		end
		return mieux
	end,
	jardin = function(def, _, n, e, dt)
		-- des tournées : semer, arroser, attendre, récolter, vendre ; et une serre trouvée de temps en temps.
		-- Les pousses de plus de dix minutes sont ignorées : elles servent aux joueurs qui s'en vont.
		local carres, part = 4 + n.terrain, 0.2 + 0.05 * n.arrosoir
		local place = 10 + 5 * n.sac
		local mieux = 0
		e.rang = e.rang or 1
		e.temps = (e.temps or 0) + dt
		for _, c in def.jeu.cultures do
			local attente = c.duree * (1 - part)
			if c.rang <= e.rang and attente <= 600 then
				local plants = math.min(carres, place)
				local tour = math.max(attente, plants * 1.5) + 14 + plants
				mieux = math.max(mieux, plants * (c.valeur * (1 + 0.15 * n.engrais) * 1.25 - c.prix) / tour)
			end
		end
		if e.rang < 5 and e.temps > 240 * e.rang then -- chercher une serre occupe un temps d'attente
			e.rang += 1
		end
		return mieux
	end,
	ville = function(_, _, n)
		local temps = 420 / ((62 + 7 * n.monture) * 0.55) + 40 / (18 + 1.5 * n.vitesse) + 5 + 3
		return (28 / temps + 23 / 60) * (1 + 0.25 * n.metier)
	end,
	refuge = function(def, Mode, n, e, dt)
		-- l'animal le plus rare qu'on sait rassasier (douze lancers) et ramener ; chacun reçoit ensuite
		-- quarante secondes de repas au refuge, deux lancers et demi par seconde
		local vitesse, force = 18 + Mode.pasVitesse * n.vitesse, Mode.force(n.recette)
		local mieux, pre = nil, nil
		for _, l in def.lieux do
			local r = l.genre == "pature" and def.jeu.rangs[l.rang]
			if r and r.faim / force <= 12 and Mode.provisions(def, l.rang, vitesse) <= 11 + 4 * n.sac then
				if not mieux or r.revenu > mieux.revenu then
					mieux, pre = r, l
				end
			end
		end
		e.betes, e.temps = e.betes or {}, (e.temps or 0) + dt
		if mieux and e.temps >= 2 * distance(def, pre) / vitesse + mieux.faim / force * 0.5 + 48 then
			e.temps = 0
			local niveau, repas = 1, 100 * force
			while niveau < Mode.NIVEAUX and repas >= mieux.faim * 0.8 * 1.35 ^ (niveau - 1) do
				repas -= mieux.faim * 0.8 * 1.35 ^ (niveau - 1)
				niveau += 1
			end
			table.insert(e.betes, mieux.revenu * (1 + 0.25 * (niveau - 1)) * 1.3)
			table.sort(e.betes, function(a, b)
				return a > b
			end)
			e.betes[9] = nil
		end
		local total = 0
		for _, b in e.betes do
			total += b
		end
		return total * (1 + 0.2 * n.soins)
	end,
	oeufs = function(def, Mode, n, e, dt)
		-- meilleur nid dont on s'échappe, puis un enclos qui se remplit œuf par œuf
		local vitesse = 18 + 2.4 * n.vitesse
		e.dinos = e.dinos or {}
		local mieux, nid = 0, nil
		for _, l in def.lieux do
			local r = l.rang and def.jeu.rangs[l.rang]
			-- même règle que le jeu : la gardienne part après `reveil`, puis rattrape son retard
			local v = vitesse * Mode.CHARGE
			local ecart = if r then r.vitesse - v else 0
			local fuit = r
				and (ecart <= 0 or 15 + v * Mode.reveil(l.rang) - (9 + l.rang) > ecart * (Mode.TERRITOIRE / v))
			if fuit and l.rang > mieux then
				mieux, nid = l.rang, l
			end
		end
		e.temps = (e.temps or 0) + dt
		local r = def.jeu.rangs[mieux]
		if r and e.temps >= 2 * distance(def, nid) / vitesse + 8 then
			e.temps = 0
			table.insert(e.dinos, r.revenu * 1.3)
			table.sort(e.dinos, function(a, b)
				return a > b
			end)
			e.dinos[9] = nil
		end
		local total = 0
		for _, d in e.dinos do
			total += d
		end
		return total * (1 + 0.2 * n.nourriture)
	end,
}

-- Tous les mondes dont le mode a une progression à prix, y compris ceux de la fabrique.
M.MONDES = {}
for _, nom in monde.noms() do
	if GAINS[monde.definition(nom).mode] then
		table.insert(M.MONDES, nom)
	end
end

--[[ Simule `heures` de jeu. Renvoie { achats = { { t, cle, niveau } }, renaissances = { t }, niveaux }. ]]
function M.jouer(nom: string, heures: number)
	local def = lire(`mondes/definitions/{nom}.luau`)
	local Mode = lire(`mondes/moteur/Modes/{def.mode}.luau`)
	local gains = GAINS[def.mode]
	local fiche = lire("mondes/moteur/Systemes/Fiche.luau")
	local hausse, bonus = fiche.HAUSSE, fiche.BONUS
	local r = { achats = {}, renaissances = {}, niveaux = {} }
	local n, solde, e, fois = {}, 0, {}, 1
	local function zero()
		for _, a in Mode.ameliorations do
			n[a.cle] = 0
		end
		solde = 0
		local rang = e.rang
		table.clear(e)
		e.rang = rang -- les graines trouvées se gardent en renaissant
	end
	zero()
	local function prix(a)
		return math.floor(a.base * a.facteur ^ n[a.cle] + 0.5)
	end
	local t = 0
	while t < heures * 3600 do
		t += 1
		solde += gains(def, Mode, n, e, 1) * fois
		if t % 5 == 0 then
			local objectif = Mode.renaissance * hausse ^ #r.renaissances
			if solde >= objectif then
				table.insert(r.renaissances, t)
				fois = 1 + bonus * #r.renaissances
				zero()
				continue
			end
			-- ce qui rembourse le plus vite ; un achat inutile seul (vitesse…) passe quand il est donné
			local choix, note = nil, math.huge
			local base = gains(def, Mode, n, table.clone(e), 0)
			for _, a in Mode.ameliorations do
				if n[a.cle] < a.max then
					local p = prix(a)
					n[a.cle] += 1
					local plus = gains(def, Mode, n, table.clone(e), 0) - base
					n[a.cle] -= 1
					local delai = if plus > 0 then p / plus else p / math.max(0.01, base) * 6
					if delai < note then
						choix, note = a, delai
					end
				end
			end
			if choix and solde >= prix(choix) and prix(choix) < objectif * 0.6 then
				solde -= prix(choix)
				n[choix.cle] += 1
				table.insert(r.achats, { t = t, cle = choix.cle, niveau = n[choix.cle], tour = #r.renaissances })
				if #r.renaissances == 0 then
					r.niveaux[choix.cle] = n[choix.cle]
				end
			end
		end
	end
	r.Mode = Mode
	return r
end

return M
