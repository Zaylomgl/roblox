--[[
	Effets de ce qui s'achète en Robux (articles : moteur/Boutique.luau, vente : noyau). Un pass
	agit dès que Roblox confirme qu'il est à nous ; un produit laisse dans la sauvegarde un crédit
	que le jeu consomme ici : rien n'est perdu si le serveur s'arrête juste après l'achat.

	- `elan` : secondes de gains doublés, décomptées seulement pendant que l'on joue ;
	- `fetes` : fêtes offertes au serveur, lancées l'une après l'autre.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Configuration = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Configuration"))

local M = {}

local FUSEE = 5 -- secondes entre deux fusées d'une fête
local ctx
local produits = {} -- [effet] = article
local fete = nil -- { reste, fusee }

-- Ce pass est-il en vente dans ce monde ? (identifiant créé sur Roblox)
function M.enVente(cle)
	for _, p in Configuration.PASSES do
		if p.cle == cle then
			return p.id ~= 0
		end
	end
	return false
end

local function appliquer(s)
	table.clear(s.achats)
	for _, p in Configuration.PASSES do
		if p.effet and ctx.API.possedePass(s.joueur, p.cle) then
			s.achats[p.effet] = p.fois or 1
		end
	end
	ctx.ajusterVitesse(s)
	ctx.systemes.Compagnons.revoir(ctx, s)
	if s.joueur.Character and s.carnet ~= nil then
		ctx.systemes.Carnet.apparu(ctx, s, s.joueur.Character) -- le cœur près du titre
	end
	if s.achats.soutien and not s.donnees.merci then -- ce pass donne des choses à choisir : dire où, une fois
		s.donnees.merci = true
		ctx.noter(
			s,
			"💛 Merci ! Ta cape étoilée et ta traînée comète t'attendent dans ton carnet 📖",
			"💛 Thank you! Your starry cape and comet trail are waiting in your journal 📖",
			"rare"
		)
	end
	s.change = true
end

local function credit(d, cle)
	local n = d[cle]
	return if type(n) == "number" and n == n and n > 0 then n else 0
end

function M.preparer(c)
	ctx = c
	for _, p in Configuration.PRODUITS do
		if p.effet then
			produits[p.effet] = p
		end
	end
	if produits.elan then
		c.API.surProduit(produits.elan.cle, function(d)
			d.elan = credit(d, "elan") + produits.elan.duree
			return true
		end)
	end
	if produits.fete then
		c.API.surProduit(produits.fete.cle, function(d)
			d.fetes = credit(d, "fetes") + 1
			return true
		end)
	end
	c.API.surPasses(function(joueur)
		local s = c.sessions[joueur]
		if s and s.pret then
			appliquer(s)
		end
	end)
	-- la récompense du jour suit la progression : elle paie toujours une amélioration utile
	c.API.surRecompense(function(joueur)
		local s = c.sessions[joueur]
		if not s or not s.pret then
			return 1
		end
		return c.echelle(s) / Configuration.RECOMPENSES_QUOTIDIENNES[1]
	end)
end

function M.entrer(_, s)
	local d = s.donnees
	d.elan, d.fetes = credit(d, "elan"), credit(d, "fetes")
	s.elanVu = 0 -- élan déjà annoncé à ce joueur
end

function M.apparu(_, s)
	if not s.achatsVus then -- premier personnage : le joueur est prêt, ses passes peut-être déjà connus
		s.achatsVus = true
		appliquer(s)
		ctx.API.actualiser(s.joueur)
	end
end

local function minutes(secondes)
	return math.ceil(secondes / 60)
end

local function elan(s, dt)
	local d = s.donnees
	if d.elan <= 0 then
		return
	end
	if d.elan > s.elanVu then -- acheté à l'instant, ou retrouvé en arrivant
		local n = minutes(d.elan)
		ctx.noter(s, `⚡ Élan : tes gains x2 pendant {n} min`, `⚡ Boost: 2x your earnings for {n} min`, "rare")
		s.change = true
	end
	s.bonus.elan = produits.elan and produits.elan.fois or 2
	local avant = minutes(d.elan)
	d.elan = math.max(0, d.elan - dt)
	s.elanVu = d.elan
	if d.elan == 0 then
		s.bonus.elan = nil
		ctx.noter(s, "⚡ Ton élan est fini", "⚡ Your boost is over")
	end
	if minutes(d.elan) ~= avant then
		s.change = true
	end
end

-- Le temps restant est affiché chez tout le monde.
local function rafraichir()
	for _, s in ctx.sessions do
		s.change = true
	end
end

local function lancerFete(s)
	local p = produits.fete
	s.donnees.fetes -= 1
	fete = { reste = p.duree, fusee = 0 }
	rafraichir()
	local qui, n = s.joueur.Name, minutes(p.duree)
	if p.fois > 1 then
		ctx.bonus.fete = p.fois
		ctx.noter(
			nil,
			`🎉 {qui} offre une fête à tout le monde : gains x{p.fois} pendant {n} min !`,
			`🎉 {qui} throws a party for everyone: {p.fois}x earnings for {n} min!`,
			"rare"
		)
	else
		ctx.noter(
			nil,
			`🎆 {qui} offre un feu d'artifice à tout le monde !`,
			`🎆 {qui} treats everyone to fireworks!`,
			"rare"
		)
	end
end

local function feter(dt)
	local avant = minutes(fete.reste)
	fete.reste -= dt
	fete.fusee -= dt
	if fete.fusee <= 0 then
		fete.fusee = FUSEE
		local tirees = {} -- une fusée près de chacun ; un groupe partage la même
		for _, s in ctx.systemes.Evenements.presents(ctx) do
			local p, seul = ctx.racine(s).CFrame.Position, true
			for _, q in tirees do
				seul = seul and (q - p).Magnitude > 200
			end
			if seul then
				table.insert(tirees, p)
				local a = ctx.hasard:NextNumber(0, math.pi * 2)
				ctx.systemes.Ensemble.tirer(ctx, p + Vector3.new(math.cos(a) * 26, 0, math.sin(a) * 26))
			end
		end
	end
	local finie = fete.reste <= 0
	if finie then
		fete, ctx.bonus.fete = nil, nil
	end
	if finie or minutes(fete.reste) ~= avant then
		rafraichir()
	end
end

function M.pas(_, dt)
	for _, s in ctx.sessions do
		if s.pret then
			elan(s, dt)
			local attend = if produits.fete then s.donnees.fetes else 0
			if attend > 0 and not fete and ctx.vivant(s) then
				lancerFete(s)
			elseif attend > (s.fetesVues or 0) and fete then
				ctx.noter(
					s,
					"🎉 Une fête est déjà en cours : la tienne commencera juste après",
					"🎉 A party is already on: yours starts right after it",
					"rare"
				)
			end
			s.fetesVues = s.donnees.fetes
		end
	end
	if fete then
		feter(dt)
	end
end

-- Temps restants, à côté des jauges du mode.
function M.etat(_, s, message)
	local d = s.donnees
	local function reste(icone, secondes, duree)
		table.insert(
			message.jauges,
			{ icone = icone, valeur = minutes(secondes), max = minutes(duree), minutes = true }
		)
	end
	if d.elan > 0 and produits.elan then
		reste("⚡", d.elan, produits.elan.duree)
	end
	if fete and ctx.bonus.fete then
		reste("🎉", fete.reste, produits.fete.duree)
	end
end

return M
