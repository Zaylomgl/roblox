--[[
	Boutique des mondes : les règles que tout article doit respecter (mondes/moteur/Boutique.luau),
	puis des achats joués dans le moteur simulé avec les vrais scripts, un monde par mode de jeu.

	La fenêtre d'achat, les prix par région et le versement des Robux ne se vérifient que dans
	Roblox, avec les articles créés sur la page du jeu.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Moteur = require("../lib/moteur")
local assembler = require("../../mondes/lib/assembler")
local boutique = require("../../mondes/lib/boutique")
local monde = require("../../mondes/lib/monde")

local M = {}
local Boutique = boutique.Boutique

-- Le premier monde de chaque mode, et tous les modes présents dans mondes/moteur/Modes.
local PAR_MODE = {}
for _, nom in monde.noms() do
	local def = monde.definition(nom)
	PAR_MODE[def.mode] = PAR_MODE[def.mode] or nom
end

-- Identifiants d'essai pour tous les articles d'un monde.
local function identifiants(nom)
	local ids, n = {}, 5000
	local c = boutique.configuration(monde.definition(nom), {})
	for _, liste in { c.PASSES, c.PRODUITS } do
		for _, a in liste do
			n += 1
			ids[a.cle] = n
		end
	end
	return ids
end

M["chaque mode a un monde et une boutique complète, en français et en anglais"] = function(t)
	for _, fichier in fs.readDir("mondes/moteur/Modes") do
		t.vrai(PAR_MODE[string.gsub(fichier, "%.luau$", "")] ~= nil)
	end
	for _, nom in monde.noms() do
		local vus = {}
		local c = boutique.configuration(monde.definition(nom), {})
		for _, liste in { c.PASSES, c.PRODUITS } do
			t.vrai(#liste > 0)
			for _, a in liste do
				t.faux(vus[a.cle] or vus[a.nom] or vus[a.nomEn])
				vus[a.cle], vus[a.nom], vus[a.nomEn] = true, true, true
				for _, champ in { "nom", "nomEn", "description", "descriptionEn" } do
					assert(type(a[champ]) == "string" and #a[champ] > 4, `{nom} / {a.cle} : {champ} manquant`)
				end
				assert(#a.nomEn <= 50, `{nom} / {a.cle} : nom de plus de 50 signes`)
				t.vrai(a.prix >= 5 and a.prix <= 400 and a.prix % 1 == 0)
				-- un article sans effet connu ferait payer pour rien
				t.vrai(a.monnaie ~= nil or a.multiplicateurMonnaie ~= nil or a.effet ~= nil)
			end
		end
	end
end

M["rien de payant n'est tiré au sort ni n'augmente une chance"] = function(t)
	for _, nom in monde.noms() do
		local c = boutique.configuration(monde.definition(nom), {})
		for _, liste in { c.PASSES, c.PRODUITS } do
			for _, a in liste do
				local textes =
					string.lower(table.concat({ a.nom, a.nomEn, a.description, a.descriptionEn, a.cle }, " "))
				for _, mot in
					{ "chance", "luck", "odds", "hasard", "random", "loterie", "lucky", "mystère", "mystery" }
				do
					assert(not string.find(textes, mot, 1, true), `{nom} / {a.cle} vend de la chance : « {mot} »`)
				end
			end
		end
	end
	t.vrai(true)
end

M["packs : montant écrit en toutes lettres, jamais de quoi finir le jeu, meilleur prix en grand"] = function(t)
	for mode, nom in PAR_MODE do
		local c = boutique.configuration(monde.definition(nom), {})
		local cycle = Boutique.cycle(monde.mode(mode))
		local avant, somme = 0, 0
		for _, a in c.PRODUITS do
			if a.monnaie then
				t.vrai(string.find(a.nom, Boutique.nombre(a.monnaie, " "), 1, true) ~= nil)
				t.vrai(string.find(a.nomEn, Boutique.nombre(a.monnaie, ","), 1, true) ~= nil)
				t.vrai(a.monnaie / a.prix > avant)
				avant = a.monnaie / a.prix
				somme += a.monnaie
			end
		end
		assert(somme < cycle * 0.6, `{mode} : les trois packs paient {somme} d'un cycle de {cycle}`)
	end
end

M["survie : rien de payant n'aide à gagner"] = function(t)
	for _, nom in monde.noms() do
		if monde.definition(nom).mode == "nuits" then
			local c = boutique.configuration(monde.definition(nom), {})
			for _, liste in { c.PASSES, c.PRODUITS } do
				for _, a in liste do
					t.egal(a.monnaie, nil)
					t.egal(a.multiplicateurMonnaie, nil)
					t.vrai((a.fois or 1) == 1)
				end
			end
		end
	end
end

M["nombres : espaces en français, virgules en anglais"] = function(t)
	t.egal(Boutique.nombre(950, " "), "950")
	t.egal(Boutique.nombre(15000, " "), "15 000")
	t.egal(Boutique.nombre(1234567, ","), "1,234,567")
	t.egal(Boutique.minuscule("Éclats"), "éclats")
end

M["configuration écrite dans la place : relue à l'identique, un magasin de sauvegardes par monde"] = function(t)
	local magasins = {}
	for _, nom in monde.noms() do
		local def = monde.definition(nom)
		local c = boutique.configuration(def, { DoubleMonnaie = 7, Soutien = 8 })
		local relue = luau.load(boutique.source(def, { DoubleMonnaie = 7, Soutien = 8 }))()
		t.egal(boutique.ecrire(relue, ""), boutique.ecrire(c, ""))
		for _, p in relue.PASSES do
			t.egal(p.id, ({ DoubleMonnaie = 7, Soutien = 8 })[p.cle] or 0)
		end
		t.faux(magasins[c.NOM_DATASTORE] or c.NOM_DATASTORE == "Joueurs_v1")
		magasins[c.NOM_DATASTORE] = true
	end
end

--------------------------------------------------------------------------------
-- Achats joués
--------------------------------------------------------------------------------

local ACCORDE = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
local PAS_ENCORE = roblox.Enum.ProductPurchaseDecision.NotProcessedYet

local function partie(nom, ids)
	local game, R = assembler.place(nom, { boutique = ids })
	local ws = game:GetService("Workspace")
	ws.Monde:SetAttribute("RayonRelief", 170)
	local m = Moteur.nouveau(game)
	m.sol = R.hauteur
	m:demarrerServeur()
	local serveur = game:GetService("ServerScriptService")
	local p = { m = m, game = game, R = R, ids = ids }
	p.API = m:requerir(serveur.Noyau.API)
	p.mode = m:requerir(serveur.Monde.Mode)
	function p.arrive(prenom, id, langue)
		local joueur = m:ajouterJoueur(prenom, id, langue)
		m:avancer(2)
		return joueur
	end
	function p.solde(joueur)
		return joueur.leaderstats:GetChildren()[1].Value
	end
	function p.demander(joueur, ...)
		m:demander(game:GetService("ReplicatedStorage").MondeMessages.VersServeur, joueur, ...)
		m:avancer(0.6)
	end
	function p.vitesse(joueur)
		return joueur.Character.Humanoid.WalkSpeed
	end
	function p.note(motif, joueur)
		for _, e in m.evenementsClient do
			local x = e.args[1]
			if type(x) == "table" and x.type == "note" and (e.joueur == nil or joueur == nil or e.joueur == joueur) then
				if string.find(x.fr, motif, 1, true) then
					return true
				end
			end
		end
		return false
	end
	function p.sansErreur()
		if #m.erreurs > 0 then
			error(m.erreurs[1])
		end
	end
	return p
end

local function texte(racine, motif)
	return Moteur.trouver(racine, function(d)
		return (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(d.Text, motif, 1, true) ~= nil
	end)
end

M["monde sans page Roblox : boutique vide, rien de réservé aux pass n'est montré"] = function(t)
	local p = partie("fjord", {})
	local a = p.arrive("Lina", 1)
	t.vrai(texte(a.PlayerGui, "La boutique ouvre bientôt") ~= nil)
	for _, e in p.m.evenementsClient do
		local x = e.args[1]
		if type(x) == "table" and x.collection then
			for _, liste in x.collection do
				for _, o in liste do
					t.faux(o.cle == "comete" or o.cle == "etoilee")
				end
			end
		end
	end
	p.sansErreur()
end

for mode, nom in PAR_MODE do
	M[`{mode} ({nom}) : articles montrés avec leur prix, packs crédités une seule fois`] = function(t)
		local p = partie(nom, identifiants(nom))
		local a = p.arrive("Lina", 1, "en-us")
		local c = boutique.configuration(p.R.def, p.ids)
		for _, liste in { c.PASSES, c.PRODUITS } do
			for _, article in liste do
				t.vrai(texte(a.PlayerGui, article.nomEn) ~= nil)
			end
		end
		local _, prix = 0, 0
		for _, d in a.PlayerGui:GetDescendants() do
			prix += if d:IsA("TextButton") and string.sub(d.Text, 1, 3) == "R$ " then 1 else 0
		end
		t.egal(prix, #c.PASSES + #c.PRODUITS)
		for _, article in c.PRODUITS do
			if article.monnaie then
				local avant = p.solde(a)
				t.egal(p.m:recu(a, article.id, "recu-" .. article.cle), ACCORDE)
				t.egal(p.solde(a), avant + article.monnaie)
				t.egal(p.m:recu(a, article.id, "recu-" .. article.cle), ACCORDE)
				t.egal(p.solde(a), avant + article.monnaie)
			end
		end
		p.sansErreur()
	end
end

-- Ce que chaque pass de confort change vraiment.
local EFFETS = {}
function EFFETS.exploration(t, p, a, acheter)
	local pied = p.vitesse(a)
	p.demander(a, "monter")
	local avant = p.vitesse(a)
	acheter("SelleDeCourse")
	t.vrai(math.abs(p.vitesse(a) - avant * 1.25) < 0.01)
	p.demander(a, "monter")
	t.egal(p.vitesse(a), pied) -- à pied, rien ne change
end
function EFFETS.oeufs(t, p, a, acheter)
	local s = { achats = {}, donnees = { niveaux = {} } }
	t.egal(s.achats.eclosion, nil)
	acheter("CouveuseRoyale")
	local nid = p.game:GetService("Workspace").Monde.Jeu.Nid1
	local garde = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Garde)
	p.m.avantDeplacement = garde.autoriser
	p.m:actionner(nid.Oeuf1.Coquille, a)
	local enclos
	for _, e in p.game:GetService("Workspace").Monde.Jeu.Enclos:GetChildren() do
		if texte(e, "Lina") then
			enclos = e
		end
	end
	garde.autoriser(a)
	local avant = p.m:maintenant()
	a.Character:PivotTo(roblox.CFrame.new(enclos.Dalle.CFrame.Position + roblox.Vector3.new(0, 3, 0)))
	p.m:avancer(1.2)
	local dino = p.API.donneesJeu(a).dinos[1]
	local normale = p.R.def.jeu.rangs[1].eclosion
	t.vrai(math.abs(dino.f - avant - normale / 2) <= 2)
end
function EFFETS.mine(t, p, a, acheter)
	local ctx = {
		niveau = function()
			return 0
		end,
		achat = function(s, e)
			return s.achats[e] or 1
		end,
	}
	local s = { donnees = { equipe = {} }, achats = {} }
	t.egal(p.mode.capacite(ctx, s), 12)
	acheter("SacGeant")
	p.API.donneesJeu(a).sac = { ["1"] = 12 } -- plein sans le pass
	local filon = p.game:GetService("Workspace").Monde.Jeu.Filons1:GetChildren()[1]
	p.m:actionner(filon.Roche, a)
	t.faux(p.note("Sac plein"))
	p.API.donneesJeu(a).sac = { ["1"] = 24 }
	p.m:actionner(filon.Roche, a)
	t.vrai(p.note("Sac plein"))
end
function EFFETS.peche(t, p, a, acheter)
	local function place()
		local jauge
		for _, e in p.m.evenementsClient do
			local x = e.args[1]
			jauge = if type(x) == "table" and x.jauges and e.joueur == a then x.jauges[1] else jauge
		end
		return jauge.max
	end
	t.egal(place(), 8)
	acheter("PanierGeant")
	t.egal(place(), 16)
end
function EFFETS.ville(t, p, a, acheter)
	p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Evenements).attente = 1e9
	local function salaire() -- montant du prochain salaire versé
		local deja = #p.m.evenementsClient
		p.m:avancer(62, 0.25)
		for k = deja + 1, #p.m.evenementsClient do
			local x = p.m.evenementsClient[k].args[1]
			local montant = type(x) == "table" and x.type == "note" and string.match(x.fr, "[Ss]alaire.-(%d+)")
			if montant then
				return tonumber(montant)
			end
		end
		error("aucun salaire versé en une minute")
	end
	p.m.avantDeplacement = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Garde).autoriser
	for _, borne in p.game:GetService("Workspace").Monde.Ville.Batiments:GetChildren() do
		if borne:GetAttribute("Service") == "livreur" then
			p.m:actionner(borne, a)
		end
	end
	t.egal(p.API.donneesJeu(a).metier, "livreur")
	local simple = salaire()
	acheter("DoubleSalaire")
	t.egal(salaire(), simple * 2)
end

for mode, f in EFFETS do
	local nom = PAR_MODE[mode]
	M[`{mode} ({nom}) : le pass de confort tient sa promesse`] = function(t)
		local p = partie(nom, identifiants(nom))
		local a = p.arrive("Lina", 1)
		f(t, p, a, function(cle)
			p.m:acheterPass(a, p.ids[cle])
			p.m:avancer(1)
		end)
		p.sansErreur()
	end
end

M["élan : gains doublés, décomptés en jouant, gardés pour la prochaine visite"] = function(t)
	local p = partie("fjord", identifiants("fjord"))
	local a = p.arrive("Lina", 1)
	local serveur = p.game:GetService("ServerScriptService")
	local evenements = p.m:requerir(serveur.Monde.Systemes.Evenements)
	evenements.attente = 1e9 -- pas d'heure dorée pendant la mesure
	t.egal(p.m:recu(a, p.ids.Elan, "e1"), ACCORDE)
	p.m:avancer(1)
	t.vrai(p.note("gains x2 pendant 15 min", a))
	local d = p.API.donneesJeu(a)
	t.vrai(d.elan > 880 and d.elan <= 900)
	t.vrai(p.m.datastores.Monde_fjord_v1.donnees.joueur_1.donnees.jeu.elan == 900) -- sauvegardé avant d'être accordé
	t.egal(p.m:recu(a, p.ids.Elan, "e2"), ACCORDE)
	t.vrai(d.elan > 1700) -- deux achats s'ajoutent
	p.m:retirerJoueur(a)
	p.m:avancer(1)
	local laisse = p.m.datastores.Monde_fjord_v1.donnees.joueur_1.donnees.jeu.elan
	p.m:sauter(86400)
	local b = p.arrive("Lina", 1)
	local reste = p.API.donneesJeu(b).elan
	assert(laisse - reste < 6 and reste < laisse, `élan : {laisse} en partant, {reste} en revenant`)
	p.API.donneesJeu(b).elan = 0.3
	p.m:avancer(1)
	t.egal(p.API.donneesJeu(b).elan, 0)
	t.vrai(p.note("élan est fini", b))
	p.sansErreur()
end

M["fête : tout le serveur est prévenu, voit les fusées et gagne deux fois plus, puis tout s'arrête"] = function(t)
	local p = partie("fjord", identifiants("fjord"))
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2, "en-us")
	p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Evenements).attente = 1e9
	t.egal(p.m:recu(a, p.ids.Fete, "f1"), ACCORDE)
	p.m:avancer(12)
	t.vrai(p.note("Lina offre une fête"))
	local fusees = 0
	for _, e in p.m.evenementsClient do
		local x = e.args[1]
		fusees += if type(x) == "table" and x.type == "fusee" and e.joueur == b then 1 else 0
	end
	t.vrai(fusees >= 2)
	t.egal(p.API.donneesJeu(a).fetes, 0)
	local function jauge()
		local trouvee = false
		for _, e in p.m.evenementsClient do
			local x = e.args[1]
			if type(x) == "table" and x.jauges and e.joueur == b then
				trouvee = false
				for _, j in x.jauges do
					trouvee = trouvee or j.icone == "🎉"
				end
			end
		end
		return trouvee
	end
	t.vrai(jauge())
	p.m:avancer(600, 0.5)
	t.faux(jauge())
	p.sansErreur()
end

M["Ami du monde : comète, cape et cœur près du titre, repris si le pass disparaît"] = function(t)
	local p = partie("nuits", identifiants("nuits"))
	local a = p.arrive("Lina", 1)
	p.demander(a, "trainee", "comete")
	t.egal(a:GetAttribute("Trainee"), nil)
	t.vrai(p.note("Ami du monde", a))
	p.m:acheterPass(a, p.ids.Soutien)
	p.demander(a, "trainee", "comete")
	p.demander(a, "cape", "etoilee")
	t.egal(a:GetAttribute("Trainee"), "comete")
	t.vrai(a.Character:FindFirstChild("Accroche_cape_etoilee") ~= nil)
	t.vrai(texte(a.Character, "💛") ~= nil)
	-- à la visite suivante, tout est encore là ; sans le pass, le choix ne donne rien
	p.m:retirerJoueur(a)
	p.m:avancer(1)
	local b = p.arrive("Lina", 1)
	t.egal(b:GetAttribute("Trainee"), "comete")
	t.vrai(b.Character:FindFirstChild("Accroche_cape_etoilee") ~= nil)
	p.m:retirerJoueur(b)
	p.m:avancer(1)
	p.m.passesPossedes[1] = nil
	local c = p.arrive("Lina", 1)
	t.egal(c:GetAttribute("Trainee"), nil)
	t.egal(c.Character:FindFirstChild("Accroche_cape_etoilee"), nil)
	p.sansErreur()
end

M["récompense du jour : elle suit la progression du joueur, et l'écran montre le vrai montant"] = function(t)
	local p = partie("fjord", {})
	local a = p.arrive("Lina", 1)
	t.vrai(texte(a.PlayerGui, "Réclamer 💠 40") ~= nil)
	local d = p.API.donneesJeu(a)
	d.niveaux = { vitesse = 6, monture = 4, aimant = 4 }
	p.API.actualiser(a)
	local bouton = texte(a.PlayerGui, "Réclamer 💠 ")
	local annonce = tonumber(string.match(bouton.Text, "(%d+)$"))
	t.vrai(annonce > 400)
	local avant = p.solde(a)
	p.m:cliquer(bouton)
	t.egal(p.solde(a) - avant, annonce)
	p.sansErreur()
end

M["achat avant que le monde soit prêt : refusé sans rien perdre, Roblox le renverra"] = function(t)
	local p = partie("fjord", identifiants("fjord"))
	local a = p.arrive("Lina", 1)
	local d = p.API.donneesJeu(a)
	local f = p.API._produits.Elan
	p.API._produits.Elan = nil
	t.egal(p.m:recu(a, p.ids.Elan, "tot"), PAS_ENCORE)
	p.API._produits.Elan = function(jeu)
		jeu.lieux.faux = true
		error("panne au milieu du crédit")
	end
	t.egal(p.m:recu(a, p.ids.Elan, "tot"), PAS_ENCORE)
	t.egal(d.lieux.faux, nil)
	t.vrai(p.API.donneesJeu(a) == d) -- toujours la même table : le jeu continue d'écrire au bon endroit
	p.API._produits.Elan = f
	t.egal(p.m:recu(a, p.ids.Elan, "tot"), ACCORDE)
	t.vrai(d.elan > 800)
	p.sansErreur()
end

return M
