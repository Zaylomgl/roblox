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

local identifiants = boutique.fictifs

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
	-- ni en passant par la monnaie : là où elle améliore une chance, aucun article n'en donne
	local modes = { avec = 0, sans = 0 }
	for mode, nom in PAR_MODE do
		local ameliore = false
		for _, a in monde.mode(mode).ameliorations do
			local fr, en = a.effet(1)
			ameliore = ameliore or string.find(string.lower(`{fr} {en}`), "chance") ~= nil
			ameliore = ameliore or string.find(string.lower(en), "luck") ~= nil
		end
		local packs = 0
		for _, a in boutique.configuration(monde.definition(nom), {}).PRODUITS do
			packs += if a.monnaie then 1 else 0
		end
		ameliore = ameliore or mode == "jardin" -- une graine se paie en monnaie, et sa plante mute au hasard
		assert(packs == (if ameliore or mode == "nuits" then 0 else 3), `{mode} : {packs} packs de monnaie`)
		modes[if ameliore then "avec" else "sans"] += 1
	end
	t.egal(modes.avec, 3) -- la canne, le marteau et les graines
	t.vrai(modes.sans >= 3)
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

local function partie(nom, ids, jeux)
	local game, R = assembler.place(nom, { boutique = ids, jeux = jeux })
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

M["monde sans page Roblox : pas de bouton boutique, rien de réservé aux pass n'est montré"] = function(t)
	local vrai = partie("fjord", identifiants("fjord"))
	t.egal(texte(vrai.arrive("Lina", 1).PlayerGui, "🛒").Visible, true)
	local p = partie("fjord", {})
	local a = p.arrive("Lina", 1)
	t.egal(texte(a.PlayerGui, "🛒").Visible, false)
	t.egal(texte(a.PlayerGui, "🎁").Visible, true)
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

--------------------------------------------------------------------------------
-- Badges et autres mondes
--------------------------------------------------------------------------------

M["badges : cinq par mode, noms distincts, dans les deux langues, et chacun peut être gagné"] = function(t)
	for mode in PAR_MODE do
		local vus, liste = {}, boutique.Contenu.badges(mode)
		t.egal(#liste, 5) -- au-delà, Roblox les fait payer
		for _, b in liste do
			t.faux(vus[b.cle] or vus[b.en] or vus[b.fr])
			vus[b.cle], vus[b.en], vus[b.fr] = true, true, true
			t.vrai(#b.en <= 50 and #b.detailFr > 5 and #b.detailEn > 5 and b.detailFr ~= b.detailEn)
			t.faux(string.find(b.detailFr .. b.detailEn, "%", 1, true) ~= nil)
		end
	end
end

M["badges : donnés une fois, redemandés après une panne, et jamais sans page Roblox"] = function(t)
	local sans = partie("fjord", {}, {})
	sans.API.donneesJeu(sans.arrive("Lina", 1)).compte.marche = 1e6
	sans.m:avancer(30)
	t.egal(sans.m.badgesDemandes, 0)
	local ids = { Bienvenue = 11, Palier1 = 12, Palier2 = 13, Palier3 = 14, Explorateur = 15 }
	local p = partie("dinos", {}, { dinos = { placeId = 1, badges = ids } })
	local a = p.arrive("Lina", 1)
	local d = p.API.donneesJeu(a)
	p.m:avancer(12)
	t.egal(p.m.badgesDemandes, 0) -- rien n'est encore mérité
	p.m.badgesEnPanne = 1
	d.compte.oeuf = 10
	p.m:avancer(11)
	t.egal(p.m.badgesDemandes, 1)
	t.egal(d.badges.Palier1, nil) -- pas noté tant que Roblox n'a pas confirmé
	p.m:avancer(66)
	t.egal(d.badges.Palier1, true)
	t.vrai(p.m.badges[1][12])
	d.compte.oeuf = 120
	for _, l in p.R.def.lieux do
		d.lieux[l.cle] = true
	end
	p.m:avancer(20)
	t.vrai(p.m.badges[1][13] and p.m.badges[1][15])
	t.faux(p.m.badges[1][14] or p.m.badges[1][11])
	-- déjà eu, mais oublié par la sauvegarde : redemandé une fois, puis retenu
	local avant = p.m.badgesDemandes
	d.badges.Palier1 = nil
	p.m:avancer(40)
	t.egal(d.badges.Palier1, true)
	t.egal(p.m.badgesDemandes, avant + 1)
	p.sansErreur()
end

M["autres mondes : proposés s'ils ont leur page, avec un vrai départ et sans rafale"] = function(t)
	local seul = partie("fjord", {}, { fjord = { placeId = 7 } }) -- le seul publié : rien à proposer
	t.egal(#seul.m:requerir(seul.game:GetService("ReplicatedStorage").Partage.Configuration).MONDES, 0)
	local jeux = { fjord = { placeId = 7 }, dinos = { placeId = 8 }, ["tour-volcan"] = { placeId = 9 } }
	local p = partie("fjord", {}, jeux)
	local a = p.arrive("Lina", 1)
	local liste
	for _, e in p.m.evenementsClient do
		local x = e.args[1]
		liste = if type(x) == "table" and x.mondes then x.mondes else liste
	end
	t.egal(#liste, 1)
	t.vrai(string.find(liste[1].titre, monde.definition("dinos").titre, 1, true) ~= nil)
	for _, absurde in { 0, 2, "x", -1, 1.5 } do
		p.demander(a, "autre_monde", absurde)
	end
	t.egal(#p.m.departs, 0)
	p.demander(a, "autre_monde", 1)
	p.demander(a, "autre_monde", 1)
	t.egal(#p.m.departs, 1)
	t.egal(p.m.departs[1].place, 8)
	t.egal(p.m.departs[1].joueur, a)
	p.m:signal(p.game:GetService("TeleportService"), "TeleportInitFailed"):Fire(a)
	p.m:avancer(0.5)
	t.vrai(p.note("Voyage impossible", a))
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
		local prix = 0 -- boutons d'achat, avec leur vrai prix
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
	-- à la forge, les chances affichées sont celles du tirage, marteau porté compris
	local Contenu = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Contenu)
	ctx.def, ctx.Contenu = p.R.def, Contenu
	s.donnees = p.API.donneesJeu(a)
	local function affichees()
		for _, x in p.mode.fiche(ctx, s).lignes do
			if x.cle == "Chances" then
				return x.basFr
			end
		end
		return ""
	end
	local sans, texteSans = p.mode.chances(ctx, p.mode.soin(ctx, s))[1], affichees()
	s.donnees.equipe["4"] = { r = 3, q = 3, o = 1 }
	local avec, texteAvec = p.mode.chances(ctx, p.mode.soin(ctx, s))[1], affichees()
	t.vrai(avec < sans and texteAvec ~= texteSans) -- moins de pièces ordinaires, et cela se voit
	t.vrai(string.find(texteAvec, Contenu.pourcent(avec), 1, true) ~= nil)
end
local function sacGeant(cle, places)
	return function(t, p, a, acheter)
		local function place()
			local jauge
			for _, e in p.m.evenementsClient do
				local x = e.args[1]
				jauge = if type(x) == "table" and x.jauges and e.joueur == a then x.jauges[1] else jauge
			end
			return jauge.max
		end
		t.egal(place(), places)
		acheter(cle)
		t.egal(place(), places * 2)
	end
end
EFFETS.peche, EFFETS.jardin = sacGeant("PanierGeant", 8), sacGeant("PanierGeant", 10)
EFFETS.refuge = sacGeant("SacGeant", 12)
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
	-- une deuxième fête achetée pendant la première attend son tour, et on le dit
	t.egal(p.m:recu(b, p.ids.Fete, "f2"), ACCORDE)
	p.m:avancer(1)
	t.vrai(p.note("la tienne commencera juste après", b))
	t.egal(p.API.donneesJeu(b).fetes, 1)
	-- à l'autre bout du monde, on voit encore des fusées
	b.Character:PivotTo(roblox.CFrame.new(900, p.R.hauteur(900, 900) + 4, 900))
	local deja = #p.m.evenementsClient
	p.m:avancer(11)
	local loin = 0
	for k = deja + 1, #p.m.evenementsClient do
		local e = p.m.evenementsClient[k]
		local x = e.args[1]
		loin += if type(x) == "table" and x.type == "fusee" and e.joueur == b then 1 else 0
	end
	t.vrai(loin >= 2)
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
	t.egal(p.API.donneesJeu(b).fetes, 0) -- la deuxième a commencé toute seule
	t.vrai(p.note("Tom offre une fête") and jauge())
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
	t.vrai(p.note("t'attendent dans ton carnet", a))
	p.demander(a, "trainee", "comete")
	p.demander(a, "cape", "etoilee")
	t.egal(a:GetAttribute("Trainee"), "comete")
	t.vrai(a.Character:FindFirstChild("Accroche_cape_etoilee") ~= nil)
	t.vrai(texte(a.Character, "💛") ~= nil)
	-- à la visite suivante, tout est encore là ; sans le pass, le choix ne donne rien
	p.m:retirerJoueur(a)
	p.m:avancer(1)
	local b = p.arrive("Lina", 1)
	t.faux(p.note("t'attendent dans ton carnet", b)) -- dit une fois, pas à chaque visite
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
