--[[
	Tests des mondes (mondes/) : le relief est toujours le même, les sentiers se marchent,
	les lieux sont au sec, et chaque mode est joué dans le moteur simulé avec les vrais
	scripts du fichier .rbxl. Le rendu, la physique et les animations ne se vérifient que
	dans Roblox.

	MONDES=fjord,mine lune run pipeline/test mondes   → seulement ces mondes
]]

local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Moteur = require("../lib/moteur")
local assembler = require("../../mondes/lib/assembler")
local monde = require("../../mondes/lib/monde")

local M = {}
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local choix = process.env.MONDES
local function retenu(nom: string): boolean
	return not choix or table.find(string.split(choix, ","), nom) ~= nil
end

--------------------------------------------------------------------------------
-- Relief
--------------------------------------------------------------------------------

local function hauteurVoxel(b, a, c) -- sommet du sol (hors eau, hors arbres suspendus) d'une colonne
	local h = b.y
	for k = 1, b.ny do
		local m, o = b.matieres[a][k][c], b.occupations[a][k][c]
		if m <= 1 or o <= 0 then
			break
		end
		h = b.y + (k - 1 + o) * 4
	end
	return h
end

for _, nom in monde.noms() do
	if retenu(nom) then
		M[`{nom} : relief identique à chaque calcul`] = function(t)
			local A, B = monde.relief(nom), monde.relief(nom)
			t.egal(A.empreinte(), B.empreinte())
			local d = A.lieux.depart
			local i, j = math.floor(d.x / 128), math.floor(d.z / 128)
			local a, b = A.bloc(i, j, monde.PALETTE), B.bloc(i, j, monde.PALETTE)
			t.egal(a.ny, b.ny)
			for x = 1, 32, 5 do
				for y = 1, a.ny do
					for z = 1, 32, 5 do
						t.egal(a.occupations[x][y][z], b.occupations[x][y][z])
						t.egal(a.matieres[x][y][z], b.matieres[x][y][z])
					end
				end
			end
		end

		M[`{nom} : chaque lieu est plat, au sec, à la hauteur annoncée`] = function(t)
			local R = monde.relief(nom)
			for _, l in R.def.lieux do
				if l.genre ~= "ville" then
					for k = 0, 7 do
						local a = k * math.pi / 4
						local h = R.hauteur(l.x + math.cos(a) * l.r * 0.6, l.z + math.sin(a) * l.r * 0.6)
						if math.abs(h - l.y) > 2.6 then
							error(`{l.cle} : sol à {h}, lieu à {l.y}`)
						end
					end
				end
				t.vrai(not R.def.mer or l.y > R.def.mer + 3)
			end
		end

		M[`{nom} : tous les lieux se rejoignent à pied par les sentiers`] = function(t)
			local R = monde.relief(nom)
			local relies = { depart = true }
			for _, chemin in R.def.chemins do
				local touche = nom == "ville" -- les rues relient tout
				for _, p in ipairs(chemin) do
					touche = touche or relies[p] == true
				end
				for _, p in ipairs(chemin) do
					if touche and type(p) == "string" then
						relies[p] = true
					end
				end
			end
			for _, l in R.def.lieux do
				if not relies[l.cle] and l.genre ~= "plage" then
					error(`{l.cle} n'est sur aucun sentier relié au départ`)
				end
			end
			-- le long du sentier : jamais une marche infranchissable, jamais sous l'eau
			for _, points in R.chemins do
				for i = 1, #points - 1 do
					local a, b = points[i], points[i + 1]
					if not a.pont and not b.pont then
						local n = 6
						local avant = R.hauteur(a.x, a.z)
						for k = 1, n do
							local x, z = a.x + (b.x - a.x) * k / n, a.z + (b.z - a.z) * k / n
							local h = R.hauteur(x, z)
							local d = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) / n
							if math.abs(h - avant) > d * 1.15 + 0.6 then -- 49° : au-delà, un personnage glisse
								error(
									`marche de {math.abs(h - avant)} sur {d} studs en {math.floor(x)}, {math.floor(z)}`
								)
							end
							if R.def.mer and h < R.def.mer + 1.5 then
								error(`sentier dans l'eau en {math.floor(x)}, {math.floor(z)}`)
							end
							avant = h
						end
					end
				end
			end
			t.vrai(true)
		end

		M[`{nom} : le terrain écrit suit la hauteur annoncée`] = function(_)
			local R = monde.relief(nom)
			for _, l in R.def.lieux do
				local i, j = math.floor(l.x / 128), math.floor(l.z / 128)
				local b = R.bloc(i, j, monde.PALETTE)
				local a, c = math.floor((l.x - b.x) / 4) + 1, math.floor((l.z - b.z) / 4) + 1
				local vu, voulu = hauteurVoxel(b, a, c), R.hauteur(b.x + (a - 0.5) * 4, b.z + (c - 0.5) * 4)
				if math.abs(vu - voulu) > 1 then
					error(`{l.cle} : terrain à {vu}, attendu {voulu}`)
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Partie jouée dans le moteur simulé
--------------------------------------------------------------------------------

local function partie(nom: string, donnees, reglages)
	local game, R = assembler.place(nom)
	local ws = game:GetService("Workspace")
	ws.Monde:SetAttribute("RayonRelief", 170) -- relief réduit autour du départ : le reste a ses propres tests
	local m = Moteur.nouveau(game)
	m.sol = R.hauteur
	m.modeles3d = reglages and reglages.modeles3d
	if donnees then
		m:_datastore("Joueurs_v1").donnees["joueur_1"] = donnees
	end
	m:demarrerServeur()
	local p = {
		m = m,
		game = game,
		R = R,
		monde = ws.Monde,
		jeu = ws.Monde.Jeu,
		remote = game:GetService("ReplicatedStorage").MondeMessages.VersServeur,
	}
	function p.arrive(prenom, id, langue)
		local joueur = m:ajouterJoueur(prenom, id, langue)
		m:avancer(2)
		return joueur
	end
	function p.profil(joueur)
		return m:requerir(game:GetService("ServerScriptService").Noyau.API).donneesJeu(joueur)
	end
	function p.donner(joueur, montant)
		local API = m:requerir(game:GetService("ServerScriptService").Noyau.API)
		assert(API.ajouterMonnaie(joueur, montant, "test"))
	end
	function p.demander(joueur, ...)
		m:demander(p.remote, joueur, ...)
		m:avancer(0.6)
	end
	function p.aller(joueur, x, y, z)
		joueur.Character:PivotTo(CFrame.new(x, y, z))
		m:avancer(1.2)
	end
	function p.vers(joueur, cle)
		local l = R.lieux[cle]
		p.aller(joueur, l.x + 8, l.y + 3, l.z)
	end
	function p.messages(genre)
		local liste = {}
		for _, e in m.evenementsClient do
			if type(e.args[1]) == "table" and e.args[1].type == genre then
				table.insert(liste, e.args[1])
			end
		end
		return liste
	end
	function p.note(motif)
		for _, n in p.messages("note") do
			if string.find(n.fr, motif, 1, true) then
				assert(#n.en > 0, "note sans version anglaise")
				return true
			end
		end
		return false
	end
	function p.ecran(joueur)
		return joueur.PlayerGui.Monde
	end
	-- Tout ce que porte un personnage doit être libre et sans collision, sinon il est figé.
	function p.libre(joueur)
		for _, d in joueur.Character:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
				assert(not d.Anchored and not d.CanCollide and d.Massless, `{d:GetFullName()} fige le joueur`)
			end
		end
	end
	function p.sansErreur()
		if #m.erreurs > 0 then
			error(m.erreurs[1])
		end
	end
	return p
end

local function vitesse(joueur)
	return joueur.Character.Humanoid.WalkSpeed
end

local JEUX = {}

for _, nom in { "fjord", "canyon", "jungle", "automne", "volcan" } do
	JEUX[nom] = function(t)
		local p = partie(nom)
		local a = p.arrive("Lina", 1)
		p.sansErreur()
		local etats = p.messages("etat")
		t.vrai(#etats > 0)
		t.faux(p.ecran(a).Accueil.Visible)
		-- découvrir un lieu : payé une seule fois, puis on peut y voyager
		local cle = p.R.def.lieux[2].cle
		p.demander(a, "voyager", cle)
		t.vrai(
			(a.Character.HumanoidRootPart.CFrame.Position - Vector3.new(
				p.R.lieux[cle].x,
				p.R.lieux[cle].y,
				p.R.lieux[cle].z
			)).Magnitude > 200
		)
		p.vers(a, cle)
		t.vrai(p.profil(a).lieux[cle])
		t.vrai(p.note(p.R.lieux[cle].nom))
		p.vers(a, "depart")
		p.m:avancer(4)
		p.demander(a, "voyager", cle)
		local l = p.R.lieux[cle]
		t.vrai((a.Character.HumanoidRootPart.CFrame.Position - Vector3.new(l.x, l.y, l.z)).Magnitude < l.r * 1.4 + 12)
		-- trente éclats, au sec, ramassables une fois
		local eclats = p.messages("monde")[1].eclats
		t.egal(#eclats, 30)
		p.aller(a, eclats[1].X, eclats[1].Y, eclats[1].Z)
		t.vrai(p.profil(a).eclats["1"])
		-- monture : plus vite, puis à pied
		local pied = vitesse(a)
		p.demander(a, "monter")
		t.vrai(vitesse(a) > pied * 1.8)
		t.vrai(a.Character:FindFirstChild("Accroche_cheval") ~= nil)
		p.libre(a)
		p.demander(a, "monter")
		t.egal(vitesse(a), pied)
		t.vrai(a.Character:FindFirstChild("Accroche_cheval") == nil)
		-- amélioration : refusée sans argent, puis payée
		p.demander(a, "planer", true)
		t.vrai(a.Character:FindFirstChild("Accroche_planeur") ~= nil)
		p.donner(a, 5000)
		p.demander(a, "ameliorer", "vitesse")
		t.egal(p.profil(a).niveaux.vitesse, 1)
		t.vrai(vitesse(a) > pied)
		-- demandes absurdes : ignorées sans erreur
		p.demander(a, "ameliorer", "nimporte")
		p.demander(a, "ameliorer", 12)
		p.demander(a, "voyager", {})
		p.demander(a, "voyager", "ailleurs")
		p.sansErreur()
	end
end

function JEUX.dinos(t)
	local p = partie("dinos")
	local a = p.arrive("Lina", 1)
	p.sansErreur()
	local def = p.R.def
	local voler = function(rang)
		p.m:actionner(p.jeu["Nid" .. rang].Oeuf1.Coquille, a)
	end
	local serveur = p.game:GetService("ServerScriptService").Monde
	local mode = p.m:requerir(serveur.Mode)
	-- attrapé : l'œuf est perdu, retour à l'enclos
	voler(1)
	t.vrai(a.Character:FindFirstChild("Accroche_oeuf1") ~= nil)
	p.libre(a)
	p.m:avancer(6)
	t.vrai(p.note("Attrapé"))
	t.egal(#p.profil(a).dinos, 0)
	-- réussi : hors du territoire, puis déposé, puis éclos, puis revenu
	p.m:avancer(20)
	voler(1)
	local enclos = p.jeu.Enclos
	local mien
	for _, e in enclos:GetChildren() do
		for _, d in e.Enseigne:GetDescendants() do
			if d.Name == "Nom" and d.Text == "Lina" then
				mien = e
			end
		end
	end
	local porte = mien.Dalle.CFrame.Position
	p.aller(a, porte.X, porte.Y + 3, porte.Z)
	t.egal(#p.profil(a).dinos, 1)
	t.egal(p.profil(a).dinos[1].r, 1)
	p.m:avancer(def.jeu.rangs[1].eclosion + 6)
	t.vrai(mien:FindFirstChild("petit1") ~= nil)
	t.vrai(p.note("Voler") == false)
	-- la vitesse ouvre les nids un par un : fuite possible seulement après amélioration
	local function fuite(rang, niveau)
		local v = (18 + 2.4 * niveau) * mode.CHARGE
		local avance = 15 + v * mode.REVEIL
		local ecart = def.jeu.rangs[rang].vitesse - v
		return ecart <= 0 or avance - (9 + rang) > ecart * (mode.TERRITOIRE / v)
	end
	t.vrai(fuite(1, 0))
	t.faux(fuite(2, 0))
	t.faux(fuite(5, 6))
	for rang = 1, 5 do
		t.vrai(fuite(rang, 18))
	end
	-- neuf joueurs : le neuvième est prévenu et renvoyé, rien ne casse
	for k = 2, 9 do
		p.m:ajouterJoueur("J" .. k, k)
	end
	p.m:avancer(2)
	t.vrai(p.m.expulses[9] ~= nil)
	p.m:retirerJoueur(a)
	p.m:avancer(3)
	p.sansErreur()
end

function JEUX.mine(t)
	local p = partie("mine")
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2, "en-us")
	p.sansErreur()
	local filon = p.jeu.Filons1:GetChildren()[1]
	p.m:actionner(filon.Roche, a)
	p.m:actionner(filon.Roche, b)
	p.m:actionner(filon.Roche, a)
	-- le filon cède : les deux mineurs sont payés
	t.vrai((p.profil(a).sac["1"] or 0) >= 1)
	t.vrai((p.profil(b).sac["1"] or 0) >= 1)
	t.vrai(filon.Parent == nil)
	p.m:avancer(8)
	t.vrai(filon.Parent ~= nil)
	-- forger puis vendre
	p.profil(a).sac = { ["1"] = 3 }
	p.m:actionner(p.jeu.Enclume, a)
	t.egal(#p.profil(a).objets, 1)
	t.egal(p.profil(a).sac["1"], nil)
	p.m:actionner(p.jeu.Marchand, a)
	t.egal(#p.profil(a).objets, 0)
	t.vrai(p.note("Vendu"))
	-- sac plein
	p.profil(a).sac = { ["1"] = 12 }
	p.m:actionner(filon.Roche, a)
	t.vrai(p.note("Sac plein"))
	-- qualités : bornes du tirage, et la chance augmente vraiment
	local mode = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode)
	local ctx = { def = p.R.def }
	t.egal(mode.qualite(ctx, 0, 0), 1)
	t.egal(mode.qualite(ctx, 0, 0.9999), 5)
	local function rares(niveau)
		local n = 0
		for k = 0, 999 do
			n += if mode.qualite(ctx, niveau, k / 1000) >= 3 then 1 else 0
		end
		return n
	end
	t.vrai(rares(10) > rares(0) * 1.4)
	p.sansErreur()
end

function JEUX.peche(t)
	local p = partie("peche")
	local a = p.arrive("Lina", 1)
	p.sansErreur()
	-- au milieu de l'île : pas d'eau devant
	p.vers(a, "depart")
	p.demander(a, "lancer")
	t.vrai(p.note("Tourne-toi"))
	-- cherche un bord : point sur l'île, eau profonde devant
	local d = p.R.lieux.depart
	local bord
	for k = 0, 71 do
		local angle = k * math.pi / 36
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		for r = 60, 500, 6 do
			local q = Vector3.new(d.x, 0, d.z) + dir * r
			if p.R.hauteur(q.X, q.Z) < -4 then
				bord = bord or CFrame.lookAt(q - dir * 14 + Vector3.new(0, 8, 0), q + Vector3.new(0, 8, 0))
				break
			end
		end
	end
	a.Character:PivotTo(bord)
	p.demander(a, "ferrer", true) -- sans ligne : rien à gagner
	t.egal(#p.profil(a).panier, 0)
	p.demander(a, "lancer")
	t.egal(vitesse(a), 0)
	p.demander(a, "ferrer", true) -- trop tôt
	t.egal(#p.profil(a).panier, 0)
	p.m:avancer(6)
	t.vrai(#p.messages("touche") >= 1)
	p.demander(a, "ferrer", true)
	t.egal(#p.profil(a).panier, 1)
	t.vrai(vitesse(a) > 0)
	t.vrai(p.note("Nouvelle espèce"))
	-- raté
	p.demander(a, "lancer")
	p.m:avancer(5.2)
	p.demander(a, "ferrer", false)
	t.egal(#p.profil(a).panier, 1)
	p.m:actionner(p.jeu.Marchand, a)
	t.egal(#p.profil(a).panier, 0)
	-- cinq marchands, cinq eaux ; une canne trop faible est refusée
	local n = 0
	for _, e in p.jeu:GetChildren() do
		n += if e.Name == "Marchand" then 1 else 0
	end
	t.egal(n, 5)
	local mode = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode)
	for _, l in p.R.def.lieux do
		t.egal(mode.eau({ def = p.R.def }, Vector3.new(l.x, 0, l.z)), l.rang)
	end
	p.sansErreur()
end

function JEUX.nuits(t)
	local p = partie("nuits")
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2)
	p.sansErreur()
	local mode = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode)
	local E = mode.etat
	t.egal(mode.bois, 34)
	local buche = p.jeu.Buche
	p.m:actionner(buche, a)
	t.vrai(buche.Parent == nil)
	local avant = E.feu
	p.m:actionner(p.jeu.Feu, a)
	t.vrai(E.feu > avant)
	p.m:actionner(p.jeu.Coffre, a)
	t.vrai(p.note("et des bûches"))
	-- secourir
	local campeur = p.jeu.campeur1.PrimaryPart
	p.m:actionner(campeur, b)
	t.egal(E.secourus, 1)
	t.vrai((campeur.CFrame.Position - E.centre).Magnitude < 30)
	-- la nuit : a reste au feu, b s'éloigne
	E.feu = 100
	E.reste = 0.2
	p.vers(a, "depart")
	t.egal(E.phase, "nuit")
	local x, z = E.centre.X + 150, E.centre.Z
	b.Character:PivotTo(CFrame.new(x, p.R.hauteur(x, z) + 3, z))
	p.m:avancer(40)
	t.vrai(p.note("La Bête t'a eu"))
	t.egal(a.Character.Humanoid.Health, 100)
	local bete = E.bete.PrimaryPart.CFrame.Position
	t.vrai(Vector3.new(bete.X - E.centre.X, 0, bete.Z - E.centre.Z).Magnitude > mode.rayon())
	E.reste = 0.2
	p.m:avancer(1)
	t.egal(E.phase, "jour")
	t.egal(E.nuit, 2)
	t.egal(p.profil(a).record, 1)
	t.egal(p.profil(b).record, 0) -- dévoré : pas de prime
	-- feu éteint à l'aube : on recommence
	E.reste = 0.2
	p.m:avancer(1)
	E.feu, E.reste = 0, 0.2
	p.m:avancer(1)
	t.egal(E.nuit, 1)
	t.egal(E.secourus, 0)
	p.sansErreur()
end

function JEUX.ville(t)
	local p = partie("ville")
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2)
	p.sansErreur()
	local ville = p.monde.Ville
	t.egal(#ville.Maisons:GetChildren(), 32)
	p.m:actionner(ville.Maisons.Maison3.Boite, a)
	p.m:actionner(ville.Maisons.Maison3.Boite, b)
	t.vrai(p.note("C'est la maison de Lina"))
	p.m:actionner(ville.Maisons.Maison4.Boite, a) -- déménager libère l'ancienne
	p.m:actionner(ville.Maisons.Maison3.Boite, b)
	t.vrai(p.note("Maison n° 3"))
	local perso = p.m:reapparaitre(a)
	t.vrai((perso.HumanoidRootPart.CFrame.Position - ville.Maisons.Maison4:GetAttribute("Porte")).Magnitude < 8)
	-- chaque métier : embauche, mission, paie
	local bornes = {}
	for _, borne in ville.Batiments:GetChildren() do
		bornes[borne:GetAttribute("Service") or ""] = borne
	end
	local mode = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode)
	for cle, mission in mode.MISSIONS do
		p.m:actionner(bornes[cle], a)
		t.egal(p.profil(a).metier, cle)
		p.m:avancer(6)
		local reperes = p.messages("repere")
		local but = reperes[#reperes].point
		t.vrai(but ~= nil)
		p.aller(a, but.X, but.Y - 14, but.Z)
		p.m:avancer(mission.duree + 0.6)
		if not p.note(mission.finFr) then
			error(`mission jamais finie : {cle}`)
		end
	end
	p.demander(a, "monter")
	t.vrai(a.Character:FindFirstChild("Accroche_voiture1") ~= nil)
	p.libre(a)
	t.vrai(vitesse(a) >= 62)
	p.m:actionner(bornes.mairie, b)
	t.vrai(p.note("Prime d'habitant"))
	p.m:retirerJoueur(a)
	p.m:actionner(ville.Maisons.Maison4.Boite, b) -- maison libérée par le départ
	p.m:avancer(62)
	p.sansErreur()
end

--------------------------------------------------------------------------------
-- Nature en modèles 3D
--------------------------------------------------------------------------------

for nom in JEUX do
	if retenu(nom) then
		M[`{nom} : maillages et textures valides`] = function(t)
			local Nature = monde.Nature
			local def = require(`../../mondes/definitions/{nom}`)
			local catalogue = Nature.catalogue(def)
			for cle, m in catalogue.modeles do
				local avant = math.huge
				for detail = 1, 3 do
					local total = 0
					for _, maille in Nature.modele(m, detail) do
						local n = maille.nb
						t.egal(#maille.p, n * 3)
						t.egal(#maille.n, n * 3)
						t.egal(#maille.u, n * 2)
						t.egal(#maille.c, n)
						t.vrai(catalogue.textures[maille.texture] ~= nil)
						t.vrai(n <= 60000 and #maille.t / 3 <= 20000) -- limites de Roblox
						for _, i in maille.t do
							if i < 1 or i > n or i % 1 ~= 0 then
								error(`{cle} : sommet {i} inexistant`)
							end
						end
						for _, v in maille.p do
							if v ~= v or math.abs(v) > 200 then
								error(`{cle} : position {v}`)
							end
						end
						total += #maille.t / 3
					end
					t.vrai(total > 0 and total <= avant) -- jamais plus lourd de loin
					avant = total
				end
			end
			for cle, x in catalogue.textures do
				local r = Nature.texture({ genre = x.genre, o = x.o, cote = 32 })
				t.egal(buffer.len(r.couleur), r.cote * r.cote * 4)
				if x.genre == "feuillage" then -- ni vide ni plein : la feuille est découpée
					local pleins = 0
					for k = 3, r.cote * r.cote * 4 - 1, 4 do
						pleins += if buffer.readu8(r.couleur, k) > 127 then 1 else 0
					end
					local part = pleins / (r.cote * r.cote)
					if part < 0.03 or part > 0.95 then
						error(`{cle} : feuillage couvert à {part}`)
					end
				end
			end
		end

		M[`{nom} : forêt 3D, une seule forêt à l'écran`] = function(t)
			local p = partie(nom, nil, { modeles3d = true })
			p.monde:SetAttribute("CoteTextures", 32)
			local a = p.arrive("Lina", 1)
			p.m:avancer(6)
			-- près d'un arbre : son tronc doit être solide
			local rayon = 200
			local proches = {}
			while #proches == 0 and rayon < p.R.demi do
				rayon += 100
				proches = p.R.arbres(-rayon, -rayon, rayon, rayon)
			end
			local arbre = proches[1]
			p.aller(a, arbre.x + 6, arbre.y + 3, arbre.z)
			p.m:avancer(3)
			p.sansErreur()
			for _, ligne in p.m.journal do
				if string.find(ligne, "[Nature]", 1, true) then
					error(ligne)
				end
			end
			t.egal(p.monde:GetAttribute("NaturePrete"), "3d")
			t.egal(#p.monde.Arbres:GetChildren(), 0) -- arbres de secours retirés
			t.egal(#p.monde.Bords:GetChildren(), 0)
			local scene = p.game:GetService("Workspace").NatureLocale
			local modeles, troncs = 0, 0
			for _, o in scene:GetChildren() do
				if o.ClassName == "MeshPart" then
					modeles += 1
					t.vrai(o.Anchored and o:FindFirstChildOfClass("SurfaceAppearance") ~= nil)
				elseif o.Name == "Tronc" then
					troncs += 1
				end
			end
			t.vrai(modeles > 100)
			t.vrai(troncs > 0)
		end

		M[`{nom} : appareil sans modèles 3D, arbres simples`] = function(t)
			local p = partie(nom, nil, { modeles3d = true })
			p.m:avancer(1)
			p.m.modeles3d = false -- le serveur les accepte, l'appareil du joueur non
			p.arrive("Lina", 1)
			p.m:avancer(4)
			p.sansErreur()
			t.egal(p.monde:GetAttribute("NaturePrete"), "simple")
			for _, o in p.game:GetService("Workspace").NatureLocale:GetChildren() do
				t.vrai(o.ClassName == "Part" and o.Anchored)
			end
		end
	end
end

for nom, jeu in JEUX do
	if retenu(nom) then
		M[`{nom} : partie jouée`] = jeu
	end
end

return M
