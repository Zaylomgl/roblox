--[[
	Tests des mondes (mondes/) : le relief est toujours le même, les sentiers se marchent,
	les lieux sont au sec, et chaque mode est joué dans le moteur simulé avec les vrais
	scripts du fichier .rbxl. Le rendu, la physique et les animations ne se vérifient que
	dans Roblox.

	MONDES=fjord,mine lune run pipeline/test mondes   → seulement ces mondes
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Moteur = require("../lib/moteur")
local Creatures = require("../../mondes/lib/creatures")
local Decor = require("../../mondes/lib/decor")
local Monstres = require("../../mondes/lib/monstres")
local Depart = require("../../mondes/lib/depart")
local assembler = require("../../mondes/lib/assembler")
local batir = require("../../mondes/lib/batir")
local boutique = require("../../mondes/lib/boutique")
local peauxApercu = require("../../mondes/lib/peaux")
local miseEnPage = require("../lib/miseEnPage")
local monde = require("../../mondes/lib/monde")
local visite = require("../lib/visite")

local M = {}
local Vector3, CFrame, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance

local choix = process.env.MONDES
local function retenu(nom: string): boolean
	return not choix or table.find(string.split(choix, ","), nom) ~= nil
end

local MODES = {} -- [nom du monde] = son mode de jeu
for _, nom in monde.noms() do
	MODES[nom] = monde.definition(nom).mode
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
				local touche = MODES[nom] == "ville" -- les rues relient tout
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

		M[`{nom} : grottes creusées sous la roche, arches au-dessus des sentiers`] = function(t)
			local R = monde.relief(nom)
			t.egal(#R.grottes, R.def.grottes or 0)
			t.egal(#R.arches, R.def.arches or 0)
			local blocs = {}
			local function plein(x, y, z) -- part de roche en un point (l'eau compte pour du vide)
				local i, j = math.floor(x / 128), math.floor(z / 128)
				local cle = `{i},{j}`
				local b = blocs[cle] or R.bloc(i, j, monde.PALETTE)
				blocs[cle] = b
				local a, k, c =
					math.floor((x - b.x) / 4) + 1, math.floor((y - b.y) / 4) + 1, math.floor((z - b.z) / 4) + 1
				if k < 1 then
					return 1
				elseif k > b.ny or b.matieres[a][k][c] == monde.PALETTE.Water then
					return 0
				end
				return b.occupations[a][k][c]
			end
			for _, g in R.grottes do
				t.vrai(plein(g.cx, g.y + 6, g.cz) < 0.2) -- la salle est vide
				t.vrai(plein(g.cx, g.y - 10, g.cz) > 0.9) -- elle a un sol
				t.vrai(plein(g.cx, g.y + 28, g.cz) > 0.9) -- et un toit
				for k = -8, 46, 3 do -- le couloir se traverse debout, de l'entrée à la salle
					t.vrai(plein(g.x + g.gx * k, g.y + 6, g.z + g.gz * k) < 0.5)
				end
				t.vrai(R.degagement(g.x, g.z) > 20)
			end
			for _, a in R.arches do
				for y = 4, 16, 4 do -- on passe dessous
					t.vrai(plein(a.x, a.y + y, a.z) < 0.5)
				end
				local roche = 0
				for y = 18, 60, 4 do
					roche += plein(a.x, a.y + y, a.z)
				end
				t.vrai(roche > 1.5) -- et il y a bien une voûte
			end
			for _, a in R.arbres(-R.demi, -R.demi, R.demi, R.demi) do
				for _, g in R.grottes do
					t.vrai((a.x - g.x) ^ 2 + (a.z - g.z) ^ 2 > 13 ^ 2)
				end
			end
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

		-- Une orientation vide (NaN) fait disparaître la pièce : poteaux d'étals et de ponts envolés.
		M[`{nom} : chaque pièce a une place et une orientation`] = function(_)
			for _, o in assembler.place(nom):GetService("Workspace"):GetDescendants() do
				if o:IsA("BasePart") then
					for _, v in { o.CFrame:GetComponents() } do
						if v ~= v or math.abs(v) == math.huge then
							error(`{o:GetFullName()} : position ou orientation impossible`)
						end
					end
				end
			end
		end

		-- Un relief crédible : ni aiguilles isolées, ni parois en escalier, ni bloc sur le passage.
		M[`{nom} : relief sans aiguilles ni marches`] = function(t)
			local R = monde.relief(nom)
			for x = -R.demi + 40, R.demi - 40, 16 do
				for z = -R.demi + 40, R.demi - 40, 16 do
					local h, autour = R.hauteur(x, z), -math.huge
					for k = 0, 7 do
						local a = k * math.pi / 4
						autour = math.max(autour, R.hauteur(x + math.cos(a) * 14, z + math.sin(a) * 14))
					end
					if h - autour > 30 then
						error(`aiguille de {math.floor(h - autour)} studs en {x}, {z}`)
					end
				end
			end
			-- dans une pente raide, la surface s'étale sur plusieurs voxels au lieu de sauter d'un coup ;
			-- au sec seulement : sous l'eau, l'eau prend la place des voxels à moitié pleins
			local cas, marches = 0, 0
			for i = -6, 5, 3 do
				for j = -6, 5, 3 do
					if math.max(math.abs(i), math.abs(j)) * 128 < R.demi - 140 then
						local b = R.bloc(i, j, monde.PALETTE)
						for a = 2, 31 do
							for c = 2, 31 do
								local x, z = b.x + (a - 0.5) * 4, b.z + (c - 0.5) * 4
								local p, eau = R.pente(x, z), R.niveauEau(x, z)
								if p > 1.2 and p < 2.5 and not (eau and R.hauteur(x, z) < eau) then
									local partiels = 0
									for k = 1, b.ny do
										local o = b.occupations[a][k][c]
										partiels += if o > 0.03 and o < 0.97 then 1 else 0
									end
									cas += 1
									marches += if partiels < 2 then 1 else 0
								end
							end
						end
					end
				end
			end
			if marches > cas * 0.5 then
				error(`paroi en escalier : {marches} colonnes sur {cas}`)
			end
			t.vrai(#R.blocs > 0)
			for _, f in R.blocs do
				t.vrai(R.degagement(f.x, f.z) > math.max(f.rx, f.rz) + 4)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Partie jouée dans le moteur simulé
--------------------------------------------------------------------------------

local function partie(nom: string, donnees, reglages)
	local game, R = assembler.place(nom, { boutique = reglages and reglages.boutique })
	local ws = game:GetService("Workspace")
	ws.Monde:SetAttribute("RayonRelief", 170) -- relief réduit autour du départ : le reste a ses propres tests
	local m = Moteur.nouveau(game, { debut = reglages and reglages.debut })
	m.sol = R.hauteur
	m.modeles3d = reglages and reglages.modeles3d
	if donnees then
		m:_datastore(`Monde_{nom}_v1`).donnees["joueur_1"] = donnees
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
	-- Déplacement légitime : le garde-fou le laisse passer (voir Systemes/Garde).
	function m.avantDeplacement(joueur)
		m:requerir(game:GetService("ServerScriptService").Monde.Systemes.Garde).autoriser(joueur)
	end
	function p.poser(joueur, cf)
		m.avantDeplacement(joueur)
		joueur.Character:PivotTo(cf)
	end
	function p.aller(joueur, x, y, z)
		p.poser(joueur, CFrame.new(x, y, z))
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
	-- État complet connu de l'écran d'un joueur : les envois successifs, réunis comme dans Outils.
	function p.etat(joueur)
		local etat = {}
		for _, e in m.evenementsClient do
			local x = e.args[1]
			if e.joueur == joueur and type(x) == "table" and x.type == "etat" then
				if x.complet then
					etat = {}
				end
				for champ, valeur in x do
					etat[champ] = valeur
				end
				for _, champ in x.sans or {} do
					etat[champ] = nil
				end
			end
		end
		return etat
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
	-- Lance tout de suite un événement précis, sans attendre son tour.
	function p.evenement(genre, joueur)
		local E = m:requerir(game:GetService("ServerScriptService").Monde.Systemes.Evenements)
		assert(table.find(E.liste, genre), `événement inconnu ici : {genre}`)
		while E.actuel do
			E.actuel.duree = 0
			m:avancer(0.5)
		end
		local mode = m:requerir(game:GetService("ServerScriptService").Monde.Mode)
		if mode.concours then
			mode.concours.attente = 1e6
		end
		if mode.etat then -- nuits : seulement le jour
			mode.etat.phase, mode.etat.reste, mode.etat.feu = "jour", 900, 100
		end
		local liste = table.clone(E.liste)
		table.clear(E.liste)
		E.liste[1] = genre
		for _ = 1, 20 do
			E.attente = 0
			m:avancer(0.5)
			if E.actuel then
				break
			end
		end
		table.clear(E.liste)
		for k, g in liste do
			E.liste[k] = g
		end
		assert(E.actuel, `l'événement {genre} ne démarre pas près de {joueur.Name}`)
		return E.actuel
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

-- Une partie par mode de jeu, jouée dans chaque monde de ce mode : JEUX[mode](t, nom du monde).
local JEUX = {}

function JEUX.exploration(t, nom)
	local p = partie(nom)
	local a = p.arrive("Lina", 1)
	p.sansErreur()
	local etats = p.messages("etat")
	t.vrai(#etats > 0)
	t.faux(a.PlayerGui.Accueil.Accueil.Visible)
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

function JEUX.oeufs(t, nom)
	local p = partie(nom)
	local a = p.arrive("Lina", 1)
	p.sansErreur()
	local def = p.R.def
	local voler = function(rang)
		p.m:actionner(p.jeu["Nid" .. rang].Oeuf1.Coquille, a)
	end
	local serveur = p.game:GetService("ServerScriptService").Monde
	local mode = p.m:requerir(serveur.Mode)
	-- premier œuf, comme un débutant : il hésite deux secondes et demie, puis court vers son enclos, avec un arbre
	-- à contourner (une seconde de plus). Les trois œufs du nid doivent pouvoir être rapportés.
	local function courir(rang, k, hesite, arret)
		p.m:actionner(p.jeu["Nid" .. rang]["Oeuf" .. k].Coquille, a)
		p.libre(a)
		p.m:avancer(hesite)
		local but = p.jeu.Enclos.Enclos1.Dalle.CFrame.Position
		local ici = a.Character.HumanoidRootPart.CFrame.Position
		local loin = Vector3.new(but.X - ici.X, 0, but.Z - ici.Z)
		local fait, temps, arrete = 0, 0, false
		while a.Character:FindFirstChild("Accroche_oeuf" .. rang) and temps < 60 do
			if temps >= 2 and not arrete then
				arrete = true
				p.m:avancer(arret)
			end
			fait += vitesse(a) * 0.25
			temps += 0.25
			local q = ici + loin.Unit * math.min(fait, loin.Magnitude)
			p.poser(a, CFrame.new(q.X, p.R.hauteur(q.X, q.Z) + 3, q.Z))
			p.m:avancer(0.25)
		end
		p.m:avancer(0.5)
		return #p.profil(a).dinos == 1
	end
	local oublier = p.profil(a)
	for k = 1, 3 do
		assert(courir(1, k, 2.5, 1), `œuf {k} du premier nid perdu en route`)
		table.clear(oublier.dinos)
		table.clear(oublier.index)
	end
	p.sansErreur()
	p.m:avancer(20)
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
	-- l'œuf doré : reconnaissable au nid, puis dans les mains ; il repousse ordinaire
	mode.prochainDore = 0
	p.m:avancer(1)
	local dore, rangDore
	for r = 1, #def.jeu.rangs do
		for k = 1, 3 do
			local oeuf = p.jeu["Nid" .. r]["Oeuf" .. k]
			if oeuf:GetAttribute("Robe") == "dore" then
				t.egal(dore, nil) -- un seul à la fois
				dore, rangDore = oeuf, r
			end
		end
	end
	t.vrai(dore ~= nil and p.note("Œuf DORÉ"))
	local ordinaire = dore.Parent["Oeuf" .. (if dore.Name == "Oeuf1" then 2 else 1)].Coquille.Color
	t.vrai(dore.Coquille.Color ~= ordinaire)
	p.m:actionner(dore.Coquille, a)
	t.egal(a.Character["Accroche_oeuf" .. rangDore]:GetAttribute("Robe"), "dore")
	p.libre(a)
	p.m:avancer(40)
	t.egal(dore:GetAttribute("Robe"), nil)
	t.egal(dore.Coquille.Color, ordinaire)
	-- la vitesse ouvre les nids un par un : fuite possible seulement après amélioration
	local function fuite(rang, niveau)
		local v = (18 + 2.4 * niveau) * mode.CHARGE
		local avance = 15 + v * mode.reveil(rang)
		local ecart = def.jeu.rangs[rang].vitesse - v
		return ecart <= 0 or avance - (9 + rang) > ecart * (mode.TERRITOIRE / v)
	end
	t.vrai(fuite(1, 0))
	-- premier œuf : contourner un arbre (12 studs perdus) ne doit pas suffire à le perdre
	local v = 18 * mode.CHARGE
	local reste = 15 + v * mode.reveil(1) - 10 - (def.jeu.rangs[1].vitesse - v) * mode.TERRITOIRE / v
	assert(reste > 40, `première fuite : {reste} studs de marge`)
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

-- Se place à `loin` studs d'un animal du pré et lui lance à manger, au plus `max` fois.
local function nourrir(p, joueur, b, loin, max)
	local n = 0
	while b.modele and n < max do
		local q = b.p
		p.poser(joueur, CFrame.lookAt(Vector3.new(q.X + loin, p.R.hauteur(q.X + loin, q.Z) + 3, q.Z), q))
		p.demander(joueur, "nourrir")
		n += 1
	end
	return n
end

function JEUX.refuge(t, nom)
	local p = partie(nom)
	local a = p.arrive("Lina", 1)
	p.sansErreur()
	local def, mode, d = p.R.def, p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode), p.profil(a)
	local function sac()
		return p.etat(a).jauges[1].valeur
	end
	-- loin de tout, puis chez soi sans animal : le bouton dit quoi faire, sans rien dépenser
	p.demander(a, "nourrir")
	t.vrai(p.note("Approche-toi d'un animal"))
	p.poser(a, CFrame.new(p.jeu.Enclos.Enclos1.Socle1.CFrame.Position + Vector3.new(0, 3, -8)))
	p.demander(a, "nourrir")
	t.vrai(p.note("Va d'abord apprivoiser"))
	t.egal(sac(), 12)
	-- un débutant apprivoise le premier animal avec ce qu'il a, et garde de quoi rentrer
	local pre = mode.patures[1]
	local b = pre.betes[1]
	b.m = nil
	local lances = nourrir(p, a, b, 12, 12)
	t.egal(lances, 4)
	t.vrai(p.note("te suit"))
	t.vrai(#p.messages("lancer") >= 4)
	t.vrai(12 - lances >= mode.provisions(def, 1, 18))
	-- il suit pour de vrai : à pied, à sa vitesse, jamais à plus de vingt studs, posé au sol
	local suivi = nil
	for _, m in p.jeu:GetChildren() do
		suivi = if m.Name == "Bete" then m else suivi
	end
	t.vrai(suivi ~= nil and suivi:GetAttribute("Chair") ~= nil)
	p.demander(a, "monter")
	t.egal(a.Character:FindFirstChild("Accroche_selle1"), nil)
	local but = p.jeu.Enclos.Enclos1.Dalle.CFrame.Position
	local temps = 0
	while #d.betes == 0 and temps < 90 do
		local ici = a.Character.HumanoidRootPart.CFrame.Position
		local vers = Vector3.new(but.X - ici.X, 0, but.Z - ici.Z)
		local q = ici + vers.Unit * math.min(vers.Magnitude, vitesse(a) * 0.25)
		p.poser(a, CFrame.new(q.X, p.R.hauteur(q.X, q.Z) + 3, q.Z))
		p.m:avancer(0.25)
		temps += 0.25
		if suivi.Parent and temps > 2 then
			local o = suivi.PrimaryPart.CFrame.Position
			assert((o - q).Magnitude < 20, `l'animal est à {(o - q).Magnitude} studs après {temps} s`)
			assert(math.abs(o.Y - p.R.hauteur(o.X, o.Z)) < 6, "l'animal ne touche plus le sol")
		end
	end
	t.egal(#d.betes, 1)
	t.egal(d.betes[1].r, 1)
	t.egal(d.compte.apprivoise, 1)
	t.vrai(sac() > 0)
	t.vrai(p.note("Collection"))
	-- au refuge, le sac se remplit et l'animal grandit à vue d'œil
	p.m:avancer(3)
	t.egal(sac(), 12)
	local function taille()
		return p.jeu.Enclos.Enclos1.petit1:GetAttribute("Echelle") or 1
	end
	local avant, revenu = taille(), mode.valeur({ def = def }, d.betes[1])
	p.poser(a, CFrame.new(p.jeu.Enclos.Enclos1.Socle1.CFrame.Position + Vector3.new(0, 3, -8)))
	for _ = 1, 9 do
		p.demander(a, "nourrir")
	end
	t.vrai(d.betes[1].n >= 2)
	t.vrai(taille() > avant and mode.valeur({ def = def }, d.betes[1]) > revenu)
	-- trop jeune pour être monté, puis assez grand
	p.demander(a, "monter")
	t.vrai(p.note("jusqu'au niveau 5"))
	d.betes[1].n = mode.MONTABLE
	local pied = vitesse(a)
	p.demander(a, "monter")
	t.vrai(a.Character:FindFirstChild("Accroche_selle1") ~= nil and vitesse(a) > pied * 1.8)
	p.libre(a)
	p.demander(a, "monter")
	-- le pré ne reste pas vide, et chaque pré a ses quatre animaux
	p.m:avancer(22)
	for rang, r in def.jeu.rangs do
		t.egal(#mode.patures[rang].betes, 4)
		for _, o in mode.patures[rang].betes do
			assert(o.modele and o.modele.Parent, `pré {rang} : un animal manque`)
		end
		-- ouvert un par un : de la recette pour les rassasier, un sac pour les ramener
		if rang > 1 then
			t.vrai(r.faim / mode.force(0) > 12)
		end
		t.vrai(r.faim / mode.force(16) <= 12)
		t.vrai(mode.provisions(def, rang, 18) <= 12 + 4 * 10)
	end
	t.vrai(mode.provisions(def, 5, 18) > 12)
	-- neuf joueurs : le neuvième est prévenu et renvoyé, rien ne casse
	for k = 2, 9 do
		p.m:ajouterJoueur("J" .. k, k)
	end
	p.m:avancer(2)
	t.vrai(p.m.expulses[9] ~= nil)
	p.m:retirerJoueur(a)
	p.m:avancer(3)
	t.egal(p.jeu.Enclos.Enclos1:FindFirstChild("petit1"), nil)
	p.sansErreur()
end

function JEUX.jardin(t, nom)
	local p = partie(nom)
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2, "en-us")
	p.sansErreur()
	local serveur = p.game:GetService("ServerScriptService").Monde
	local mode = p.m:requerir(serveur.Mode)
	local cultures = p.R.def.jeu.cultures
	local function potager(prenom)
		for _, e in p.jeu.Potagers:GetChildren() do
			for _, d in e.Enseigne:GetDescendants() do
				if d.Name == "Nom" and d.Text == prenom then
					return e
				end
			end
		end
		error(`{prenom} n'a pas de potager`)
	end
	local mien, sien = potager("Lina"), potager("Tom")
	t.vrai(mien ~= sien)
	for _, e in p.jeu.Potagers:GetChildren() do -- sans jardinier, un potager n'invite personne
		t.egal(e.Carre1:FindFirstChildOfClass("ProximityPrompt").Enabled, e == mien or e == sien)
	end
	local d = p.profil(a)
	local function invite(e, k)
		return e["Carre" .. k]:FindFirstChildOfClass("ProximityPrompt")
	end
	t.vrai(invite(mien, 4).Enabled)
	t.faux(invite(mien, 5).Enabled) -- à acheter avec « Terrain »
	-- mutations coupées : elles ont leur propre partie du test
	local chances = {}
	for k, m in mode.MUTATIONS do
		chances[k], m.chance = m.chance, 0
	end
	-- à la main : semer, arroser une seule fois, récolter
	p.m:actionner(mien.Carre1, a)
	t.egal(d.semis["1"].c, 1)
	t.egal(invite(mien, 1):GetAttribute("Fr"), "Arroser")
	local avant = d.semis["1"].f
	p.m:actionner(mien.Carre1, a)
	local apres = d.semis["1"].f
	t.vrai(apres < avant)
	p.m:actionner(mien.Carre1, a)
	t.egal(d.semis["1"].f, apres)
	t.vrai(mien:FindFirstChild("culture1") ~= nil)
	t.vrai(string.find(mien.culture1:GetAttribute("Chair"), "jeune=1", 1, true) ~= nil)
	p.m:avancer(cultures[1].duree + 2)
	t.egal(invite(mien, 1):GetAttribute("Fr"), "Récolter")
	t.egal(string.find(mien.culture1:GetAttribute("Chair"), "jeune=1", 1, true), nil)
	p.m:actionner(mien.Carre1, a)
	t.egal(#d.recoltes, 1)
	t.egal(d.semis["1"], nil)
	t.vrai(d.index["1-simple"])
	-- le bouton : tout semer, tout arroser, puis dire que ça pousse ; seulement dans son potager
	p.vers(a, "serre1")
	p.demander(a, "jardiner")
	t.vrai(p.note("Rentre d'abord"))
	local porte = mien:GetAttribute("Porte")
	p.aller(a, porte.X, porte.Y + 3, porte.Z)
	p.demander(a, "jardiner")
	for k = 1, 4 do
		t.egal(d.semis[tostring(k)].c, 1)
	end
	t.egal(d.semis["5"], nil)
	p.demander(a, "jardiner")
	t.vrai(d.semis["4"].a)
	p.demander(a, "jardiner")
	t.vrai(p.note("Tout pousse"))
	-- un voisin arrose, il est remercié ; il ne peut ni récolter ni semer chez les autres
	p.m:actionner(sien.Carre1, b)
	local solde = b.leaderstats:GetChildren()[1].Value
	t.egal(p.profil(b).semis["1"].a, nil)
	p.m:actionner(sien.Carre1, a)
	t.vrai(p.profil(b).semis["1"].a)
	t.vrai(p.note("Merci de la part de Tom"))
	p.m:avancer(cultures[1].duree + 2)
	p.m:actionner(sien.Carre1, a)
	t.vrai(p.profil(b).semis["1"] ~= nil)
	p.m:actionner(sien.Carre2, a)
	t.egal(p.profil(b).semis["2"], nil)
	t.egal(b.leaderstats:GetChildren()[1].Value, solde)
	-- panier plein, puis vente au marché
	d.recoltes = {}
	for k = 1, 10 do
		d.recoltes[k] = { c = 1 }
	end
	p.m:actionner(mien.Carre1, a)
	t.vrai(p.note("Panier plein"))
	t.egal(#d.recoltes, 10)
	local bourse = a.leaderstats:GetChildren()[1]
	local avantVente = bourse.Value
	p.m:actionner(p.jeu.Marchand, a)
	t.vrai(bourse.Value >= avantVente + 10 * cultures[1].valeur)
	t.egal(#d.recoltes, 0)
	-- une graine inconnue ne se choisit pas ; trouvée dans sa serre, si
	p.demander(a, "choisir", 3)
	t.egal(d.choix, 1)
	p.m:actionner(p.jeu.Graine2.PrimaryPart, a)
	t.egal(d.choix, 3)
	t.vrai(p.note("Nouvelles graines"))
	p.demander(a, "choisir", 99)
	p.demander(a, "choisir", "3")
	t.egal(d.choix, 3)
	-- trop chère, la graine choisie est remplacée par la première, offerte : jamais bloqué, rien dépensé
	p.m:requerir(p.game:GetService("ServerScriptService").Noyau.API).depenserMonnaie(a, bourse.Value, "test")
	d.semis["1"] = nil
	p.m:actionner(mien.Carre1, a)
	t.egal(d.semis["1"].c, 1)
	t.egal(d.choix, 3)
	t.egal(bourse.Value, 0)
	d.semis["1"] = nil
	p.donner(a, cultures[2].prix)
	p.m:actionner(mien.Carre1, a)
	t.egal(d.semis["1"].c, 1)
	t.egal(bourse.Value, cultures[2].prix)
	d.semis["1"] = nil
	p.donner(a, 100)
	local avantGraine = bourse.Value
	p.m:actionner(mien.Carre1, a)
	t.egal(d.semis["1"].c, 3)
	t.egal(bourse.Value, avantGraine - cultures[3].prix)
	-- la pluie arrose tout, l'orage fait muter ; une mutation plus précieuse remplace, jamais l'inverse
	for _, m in mode.MUTATIONS do
		m.chance = if m.temps == "orage" or m.temps == "pluie" then 100 else 0
	end
	p.monde:SetAttribute("Meteo", "orage")
	mode.saison = 100
	p.m:avancer(1.5)
	t.vrai(d.semis["1"].a)
	t.egal(d.semis["1"].m, "foudre")
	p.monde:SetAttribute("Meteo", "pluie")
	mode.saison = 100
	p.m:avancer(1.5)
	t.egal(d.semis["1"].m, "foudre")
	t.egal(mien.culture3:GetAttribute("Robe"), "foudre")
	p.monde:SetAttribute("Meteo", "clair")
	local ctx = {
		def = p.R.def,
		compter = function()
			return 0
		end,
		niveau = function()
			return 0
		end,
	}
	t.egal(mode.valeur(ctx, { donnees = d }, { c = 3, m = "foudre" }), cultures[3].valeur * 10)
	for k, m in mode.MUTATIONS do
		m.chance = chances[k]
	end
	-- le marché réclame une culture connue, et la paie deux fois plus
	mode.marche.reste = 0
	p.m:avancer(1)
	local voulue = mode.marche.culture
	t.vrai(voulue ~= nil and cultures[voulue].rang <= 2)
	t.egal(mode.valeur(ctx, { donnees = d }, { c = voulue }), cultures[voulue].valeur * 2)
	-- plus de terrain
	p.donner(a, 1000)
	p.demander(a, "ameliorer", "terrain")
	t.vrai(invite(mien, 5).Enabled)
	-- chacun sa place, même pour le neuvième
	for k = 3, 9 do
		p.m:ajouterJoueur("J" .. k, k)
	end
	p.m:avancer(2)
	t.vrai(p.m.expulses[9] ~= nil)
	-- parti, le potager se vide ; et le joueur retrouve ses plantes mûres à son retour
	p.m:retirerJoueur(a)
	p.m:avancer(1)
	t.egal(mien:FindFirstChild("culture3"), nil)
	p.sansErreur()

	local plantes = { ["1"] = { c = 1, d = 1, f = 2 }, ["2"] = { c = 77, d = 1, f = 2 }, y = { c = 1, d = 1, f = 2 } }
	local jeu = { semis = plantes, recoltes = { { c = 88 }, { c = 2, m = "doree" }, 5 }, choix = 9 }
	local retour = partie(nom, { donnees = { version = 1, monnaie = 0, jeu = jeu } })
	local c = retour.arrive("Lina", 1)
	retour.m:avancer(4)
	t.vrai(retour.note("Pendant ton absence, 1 plante a mûri"))
	t.egal(retour.profil(c).semis["2"], nil) -- culture disparue du jeu
	t.egal(retour.profil(c).semis.y, nil) -- place qui n'existe pas
	t.egal(#retour.profil(c).recoltes, 1) -- le panier revient, sans la culture disparue
	t.egal(retour.profil(c).recoltes[1].m, "doree")
	t.egal(retour.profil(c).choix, 1) -- graine jamais trouvée
	retour.sansErreur()
end

function JEUX.mine(t, nom)
	local p = partie(nom)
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
	-- un débutant ne peut plus aller droit au minerai le plus riche ; avec la bonne pioche, si
	local profond = p.jeu.Filons5:GetChildren()[1].PrimaryPart
	for _ = 1, 4 do
		p.m:actionner(profond, b)
	end
	t.vrai(p.note("Il faut une pioche de niveau 12"))
	p.profil(b).niveaux.pioche = 12
	for _ = 1, 4 do
		p.m:actionner(profond, b)
	end
	t.vrai((p.profil(b).sac["5"] or 0) >= 1)
	-- forger puis vendre
	p.profil(a).sac = { ["1"] = 3 }
	p.m:actionner(p.jeu.Enclume, a)
	t.egal(#p.profil(a).objets, 1)
	t.egal(p.profil(a).sac["1"], nil)
	p.m:actionner(p.jeu.Marchand, a)
	t.egal(#p.profil(a).objets, 0)
	t.vrai(p.note("Vendu"))
	-- cadence : le cinquième coup d'affilée compte triple
	local dur = p.jeu.Filons2:GetChildren()[1]
	p.profil(b).niveaux.pioche = 3
	for _ = 1, 5 do
		p.m:actionner(dur.PrimaryPart, b)
	end
	local critiques = 0
	for _, c in p.messages("coup") do
		critiques += if c.critique then 1 else 0
	end
	t.vrai(critiques >= 1)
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

function JEUX.peche(t, nom)
	local p = partie(nom)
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
	p.poser(a, bord)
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
	-- série : les prises suivantes valent plus, un raté l'arrête
	local serie = 1
	for _ = 1, 4 do
		p.demander(a, "lancer")
		p.m:avancer(5.2)
		p.demander(a, "ferrer", true)
		serie += 1
		t.egal(#p.profil(a).panier, serie)
	end
	t.vrai(p.note("5 prises d'affilée : +20 %"))
	p.profil(a).panier = { 10 }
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

function JEUX.nuits(t, nom)
	local p = partie(nom)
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
	p.poser(b, CFrame.new(x, p.R.hauteur(x, z) + 3, z))
	for _ = 1, 70 do -- elle part d'un côté tiré au hasard : plus ou moins loin
		p.m:avancer(1)
		if p.note("La Bête t'a eu") then
			break
		end
	end
	p.m:avancer(6) -- Tom réapparaît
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
	-- à terre près du feu d'une amie : relevé, il survit, et tout le camp touche la prime
	E.reste = 60
	p.m:avancer(6) -- Tom réapparaît avant le coucher du soleil
	E.feu, E.reste = 100, 0.2
	p.vers(a, "depart")
	p.vers(b, "depart")
	p.m:avancer(1)
	t.egal(E.phase, "nuit")
	E.reste = 500
	b.Character.Humanoid.Health = 20
	p.poser(b, CFrame.new(x, p.R.hauteur(x, z) + 3, z))
	for _ = 1, 140 do
		p.m:avancer(0.5)
		if vitesse(b) == 0 then
			break
		end
	end
	t.vrai(p.note("est à terre"))
	t.egal(vitesse(b), 0)
	t.egal(b.Character.Humanoid.Health, 1)
	p.m:actionner(b.Character.HumanoidRootPart, a)
	t.vrai(p.note("Tu as relevé Tom"))
	t.vrai(vitesse(b) > 0 and b.Character.Humanoid.Health >= 55)
	t.vrai(b.Character.HumanoidRootPart:FindFirstChildOfClass("ProximityPrompt") == nil)
	p.vers(a, "depart")
	p.vers(b, "depart")
	E.feu, E.reste = 100, 0.2
	p.m:avancer(1)
	t.vrai(p.note("Tout le camp a survécu"))
	t.egal(p.profil(b).record, 2)
	-- seul : Bête plus lente et feu plus durable ; à huit : l'inverse
	local seul, huit = mode.adapter(1), mode.adapter(8)
	t.vrai(seul.bete < 1 and huit.bete > 1 and seul.feu < huit.feu)
	-- feu éteint à l'aube : on recommence
	E.reste = 0.2
	p.m:avancer(1)
	E.feu, E.reste = 0, 0.2
	p.m:avancer(1)
	t.egal(E.nuit, 1)
	t.egal(E.secourus, 0)
	p.sansErreur()
end

function JEUX.ville(t, nom)
	local p = partie(nom)
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2)
	p.sansErreur()
	local ville = p.monde.Ville
	t.egal(#ville.Maisons:GetChildren(), 32)
	-- l'herbe du Terrain ne pousse ni sous les rues ni sous les maisons : elle les traverserait
	local function herbe(x, z)
		local _, _, _, _, matiere = p.R.surface(x, z)
		return matiere == "Grass" or matiere == "LeafyGrass"
	end
	for _, o in ville.Rues:GetChildren() do
		if o:IsA("BasePart") and o.Size.X > 5 and o.Size.Z > 5 and o.Size.Y < 1 then
			for k = -4, 4 do
				local q = o.CFrame * Vector3.new(o.Size.X * k / 9, 0, o.Size.Z * ((k * 5) % 9 - 4) / 9)
				t.faux(herbe(q.X, q.Z))
			end
		end
	end
	local jardins = false
	for _, maison in ville.Maisons:GetChildren() do
		for _, o in maison:GetChildren() do
			if o:IsA("BasePart") and o.Size.X >= 6 and o.Size.Z >= 10 and o.CFrame.Position.Y < 15.5 then
				t.faux(herbe(o.CFrame.Position.X, o.CFrame.Position.Z))
			end
		end
		local q = CFrame.new(maison:GetAttribute("Base")) * CFrame.Angles(0, maison:GetAttribute("Cap"), 0)
		local jardin = q * Vector3.new(16, 0, 22)
		jardins = jardins or herbe(jardin.X, jardin.Z)
	end
	t.vrai(jardins) -- mais les jardins restent verts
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
		for _ = 1, if mission.suite then mission.suite.fois or 1 else 0 do -- arrêts suivants
			t.faux(p.note(mission.finFr))
			t.vrai(p.note(mission.suite.fr))
			reperes = p.messages("repere")
			but = reperes[#reperes].point
			p.aller(a, but.X, but.Y - 14, but.Z)
			p.m:avancer(mission.suite.duree + 0.6)
		end
		if not p.note(mission.finFr) then
			error(`mission jamais finie : {cle}`)
		end
	end
	t.vrai(p.note("pourboire")) -- livré en quelques secondes
	t.vrai(mode.tempsVif(700, mode.MISSIONS.livreur or mode.MISSIONS.boulanger) > 700 / 62 + 3) -- faisable en voiture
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

for nom in MODES do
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
			local arbre = nil
			while not arbre do -- un arbre feuillu : un cactus n'a pas de branches à effacer
				for _, x in proches do
					arbre = arbre or (if p.R.def.especes[x.espece].modele ~= "cactus" then x else nil)
				end
				rayon += 100
				assert(arbre or rayon < p.R.demi, "aucun arbre feuillu")
				proches = p.R.arbres(-rayon, -rayon, rayon, rayon)
			end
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
			-- la caméra dans les branches : elles s'effacent, puis reviennent (vu dans Studio, nuits, 23/12/2026)
			local function voile(o)
				local lu, v = pcall(function()
					return o.LocalTransparencyModifier -- Lune n'a pas de valeur par défaut pour cette propriété
				end)
				return if lu then v else 0
			end
			local camera, efface = p.game:GetService("Workspace").CurrentCamera, nil
			for _, o in scene:GetChildren() do
				local c = o.CFrame.Position
				if not efface and o.ClassName == "MeshPart" and (c.X - arbre.x) ^ 2 + (c.Z - arbre.z) ^ 2 < 64 then
					camera.CFrame = CFrame.new(c)
					p.m:avancer(0.5)
					efface = if voile(o) == 1 then o else nil
				end
			end
			assert(efface, "la caméra reste derrière le feuillage")
			camera.CFrame = CFrame.new(efface.CFrame.Position + Vector3.new(0, 300, 0))
			p.m:avancer(0.5)
			t.egal(voile(efface), 0)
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

--------------------------------------------------------------------------------
-- Profondeur des cinq jeux : collections, larcins, commandes, concours, chantiers, maison
--------------------------------------------------------------------------------

local function leMode(p)
	return p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode)
end

-- Renaissance : refusée sans argent, puis tout repart de zéro contre un bonus durable.
local function renaitre(t, p, a, cout)
	local d = p.profil(a)
	p.demander(a, "renaissance")
	t.egal(d.renaissances, 0)
	d.niveaux.vitesse = 3
	p.donner(a, cout + 10)
	p.demander(a, "renaissance")
	t.egal(d.renaissances, 1)
	t.egal(d.niveaux.vitesse, nil)
	t.vrai(a.leaderstats:GetChildren()[1].Value < cout / 2)
	local fiche = p.etat(a).jeu
	t.vrai(#fiche.lignes >= 4)
	for _, l in fiche.lignes do
		t.vrai(#l.fr > 0 and #l.en > 0 and l.cle ~= nil)
	end
	p.demander(a, "renaissance") -- le prix a grimpé
	t.egal(d.renaissances, 1)
	p.sansErreur()
end

local PROFONDEUR = {}

function PROFONDEUR.oeufs(t, nom)
	local p = partie(nom)
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2)
	local mode = leMode(p)
	-- tirage des mutations : bornes et proportions
	t.egal(mode.mutation(0), "cosmique")
	t.egal(mode.mutation(0.9999), nil)
	local n = {}
	for k = 0, 9999 do
		local m = mode.mutation(k / 10000) or "aucune"
		n[m] = (n[m] or 0) + 1
	end
	t.vrai(n.geant > n.arc and n.arc > n.cosmique and n.aucune > 8000)
	-- éclosion : la mutation se découvre, rapporte plus, entre dans la collection
	local da, db = p.profil(a), p.profil(b)
	for r = 1, 3 do
		table.insert(
			da.dinos,
			{ r = r, f = p.m:maintenant() + (if r == 2 then 2 else -5), m = ({ "geant", "arc", "cosmique" })[r] }
		)
	end
	p.m:avancer(4)
	t.vrai(p.note("Mutation !"))
	t.vrai(da.index["1-geant"] and da.index["3-cosmique"])
	t.egal(da.compte.mutation, 3)
	t.egal(mode.valeur({ def = p.R.def }, da.dinos[1]), p.R.def.jeu.rangs[1].revenu * 2)
	-- larcin : impossible sous le bouclier, puis possible, puis rattrapé
	local enclos = {}
	for _, e in p.jeu.Enclos:GetChildren() do
		for _, x in e.Enseigne:GetDescendants() do
			if x.Name == "Nom" then
				enclos[x.Text] = e
			end
		end
	end
	local chez = enclos.Lina
	p.m:actionner(chez.Socle2, b)
	t.vrai(p.note("est protégé"))
	t.vrai(chez:FindFirstChild("Dome") ~= nil)
	p.vers(a, "depart")
	p.m:avancer(60)
	t.egal(chez:FindFirstChild("Dome"), nil)
	p.m:actionner(chez.Socle2, b)
	t.vrai(b.Character:FindFirstChild("Accroche_petit2") ~= nil)
	p.libre(b)
	t.egal(#da.dinos, 3) -- rien n'est perdu tant qu'il n'est pas rentré
	local r = b.Character.HumanoidRootPart.CFrame.Position
	p.aller(a, r.X + 3, r.Y, r.Z)
	t.vrai(p.note("Rattrapé"))
	t.egal(b.Character:FindFirstChild("Accroche_petit2"), nil)
	-- deuxième essai : trop tôt, puis réussi ; la victime est dédommagée et protégée
	p.vers(a, "depart")
	p.m:actionner(chez.Socle2, b)
	t.vrai(p.note("Attends un peu"))
	p.m:avancer(121)
	p.m:actionner(chez.Socle2, b)
	local mien = enclos.Tom.Dalle.CFrame.Position
	p.aller(b, mien.X, mien.Y + 3, mien.Z)
	t.egal(#da.dinos, 2)
	t.egal(#db.dinos, 1)
	t.egal(db.dinos[1].m, "arc")
	t.egal(db.compte.larcin, 1)
	t.vrai(p.note("Assurance"))
	t.vrai(chez:FindFirstChild("Dome") ~= nil)
	-- un débutant n'est jamais volé
	p.m:avancer(61)
	p.m:actionner(enclos.Tom.Socle1, a)
	t.vrai(p.note("débutant"))
	-- le bouclier se déclenche à la main, une fois rechargé
	p.demander(b, "bouclier")
	t.vrai(p.note("Prêt dans") or enclos.Tom:FindFirstChild("Dome") ~= nil)
	p.m:avancer(1)
	-- monture : le plus précieux des dinosaures éclos, jamais avec un œuf dans les bras
	db.dinos = {}
	p.demander(b, "monter")
	t.vrai(p.note("Fais d'abord éclore"))
	local passe = p.m:maintenant() - 5
	db.dinos = { { r = 1, f = passe, e = true }, { r = 2, f = passe, e = true, m = "arc" } }
	local pied = vitesse(b)
	p.demander(b, "monter")
	t.vrai(b.Character:FindFirstChild("Accroche_selle2") ~= nil)
	t.vrai(vitesse(b) >= math.max(40, pied * 1.19))
	p.libre(b)
	p.m:actionner(p.jeu.Nid1.Oeuf2.Coquille, b)
	t.egal(b.Character:FindFirstChild("Accroche_selle2"), nil)
	p.demander(b, "monter")
	t.egal(b.Character:FindFirstChild("Accroche_selle2"), nil)
	p.vers(b, "depart")
	p.m:avancer(8)
	-- réunir : trois semblables en font un doré, qui garde la meilleure mutation et ne vaut jamais moins
	db.dinos = {
		{ r = 1, f = passe, e = true },
		{ r = 1, f = passe, e = true, m = "geant" },
		{ r = 2, f = passe, e = true },
	}
	p.demander(b, "reunir", 1)
	t.egal(#db.dinos, 3)
	table.insert(db.dinos, { r = 1, f = passe, e = true })
	table.insert(db.dinos, { r = 1, f = passe + 9999 }) -- pas encore éclos : ne compte pas
	local avant = 0
	for _, d in db.dinos do
		avant += if d.e then mode.valeur({ def = p.R.def }, d) else 0
	end
	p.demander(b, "reunir", 1)
	p.demander(b, "reunir", 1)
	p.demander(b, "reunir", 99)
	p.demander(b, "reunir", "x")
	t.egal(#db.dinos, 3)
	local neuf = db.dinos[3]
	t.vrai(neuf.d and neuf.m == "geant" and neuf.e)
	t.egal(db.compte.fusion, 1)
	local apres = mode.valeur({ def = p.R.def }, db.dinos[1]) + mode.valeur({ def = p.R.def }, neuf)
	t.vrai(apres >= avant)
	da.dinos = {} -- plus de revenus : le prix de la renaissance se lit mieux
	renaitre(t, p, a, leMode(p).renaissance)
end

function PROFONDEUR.refuge(t, nom)
	local p = partie(nom)
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2)
	local mode, da, db = leMode(p), p.profil(a), p.profil(b)
	local ctx = { def = p.R.def }
	-- robes : bornes et proportions
	t.egal(mode.mutation(0), "cosmique")
	t.egal(mode.mutation(0.9999), nil)
	-- à deux : celui qui a le plus donné repart avec lui, l'autre est remercié
	local o = mode.patures[1].betes[2]
	o.m = "arc"
	nourrir(p, b, o, 10, 1)
	local avant = b.leaderstats:GetChildren()[1].Value
	nourrir(p, a, o, 10, 3)
	t.vrai(p.note("Il suit Lina") and db.compte.entraide == 1)
	t.vrai(b.leaderstats:GetChildren()[1].Value > avant)
	p.vers(a, "depart")
	local enclos = p.jeu.Enclos
	local chez = enclos.Enclos1.Dalle.CFrame.Position
	p.aller(a, chez.X, chez.Y + 3, chez.Z)
	t.egal(#da.betes, 1)
	t.egal(da.betes[1].m, "arc")
	t.vrai(da.index["1-arc"] and da.compte.mutation == 1)
	t.egal(mode.valeur(ctx, da.betes[1]), p.R.def.jeu.rangs[1].revenu * 5)
	-- on n'en ramène qu'un à la fois ; sans provisions, il repart
	o = mode.patures[1].betes[3]
	o.m = nil
	nourrir(p, a, o, 10, 4)
	local autre = mode.patures[1].betes[4]
	nourrir(p, a, autre, 10, 1)
	t.vrai(p.note("Ramène d'abord"))
	t.egal(autre.donne, 0)
	p.m:avancer(80)
	t.vrai(p.note("Ton sac est vide") and p.note("Il avait trop faim"))
	t.egal(#da.betes, 1)
	p.demander(a, "nourrir")
	t.vrai(p.note("Sac vide"))
	-- le buisson du pré remplit le sac
	p.m:actionner(p.jeu.Pature1.Buisson.PrimaryPart, a)
	p.m:avancer(1)
	t.egal(p.etat(a).jauges[1].valeur, 12)
	-- mourir en route : l'animal repart, il n'arrive pas tout seul au refuge
	p.m:avancer(25)
	nourrir(p, a, mode.patures[1].betes[1], 10, 8)
	t.vrai(p.note("te suit"))
	p.m:reapparaitre(a)
	p.m:avancer(3)
	t.egal(#da.betes, 1)
	for _, m in p.jeu:GetChildren() do
		t.faux(m.Name == "Bete")
	end
	-- un animal oublié à moitié nourri redevient sauvage
	autre = mode.patures[1].betes[4]
	nourrir(p, b, autre, 10, 2)
	t.vrai(autre.donne > 0)
	p.m:avancer(20)
	t.egal(autre.donne, 0)
	-- nourrir chez un voisin l'aide, et rapporte quand l'animal grandit
	da.betes = { { r = 1, n = 1, x = 3, m = nil } }
	local porte = enclos.Enclos1.Socle1.CFrame.Position
	p.poser(b, CFrame.new(porte + Vector3.new(0, 3, -6)))
	p.demander(b, "nourrir")
	t.egal(da.betes[1].n, 2)
	t.egal(db.compte.entraide, 2)
	-- refuge plein : le nouveau prend la place de celui qui rapporte le moins, s'il vaut mieux
	p.donner(a, 1e6)
	for _ = 1, 16 do
		p.demander(a, "ameliorer", "recette")
	end
	local passe = {}
	for k = 1, 8 do
		passe[k] = { r = if k == 5 then 1 else 3, n = 1, x = 0 }
	end
	da.betes = passe
	p.m:avancer(1)
	o = mode.patures[2].betes[1]
	o.m = nil
	nourrir(p, a, o, 10, 3)
	p.aller(a, chez.X, chez.Y + 3, chez.Z)
	t.egal(#da.betes, 8)
	t.egal(da.betes[5].r, 2)
	t.vrai(p.note("est adopté"))
	-- l'animal doré : annoncé à tous, sa robe se voit, il n'efface pas un animal que l'on nourrit
	mode.prochainDore = 0
	p.m:avancer(0.5)
	local dores = 0
	for _, pre in mode.patures do
		for _, x in pre.betes do
			dores += if x.m == "dore" and x.modele and x.modele:GetAttribute("Robe") == "dore" then 1 else 0
		end
	end
	t.vrai(dores <= 1)
	t.vrai(dores == 0 or p.note("Doré"))
	-- demandes absurdes, sauvegarde abîmée, et renaissance : les animaux restent
	p.demander(a, "nourrir", {})
	p.demander(a, "nourrir", 1e9)
	p.sansErreur()
	da.niveaux.recette = nil
	renaitre(t, p, a, mode.renaissance)
	t.egal(#da.betes, 8)
	local q = partie(nom, {
		donnees = {
			version = 1,
			monnaie = 0,
			jeu = {
				vu = 1,
				betes = {
					{ r = 99, n = 1 },
					{ r = 2, n = 400, x = 0, m = "inconnue" },
					{ r = 1, n = "x" },
					7,
					{ r = 5, n = 2.5, x = "a", m = "dore" },
				},
			},
		},
	})
	local c = q.arrive("Lina", 1)
	q.m:avancer(4)
	q.sansErreur()
	local dc = q.profil(c).betes
	t.egal(#dc, 2)
	t.egal(dc[1].n, 10)
	t.egal(dc[1].m, nil)
	t.egal(dc[2].n, 2)
	t.vrai(q.note("pendant ton absence"))
end

function PROFONDEUR.jardin(t, nom)
	local p = partie(nom)
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2)
	local d, mode = p.profil(a), leMode(p)
	local cultures = p.R.def.jeu.cultures
	local ctx = {
		def = p.R.def,
		systemes = { Ciel = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Ciel) },
	}
	local function carre(prenom, k)
		for _, q in p.jeu.Potagers:GetChildren() do
			for _, x in q.Enseigne:GetDescendants() do
				if x.Name == "Nom" and x.Text == prenom then
					return q["Carre" .. k]
				end
			end
		end
		error("potager introuvable")
	end
	local function semis(c, reste) -- une pousse posée à la main, mûre dans `reste` secondes
		local t0 = p.m:maintenant()
		return { c = c, d = t0 - 10, f = t0 + reste }
	end
	-- mutations possibles : celles du climat, plus la nuit et la chance
	local chances, possibles = {}, {}
	for _, m in mode.possibles(ctx) do
		possibles[m.cle] = true
		t.vrai(m.temps == nil or m.temps == "nuit" or p.R.def.climat[m.temps] ~= nil)
	end
	t.vrai(possibles.geante and possibles.lunaire and possibles.perlee)
	t.faux(possibles.givree) -- il ne neige dans aucun des jardins
	for k, m in mode.MUTATIONS do
		chances[k], m.chance = m.chance, 0
	end
	local function toujours(cle)
		for _, m in mode.MUTATIONS do
			m.chance = if m.cle == cle then 100 else 0
		end
	end
	-- la pluie seule arrose, et peut perler ; la nuit seule rend lunaire
	p.monde:SetAttribute("Meteo", "pluie")
	d.semis = { ["1"] = semis(5, 500) }
	toujours("perlee")
	mode.saison = 100
	p.m:avancer(1.5)
	t.vrai(d.semis["1"].a)
	t.egal(d.semis["1"].m, "perlee")
	p.monde:SetAttribute("Meteo", "clair")
	d.semis = { ["1"] = semis(5, 500) }
	toujours("lunaire")
	p.game:GetService("Lighting").ClockTime = 12
	mode.saison = 100
	p.m:avancer(1.5)
	t.egal(d.semis["1"].m, nil)
	p.game:GetService("Lighting").ClockTime = 23
	mode.saison = 100
	p.m:avancer(1.5)
	t.egal(d.semis["1"].m, "lunaire")
	t.egal(d.semis["1"].a, nil)
	-- récoltée à l'instant où elle mûrit, avant le passage du jeu : la surprise n'est pas perdue
	toujours("geante")
	d.recoltes, d.semis = {}, { ["1"] = semis(1, -1) }
	p.m:actionner(carre("Lina", 1), a)
	t.egal(d.recoltes[1].m, "geante")
	toujours(nil)
	-- un voisin moins bien équipé n'abîme pas l'arrosage, et son merci reste à sa mesure
	d.niveaux.arrosoir = 8
	d.semis = { ["1"] = semis(10, 10000) }
	p.m:avancer(1.5) -- le bouton du carré suit
	local bouton = carre("Lina", 1):FindFirstChildOfClass("ProximityPrompt")
	t.egal(bouton:GetAttribute("VoisinFr"), "Arroser")
	t.egal(bouton:GetAttribute("Maitre"), 1)
	local avant = b.leaderstats:GetChildren()[1].Value
	p.m:actionner(carre("Lina", 1), b)
	t.vrai(d.semis["1"].f - p.m:maintenant() <= 4000)
	local merci = b.leaderstats:GetChildren()[1].Value - avant
	t.vrai(merci >= 2 and merci < 30)
	t.vrai(string.find(bouton:GetAttribute("VoisinFr"), "Chez", 1, true) ~= nil)
	-- renaître : graines et herbier gardés, plantes et panier partis comme annoncé, et jamais bloqué
	d.graines, d.choix, d.niveaux.terrain = { ["2"] = true, ["5"] = true }, 10, 8
	d.semis = { ["1"] = semis(10, 500), ["12"] = semis(1, 500) }
	d.recoltes = { { c = 1 } }
	local herbier = 0
	for _ in d.index do
		herbier += 1
	end
	p.donner(a, mode.renaissance * 2)
	p.m:avancer(1)
	local ligne
	for _, l in p.etat(a).jeu.lignes do
		ligne = if l.cle == "Renaissance" then l else ligne
	end
	t.vrai(string.find(ligne.basFr, "plantes et panier", 1, true) ~= nil)
	t.vrai(string.find(ligne.basEn, "plants and basket", 1, true) ~= nil)
	p.demander(a, "renaissance")
	t.egal(d.renaissances, 1)
	t.egal(next(d.semis), nil)
	t.egal(#d.recoltes, 0)
	t.vrai(d.graines["5"])
	local apres = 0
	for _ in d.index do
		apres += 1
	end
	t.egal(apres, herbier)
	local porte = carre("Lina", 1).Parent:GetAttribute("Porte")
	p.aller(a, porte.X, porte.Y + 3, porte.Z)
	p.demander(a, "jardiner")
	t.vrai(d.semis["1"] ~= nil and d.semis["4"] ~= nil)
	t.egal(d.semis["5"], nil)
	-- la graine choisie est trop chère : la première, offerte, et la bourse ne bouge pas ; dit une seule fois
	local bourse = a.leaderstats:GetChildren()[1]
	local reste = bourse.Value
	t.vrai(reste < cultures[10].prix)
	d.semis = {}
	p.demander(a, "jardiner")
	for k = 1, 4 do
		t.egal(d.semis[tostring(k)].c, 1)
	end
	t.egal(bourse.Value, reste)
	local dites = 0
	for _, n in p.messages("note") do
		dites += if string.find(n.fr, "En attendant", 1, true) then 1 else 0
	end
	t.egal(dites, 1)
	-- ce que lit un joueur français devant son carré suit ce qui s'y passe, même sans s'éloigner
	bouton = carre("Lina", 1):FindFirstChildOfClass("ProximityPrompt")
	local prompts = p.game:GetService("ProximityPromptService")
	p.m:signal(prompts, "PromptShown"):Fire(bouton)
	t.egal(bouton.ActionText, "Arroser")
	p.demander(a, "jardiner")
	p.m:avancer(1.5)
	t.egal(bouton.ActionText, "Ça pousse…")
	p.m:signal(prompts, "PromptHidden"):Fire(bouton)
	-- parti : ses carrés n'invitent plus personne
	p.m:retirerJoueur(a)
	p.m:avancer(1)
	t.faux(bouton.Enabled)
	for k, m in mode.MUTATIONS do
		m.chance = chances[k]
	end
	p.sansErreur()
end

function PROFONDEUR.mine(t, nom)
	local p = partie(nom)
	local a = p.arrive("Lina", 1)
	local d, mode = p.profil(a), leMode(p)
	-- porter une pièce : elle quitte le sac, donne son bonus, se voit, et n'est pas vendue
	d.objets = { { r = 1, q = 1, o = 3 }, { r = 2, q = 3, o = 3 }, { r = 1, q = 2, o = 1 } }
	local s = { joueur = a, donnees = d }
	local ctx = {
		def = p.R.def,
		niveau = function()
			return 0
		end,
	}
	local avant = mode.force(ctx, s)
	p.demander(a, "porter", 3)
	t.egal(d.equipe["3"].r, 2)
	t.egal(#d.objets, 2)
	t.vrai(mode.force(ctx, s) > avant * 1.1)
	t.vrai(a.Character:FindFirstChild("Accroche_piece_3") ~= nil)
	p.demander(a, "porter", 3) -- celle qui reste est moins bonne
	t.egal(#d.objets, 2)
	local v = vitesse(a)
	p.demander(a, "porter", 1)
	t.vrai(vitesse(a) > v)
	p.libre(a)
	p.demander(a, "porter", 9)
	p.demander(a, "porter", "x")
	-- commande : livrée en plusieurs fois, payée plus cher
	p.m:avancer(25)
	t.vrai(d.commande ~= nil)
	t.vrai(p.note("Nouvelle commande"))
	d.commande = { r = 2, q = 2, n = 2, fait = 0, qui = 1 }
	d.objets = { { r = 2, q = 2, o = 1 }, { r = 2, q = 1, o = 2 } } -- la seconde n'est pas assez belle
	p.m:actionner(p.jeu.Marchand, a)
	t.egal(d.commande.fait, 1)
	t.egal(#d.objets, 0)
	p.demander(a, "autre_commande") -- commencée : on ne l'abandonne pas
	t.vrai(d.commande ~= nil)
	d.objets = { { r = 2, q = 5, o = 1 } }
	local solde = a.leaderstats:GetChildren()[1].Value
	p.m:actionner(p.jeu.Marchand, a)
	t.egal(d.commande, nil)
	t.vrai(a.leaderstats:GetChildren()[1].Value - solde > mode.valeur(ctx, { r = 2, q = 5 }) * 2)
	t.egal(d.compte.commande, 1)
	-- apprentis : ils produisent avec le temps, même absent, sans dépasser leur réserve ni le sac
	d.sac, d.fond = {}, 3
	p.demander(a, "recolter")
	p.donner(a, 30000)
	p.demander(a, "apprenti")
	t.egal(d.apprentis.n, 1)
	t.vrai(p.jeu:FindFirstChild("apprenti") ~= nil)
	p.demander(a, "recolter")
	t.vrai(p.note("reviens plus tard"))
	d.apprentis.t -= 40 * 5
	p.demander(a, "apprenti") -- embaucher ne fait pas perdre ce qui attend
	t.egal(mode.recolte(s), 5)
	p.demander(a, "recolter")
	t.egal(d.sac["2"], 5)
	d.apprentis.t -= 1e7
	t.egal(mode.recolte(s), 40)
	d.sac = {}
	p.demander(a, "recolter")
	local pris = d.sac["2"]
	t.vrai(pris >= 12 and pris < 40)
	t.vrai(math.abs(mode.recolte(s) - (40 - pris)) <= 1)
	p.demander(a, "apprenti")
	p.demander(a, "apprenti") -- trois au plus
	t.egal(d.apprentis.n, 3)
	-- filon géant : les minerais offerts sont plus rares que les siens
	d.sac = {}
	local filon = p.evenement("filon", a)
	for _ = 1, 60 do
		if filon.fini then
			break
		end
		p.m:actionner(filon.piece, a)
		p.m:avancer(0.35)
	end
	t.vrai(filon.fini)
	p.m:avancer(1)
	t.vrai((d.sac["4"] or 0) >= 3)
	d.sac = {}
	-- la pièce portée survit à la mort et à la renaissance
	p.m:reapparaitre(a)
	p.m:avancer(1)
	t.vrai(a.Character:FindFirstChild("Accroche_piece_3") ~= nil)
	renaitre(t, p, a, leMode(p).renaissance)
	t.egal(d.equipe["3"].r, 2)
end

function PROFONDEUR.peche(t, nom)
	local p = partie(nom)
	local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2)
	local d, mode = p.profil(a), leMode(p)
	local depart = p.R.lieux.depart
	local bord
	for k = 0, 71 do
		local dir = Vector3.new(math.cos(k * math.pi / 36), 0, math.sin(k * math.pi / 36))
		for r = 60, 500, 6 do
			local q = Vector3.new(depart.x, 0, depart.z) + dir * r
			if p.R.hauteur(q.X, q.Z) < -4 then
				bord = bord or CFrame.lookAt(q - dir * 14 + Vector3.new(0, 8, 0), q + Vector3.new(0, 8, 0))
				break
			end
		end
	end
	-- casier : posé face à l'eau, gratuit la première fois, plein avec le temps
	p.vers(a, "depart")
	p.demander(a, "casier")
	t.egal(#d.casiers, 0)
	p.poser(a, bord)
	p.demander(a, "casier")
	t.egal(#d.casiers, 1)
	p.demander(a, "casier")
	t.vrai(p.note("Trop près"))
	local casier = p.jeu:FindFirstChild("Casier")
	p.m:actionner(casier.PrimaryPart, a)
	t.vrai(p.note("Rien pour l'instant"))
	d.casiers[1].t -= 90 * 5 + 3
	p.m:actionner(casier.PrimaryPart, b)
	t.vrai(p.note("n'est pas à toi"))
	p.m:actionner(casier.PrimaryPart, a)
	t.egal(#d.panier, 5)
	t.egal(d.compte.casier, 5)
	d.casiers[1].t -= 90 * 500 -- longue absence : plafonné, et borné par le panier
	t.egal(mode.prises(d.casiers[1]), 12)
	p.m:actionner(casier.PrimaryPart, a)
	t.egal(#d.panier, 8)
	-- concours : le plus gros poisson gagne, une seule récompense par participant
	d.panier = {}
	mode.concours.attente = 0
	p.m:avancer(1)
	t.vrai(mode.concours.fin ~= nil)
	p.poser(a, bord)
	p.demander(a, "lancer")
	p.m:avancer(6)
	p.demander(a, "ferrer", true)
	t.vrai(p.note("🏅 Concours"))
	p.m:avancer(121)
	t.vrai(p.note("gagne le concours"))
	t.egal(d.compte.concours, 1)
	t.egal(p.profil(b).compte.concours, nil)
	-- aquarium : cinq espèces au plus, la plus belle prise de chacune, visible au port
	local function garde(liste)
		for k, o in liste do
			t.vrai(k == 1 or liste[k - 1].v >= o.v)
		end
		return #liste
	end
	t.vrai(p.jeu:FindFirstChild("Aquarium") ~= nil)
	d.aquarium, d.compte.vitrine = {}, 0
	d.niveaux.canne = 10
	for _ = 1, 40 do
		if #d.aquarium >= 2 then
			break
		end
		d.panier = {}
		p.poser(a, bord)
		p.demander(a, "lancer")
		p.m:avancer(6)
		p.demander(a, "ferrer", true)
	end
	t.vrai(garde(d.aquarium) >= 2)
	t.egal(#p.jeu.Aquarium.Poissons:GetChildren(), 2)
	t.egal(d.compte.vitrine, #d.aquarium)
	-- monstre marin : dans l'eau, il se défend, mais il cède
	p.vers(a, "depart")
	local monstre = p.evenement("monstre", a)
	local m = monstre.piece.CFrame.Position
	t.vrai(p.R.hauteur(m.X, m.Z) < -4)
	local force = monstre.pv
	p.m:actionner(monstre.piece, a)
	t.vrai(monstre.pv < force)
	p.m:avancer(6)
	t.egal(monstre.pv, force) -- seul et lent : il reprend tout
	for _ = 1, 90 do
		if monstre.fini then
			break
		end
		p.m:actionner(monstre.piece, a)
		p.m:avancer(0.35)
	end
	t.vrai(monstre.fini)
	p.m:avancer(1)
	t.egal(d.compte.monstre, 1)
	p.demander(a, "enlever_casier", 1)
	p.demander(a, "enlever_casier", 7)
	p.demander(a, "enlever_casier", {})
	t.egal(#d.casiers, 0)
	t.egal(p.jeu:FindFirstChild("Casier"), nil)
	renaitre(t, p, a, leMode(p).renaissance)
end

function PROFONDEUR.nuits(t, nom)
	local p = partie(nom)
	local a = p.arrive("Lina", 1)
	local mode = leMode(p)
	local E = mode.etat
	-- chantiers : cachés, puis bâtis avec les bûches
	t.egal(p.jeu:FindFirstChild("Tour"), nil)
	local rayon = mode.rayon()
	for _, c in mode.CHANTIERS do
		E.bois[c.cle] = c.bois - 1
	end
	p.m:actionner(p.jeu.Chantiers.PanneauPalissade, a)
	t.vrai(p.note("Il te faut des bûches"))
	for k, c in mode.CHANTIERS do
		local buche = p.jeu:FindFirstChild("Buche")
		p.m:actionner(buche, a)
		p.m:actionner(p.jeu.Chantiers["Panneau" .. c.cle], a)
		t.vrai(mode.bati(c.cle))
		t.vrai(p.jeu:FindFirstChild(c.cle) ~= nil)
		t.egal(p.profil(a).compte.construction, k)
	end
	t.vrai(mode.rayon() > rayon + 8)
	-- nuits spéciales : prévisibles, et de retour toutes les cinq nuits
	t.egal(mode.genre(1), "calme")
	t.egal(mode.genre(3), "brume")
	t.egal(mode.genre(5), "rouge")
	E.nuit, E.feu, E.reste = 5, 100, 0.2
	p.vers(a, "depart")
	t.egal(p.monde:GetAttribute("NuitSpeciale"), "rouge")
	t.vrai(p.note("LUNE ROUGE"))
	p.m:avancer(3)
	local vue
	for _, r in p.messages("repere") do
		vue = vue or (r.cle == "bete" and r.point)
	end
	t.vrai(vue) -- la tour de guet montre la Bête
	E.reste = 0.2
	p.m:avancer(1)
	t.egal(p.monde:GetAttribute("NuitSpeciale"), nil)
	-- rôles : un changement par jour ou par nuit, et un effet réel
	local b = p.arrive("Tom", 2)
	p.vers(a, "depart")
	p.vers(b, "depart")
	local pied = vitesse(a)
	p.demander(a, "role", "eclaireur")
	t.vrai(vitesse(a) > pied * 1.1)
	p.m:avancer(1.5)
	local flair
	for _, r in p.messages("repere") do
		flair = if r.cle == "flair" then r.point else flair
	end
	t.vrai(flair ~= nil)
	p.demander(a, "role", "gardien")
	t.vrai(p.note("prochain lever"))
	t.egal(p.profil(a).roles.choisi, "eclaireur")
	p.demander(a, "role", "roi")
	p.demander(a, "role", {})
	local h = b.Character.Humanoid
	h.Health = 40
	p.demander(b, "role", "soigneur")
	p.m:avancer(4)
	t.vrai(h.Health > 48 and h.Health <= 100)
	E.reste = 0.2
	p.m:avancer(1)
	local clair = mode.rayon()
	p.demander(b, "role", "gardien")
	p.vers(b, "depart")
	t.vrai(mode.rayon() > clair + 5)
	E.reste = 0.2
	p.m:avancer(1)
	-- torche : trois bûches, loin du feu ; la Bête n'entre pas dans sa lumière
	E.phase, E.reste, E.feu = "jour", 900, 100
	E.nuit = 2
	for _ = 1, 3 do
		p.m:actionner(p.jeu:FindFirstChild("Buche"), a)
	end
	p.vers(a, "depart")
	p.demander(a, "torche")
	t.vrai(p.note("t'éclaire déjà"))
	local x, z = E.centre.X + 150, E.centre.Z
	local loin = CFrame.new(x, p.R.hauteur(x, z) + 3, z)
	p.poser(a, loin)
	p.demander(a, "torche")
	t.egal(#E.torches, 1)
	t.vrai(p.jeu:FindFirstChild("Torche") ~= nil)
	p.demander(a, "torche")
	t.vrai(p.note("Il te faut 3 bûches"))
	E.reste = 0.2
	p.m:avancer(1)
	t.egal(E.phase, "nuit")
	for _ = 1, 40 do
		p.m:avancer(1)
		local q = E.bete.PrimaryPart.CFrame.Position
		t.vrai(Vector3.new(q.X - x, 0, q.Z - z).Magnitude > mode.TORCHE.rayon - 0.5)
	end
	t.egal(a.Character.Humanoid.Health, 100)
	p.m:avancer(75)
	t.egal(#E.torches, 0) -- éteinte
	p.vers(a, "depart")
	while E.phase == "nuit" do
		E.feu, E.reste = 100, 0.2
		p.m:avancer(1)
	end
	-- feu éteint : les défenses sont perdues
	E.reste = 0.2
	p.m:avancer(1)
	E.feu, E.reste = 0, 0.2
	p.m:avancer(1)
	t.faux(mode.bati("Tour"))
	t.egal(p.jeu:FindFirstChild("Tour"), nil)
	renaitre(t, p, a, leMode(p).renaissance)
end

function PROFONDEUR.ville(t, nom)
	local p = partie(nom)
	local a = p.arrive("Lina", 1)
	local d, mode = p.profil(a), leMode(p)
	local maisons = p.monde.Ville.Maisons
	p.donner(a, 20000)
	p.demander(a, "decorer", "fleurs")
	t.vrai(p.note("Choisis d'abord une maison"))
	p.m:actionner(maisons.Maison3.Boite, a)
	for _, x in mode.DECORS do
		p.demander(a, "decorer", x.cle)
		t.vrai(d.decors[x.cle] == true)
		t.vrai(maisons.Maison3:FindFirstChild("decor_" .. x.cle) ~= nil)
	end
	t.egal(d.compte.decor, #mode.DECORS)
	local solde = a.leaderstats:GetChildren()[1].Value
	p.demander(a, "decorer", "fleurs") -- déjà acheté : rien n'est pris
	p.demander(a, "decorer", "palais")
	p.demander(a, "decorer", 5)
	t.vrai(a.leaderstats:GetChildren()[1].Value >= solde)
	-- les ajouts suivent le déménagement et disparaissent au départ
	p.m:actionner(maisons.Maison4.Boite, a)
	t.egal(maisons.Maison3:FindFirstChild("decor_fleurs"), nil)
	t.vrai(maisons.Maison4:FindFirstChild("decor_fleurs") ~= nil)
	-- trampoline
	local m = maisons.Maison4
	local q = (CFrame.new(m:GetAttribute("Base")) * CFrame.Angles(0, m:GetAttribute("Cap"), 0)) * mode.TRAMPOLINE
	p.aller(a, q.X, q.Y + 2, q.Z)
	t.vrai(#p.messages("rebond") >= 1)
	-- peinture : gratuite, gardée, et la maison retrouve sa couleur au départ
	local function mur(maison)
		return maison:FindFirstChild("Mur", true).Color
	end
	local origine = mur(m)
	p.demander(a, "peindre", "maison")
	p.demander(a, "peindre", "maison")
	t.egal(d.couleurs.maison, 3)
	t.vrai(mur(m) ~= origine)
	p.demander(a, "peindre", "voiture")
	p.demander(a, "peindre", "chien")
	p.demander(a, "monter")
	local caisse = a.Character:FindFirstChild("Accroche_voiture1").Caisse
	t.egal(math.floor(caisse.Color.R * 255 + 0.5), 244)
	p.demander(a, "monter")
	renaitre(t, p, a, leMode(p).renaissance)
	t.vrai(d.decors.fontaine)
	p.m:retirerJoueur(a)
	p.m:avancer(1)
	t.egal(maisons.Maison4:FindFirstChild("decor_fleurs"), nil)
	t.egal(mur(m), origine)
	p.sansErreur()
end

for nom, mode in MODES do
	if retenu(nom) and PROFONDEUR[mode] then
		M[`{nom} : collections, défis et renaissance`] = function(t)
			PROFONDEUR[mode](t, nom)
		end
	end
end

--------------------------------------------------------------------------------
-- Solidité et jeu entre amis
--------------------------------------------------------------------------------

-- Sommets, perles, esprits, plantes, pierres, cuisine, photos, barque, sentier et chapitres.
local function merveilles(nom)
	return function(t)
		local p = partie(nom)
		local a = p.arrive("Ana", 1, "fr-fr")
		p.m:avancer(3)
		local d = p.profil(a)
		local Lighting = p.game:GetService("Lighting")
		local places = p.R.merveilles
		local function aller(o, dy)
			p.poser(a, CFrame.new(o.x, o.y + (dy or 3), o.z))
			p.m:avancer(0.6)
		end
		if MODES[nom] == "nuits" then
			local mode = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode)
			mode.etat.phase, mode.etat.reste, mode.etat.feu = "jour", 9000, 100
		end

		-- sommets : un drapeau chacun, une seule fois
		t.vrai(#places.sommets >= 1)
		for k, o in places.sommets do
			aller(o)
			t.vrai(d.sommets[tostring(k)] == true)
		end
		t.egal(d.compte.sommet, #places.sommets)
		aller(places.sommets[1])
		t.egal(d.compte.sommet, #places.sommets)

		-- perles : au fond de l'eau ; sans air, on est ramené sur la berge, vivant
		for k, o in places.perles do
			t.vrai(p.R.niveauEau(o.x, o.z) - o.y > 7)
			aller(o, 1)
			t.vrai(d.perles[tostring(k)] == true)
		end
		if places.perles[1] then
			local o = places.perles[1]
			aller(o, 1)
			for _ = 1, 36 do
				p.m:avancer(1)
			end
			t.vrai(p.note("Plus d'air"))
			t.vrai(a.Character.Humanoid.Health > 0)
			t.vrai((a.Character.HumanoidRootPart.CFrame.Position - Vector3.new(o.x, o.y, o.z)).Magnitude > 20)
		end

		-- plantes : cueillies en passant, puis il faut attendre qu'elles repoussent
		local cueillies = d.compte.plante or 0 -- quelques-unes sur le chemin des épreuves d'avant
		for _, o in places.plantes do
			aller(o)
			t.vrai(d.compte.plante >= cueillies)
			cueillies = d.compte.plante
		end
		t.vrai(cueillies >= #places.plantes)
		aller(places.plantes[#places.plantes])
		t.egal(d.compte.plante, cueillies)
		for e = 1, 4 do
			t.vrai((d.plantes[tostring(e)] or 0) >= 2)
		end

		-- cuisine : près d'un feu seulement, avec ce qu'il faut, et l'effet s'arrête
		local corps = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Corps)
		t.vrai(#corps.feux >= 1)
		p.demander(a, "cuisiner", "soupe")
		t.vrai(p.note("Approche-toi d'un feu"))
		p.poser(a, CFrame.new(corps.feux[1] + Vector3.new(6, 2, 0)))
		p.m:avancer(1)
		local avant = vitesse(a)
		local stock = d.plantes["1"]
		p.demander(a, "cuisiner", "soupe")
		t.egal(d.plantes["1"], stock - 2)
		t.vrai(vitesse(a) > avant * 1.15)
		p.demander(a, "cuisiner", "festin") -- un seul plat à la fois
		t.vrai(vitesse(a) < avant * 1.3)
		p.demander(a, "cuisiner", "potion")
		p.demander(a, "cuisiner", { "soupe" })
		p.sansErreur()
		d.plantes = { ["1"] = 1 }
		p.demander(a, "cuisiner", "soupe")
		t.vrai(p.note("Il te manque des plantes"))

		-- esprits : la nuit, en marchant ; en courant, ils se cachent
		Lighting.ClockTime = 12
		if places.esprits[1] then
			aller(places.esprits[1], 0)
			t.egal(d.esprits["1"], nil)
			for k, o in places.esprits do
				Lighting.ClockTime = 23
				aller(o, 0)
				t.vrai(d.esprits[tostring(k)] == true)
			end
			t.egal(d.compte.feufollet, #places.esprits)
		end

		-- pierres chantantes : une fausse note recommence, la bonne mélodie récompense
		t.vrai(places.cercle ~= nil)
		aller(places.cercle, 4)
		local pierres = p.monde.Pierres
		p.m:actionner(pierres.Autel.PrimaryPart, a)
		local suite = p.messages("chant")[1].suite
		t.egal(#suite, 3)
		p.m:avancer(#suite * 0.75 + 0.5)
		p.m:actionner(pierres["Pierre" .. suite[1] % 5 + 1].PrimaryPart, a)
		t.vrai(p.note("Fausse note"))
		p.m:actionner(pierres.Autel.PrimaryPart, a)
		suite = p.messages("chant")[2].suite
		p.m:avancer(#suite * 0.75 + 0.5)
		for _, k in suite do
			p.m:actionner(pierres["Pierre" .. k].PrimaryPart, a)
		end
		t.egal(d.compte.chant, 1)

		-- sentier lumineux : part du joueur et se rapproche du but (avant Bob : le simulateur
		-- attribue les demandes des écrans au dernier arrivé)
		if p.R.def.mode == "exploration" then
			table.clear(d.lieux) -- la tournée des sommets a pu tout faire découvrir
			d.lieux.depart = true
			p.vers(a, "depart")
			p.m:avancer(5)
			local traces = p.messages("sentier")
			local points = traces[#traces].points
			t.vrai(points ~= nil and #points >= 2)
			t.vrai(#p.game:GetService("Workspace"):FindFirstChild("Merveilles"):GetChildren() > 0)
		end

		-- défis photo : seulement ceux que ce monde permet, un par situation
		Lighting.ClockTime = 17.5
		aller(places.sommets[1])
		p.demander(a, "photo")
		t.vrai(d.photos.sommet)
		t.vrai(d.photos.coucher or MODES[nom] == "nuits") -- là-bas, le jeu règle lui-même l'heure
		t.egal(d.photos.eau, nil)
		p.demander(a, "photo") -- trop vite, et déjà faits
		local b = p.arrive("Bob", 2, "en-us")
		p.m:avancer(3)
		p.poser(b, a.Character.HumanoidRootPart.CFrame * CFrame.new(6, 0, 0))
		p.m:avancer(2)
		p.demander(a, "photo")
		t.vrai(d.photos.ami)

		-- barque : on embarque, on vogue sur l'eau, on revient à terre
		for k, o in places.amarres do
			local m = p.monde.Amarres["Amarre" .. k]
			p.m:actionner(m.PrimaryPart, a)
			t.egal(a.Character:GetAttribute("Monture"), "barque")
			p.libre(a)
			local depart = a.Character.HumanoidRootPart.CFrame.Position
			t.vrai(p.R.hauteur(depart.X, depart.Z) < o.eau - 3)
			a.Character.Humanoid.MoveDirection = Vector3.new(o.dx, 0, o.dz)
			p.m:avancer(2)
			local ici = a.Character.HumanoidRootPart.CFrame.Position
			t.vrai((ici - depart).Magnitude > 12)
			t.vrai(math.abs(ici.Y - o.eau - 2.54) < 0.5)
			-- assis sur le banc du milieu (1,69 de haut, 0,9 en arrière), pas debout au-dessus
			local coque = a.Character:FindFirstChild("Accroche_barque").PrimaryPart
			local w = coque:FindFirstChildOfClass("Weld")
			local origine = w.C0 * p.game:GetService("ServerStorage").Montures.barque.PrimaryPart.CFrame:Inverse()
			local banc = origine * Vector3.new(0, 1.69, 0.9)
			t.vrai(math.abs(banc.Y + 1.3) < 0.15 and math.abs(banc.Z) < 0.15)
			a.Character.Humanoid.MoveDirection = Vector3.new()
			p.demander(a, "debarquer")
			t.egal(a.Character:GetAttribute("Monture"), nil)
			t.faux(a.Character.Humanoid.PlatformStand)
		end
		t.egal(d.compte.barque or 0, #places.amarres)

		-- histoire : cinq chapitres lisibles, qui avancent avec ce qui a été fait
		local histoire = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Histoire)
		t.egal(#histoire.chapitres, 5)
		for _, c in histoire.chapitres do
			t.vrai(#c.recitFr > 40 and #c.recitEn > 40 and #c.recitFr < 260)
			d.compte[c.fait] = math.max(d.compte[c.fait] or 0, c.n)
		end
		p.m:avancer(4)
		t.egal(d.histoire.chapitre, 6)
		t.vrai(p.note("a vécu toute l'histoire"))
		t.vrai(#p.messages("chapitre") >= 1)
		p.sansErreur()
	end
end

local function solidite(nom)
	return function(t)
		-- une sauvegarde abîmée n'empêche jamais de jouer
		local p = partie(nom, {
			donnees = {
				version = 1,
				monnaie = 1e6,
				jeu = {
					niveaux = { vitesse = 9999, monture = "x", inconnue = 3 },
					lieux = "oups",
					eclats = 12,
					dinos = "rex",
					semis = { ["1"] = "x", ["2"] = { c = 1 }, y = { c = 1, d = 1, f = 2 } },
					recoltes = { { m = 3 }, "x" },
					graines = 7,
					sac = 3,
					panier = false,
					objets = { 1, "a" },
					compagnons = 5,
					compte = "beaucoup",
					aventure = 0 / 0,
					reglages = { finesse = math.huge },
					tresors = "deux",
				},
			},
		})
		p.m.amis["1-2"] = true
		local a = p.arrive("Lina", 1)
		p.sansErreur()
		local d = p.profil(a)
		t.vrai(d.niveaux.vitesse < 100)
		t.egal(d.niveaux.monture, nil)
		t.egal(type(d.lieux), "table")
		t.egal(d.tresors, 0)

		-- triche : un saut impossible est annulé, la marche normale ne l'est jamais
		local racine = a.Character.HumanoidRootPart
		p.vers(a, "depart")
		local ici = racine.CFrame.Position
		a.Character:PivotTo(CFrame.new(ici + Vector3.new(600, 0, 0)))
		p.m:avancer(0.6)
		t.vrai((racine.CFrame.Position - ici).Magnitude < 5)
		a.Character:PivotTo(CFrame.new(ici + Vector3.new(0, 300, 0)))
		p.m:avancer(0.6)
		t.vrai((racine.CFrame.Position - ici).Magnitude < 12)
		local v = a.Character.Humanoid.WalkSpeed
		for k = 1, 40 do
			a.Character:PivotTo(CFrame.new(ici + Vector3.new((if k <= 20 then k else 40 - k) * v * 0.25, 0, 0)))
			p.m:avancer(0.25)
		end
		t.vrai((racine.CFrame.Position - ici).Magnitude < 1)
		-- sorti du monde par le bas : ramené
		p.poser(a, CFrame.new(ici.X, -600, ici.Z))
		p.m:avancer(1)
		t.vrai(racine.CFrame.Position.Y > -60)
		t.vrai(p.note("hors du monde"))

		-- codes : une fois, sans tenir compte de la casse ni des espaces
		p.demander(a, "code", " bien venue ")
		t.vrai(p.note("Code accepté"))
		local solde = a.leaderstats:GetChildren()[1].Value
		p.m:avancer(1)
		p.demander(a, "code", "BIENVENUE")
		t.vrai(p.note("déjà utilisé"))
		t.vrai(a.leaderstats:GetChildren()[1].Value <= solde + 1000)
		p.m:avancer(1)
		p.demander(a, "code", "PIRATE")
		t.vrai(p.note("n'existe pas"))
		p.demander(a, "code", 12)
		p.demander(a, "code", string.rep("A", 5000))

		-- tenues : achetées, visibles, remplacées, gardées après la mort
		d.aventure.xp = 1e6
		p.vers(a, p.R.def.lieux[2].cle) -- une découverte : le niveau est recalculé
		p.demander(a, "chapeau", "paille")
		t.vrai(a.Character:FindFirstChild("Accroche_chapeau_paille") ~= nil)
		p.demander(a, "chapeau", "bonnet")
		p.demander(a, "cape", "rouge")
		p.demander(a, "chapeau", "fez")
		t.egal(a.Character:FindFirstChild("Accroche_chapeau_paille"), nil)
		p.libre(a)
		p.m:reapparaitre(a)
		p.m:avancer(1)
		t.vrai(a.Character:FindFirstChild("Accroche_chapeau_bonnet") ~= nil)
		t.vrai(a.Character:FindFirstChild("Accroche_cape_rouge") ~= nil)

		-- rejoindre : un ami oui, un inconnu non ; feu d'artifice vu par les deux
		local b, c = p.arrive("Tom", 2), p.arrive("Zoe", 3)
		p.vers(a, "depart")
		p.vers(c, "depart")
		p.aller(b, ici.X + 90, ici.Y, ici.Z)
		p.demander(c, "rejoindre", 2)
		t.vrai(p.note("Seulement pour tes amis"))
		p.demander(a, "rejoindre", 2)
		t.vrai(
			(a.Character.HumanoidRootPart.CFrame.Position - b.Character.HumanoidRootPart.CFrame.Position).Magnitude < 6
		)
		p.demander(a, "rejoindre", 2)
		t.vrai(p.note("Patiente"))
		p.demander(a, "rejoindre", {})
		p.demander(a, "fusee")
		p.demander(a, "fusee") -- trop tôt
		t.egal(#p.messages("fusee"), 3)
		t.egal(d.compte.fusee, 1)

		-- onglets « Ensemble » et « Statistiques », et finesse automatique
		local gui = a.PlayerGui
		local Outils = p.m:requerir(p.game:GetService("ReplicatedStorage").MondeEcran.Outils, a)
		local O = Outils.pour(a)
		O.ouvrirCarnet("ensemble")
		t.vrai(gui.Carnet.Panneau.Contenu:FindFirstChild("Inviter") ~= nil)
		t.vrai(gui.Carnet.Panneau.Contenu:FindFirstChild("Joueur2") ~= nil)
		p.m:cliquer(gui.Carnet.Panneau.Contenu.Geste_wave.Action)
		O.ouvrirCarnet("stats")
		t.vrai(gui.Carnet.Panneau.Contenu:FindFirstChild("Stat1") ~= nil)
		O.appliquer({ auto = false }) -- le moteur simulé affiche peu d'images par seconde
		p.m:avancer(50)
		O.appliquer({ finesse = 3, auto = true })
		for _ = 1, 11 do
			O.jugerFluidite(15)
		end
		t.egal(O.reglages.finesse, 3)
		for _ = 1, 3 do
			O.jugerFluidite(15)
		end
		t.egal(O.reglages.finesse, 2)
		p.sansErreur()
	end
end

--------------------------------------------------------------------------------
-- Aventure commune : carnet, trésors, courses, habitants, événements, compagnons
--------------------------------------------------------------------------------

--[[
	Budget : au-delà, un téléphone peine. Ce sont nos plafonds, posés juste au-dessus de ce que les
	dix mondes demandent aujourd'hui, pas des limites données par Roblox. En dépasser un oblige à
	alléger, ou à relever le plafond en connaissance de cause.
]]
local BUDGET = {
	pieces = 21500, -- tout le monde, arbres de secours compris
	serrees = 2300, -- pièces dans un carré de 256 studs, ce qui se charge en même temps
	lumieres = 30, -- lampes dans un carré de 128 studs
	ombres = 6, -- lampes qui projettent des ombres
	portees = 2000, -- ombres de pièces dans un carré de 256 studs
	messages = 70, -- messages par minute à un joueur qui ne fait rien
	octets = 30000, -- et leur poids
}

local function budget(nom)
	return function(t)
		local p = partie(nom)
		local pieces, portees, ombres, cases, ombrees, lampes = 0, 0, 0, {}, {}, {}
		local function ranger(table_, position, cote)
			local k = `{position.X // cote} {position.Z // cote}`
			table_[k] = (table_[k] or 0) + 1
			return table_[k]
		end
		local serrees, lumieres = 0, 0
		-- une position qui n'est pas un nombre (barre verticale mal orientée) rend la pièce invisible
		for _, service in { "Workspace", "ReplicatedStorage", "ServerStorage" } do
			for _, o in p.game:GetService(service):GetDescendants() do
				if o:IsA("BasePart") then
					local c = o.CFrame
					local somme = c.X + c.Y + c.Z + c.LookVector.X + c.RightVector.X + c.UpVector.X
					assert(somme == somme and math.abs(somme) < 1e6, `{o:GetFullName()} n'a pas de position`)
				end
			end
		end
		for _, o in p.monde:GetDescendants() do
			if o:IsA("BasePart") then
				pieces += 1
				if o.CastShadow then
					portees = math.max(portees, ranger(ombrees, o.CFrame.Position, 256))
				end
				serrees = math.max(serrees, ranger(cases, o.CFrame.Position, 256))
				assert(o.Anchored or o:FindFirstChildOfClass("Weld"), `{o:GetFullName()} n'est pas ancrée`) -- ni soudée : elle tomberait
				assert(not o.CanTouch or o.ClassName == "SpawnLocation", `{o:GetFullName()} : CanTouch`)
			elseif o:IsA("Light") then
				ombres += if o.Shadows then 1 else 0
				if o.Parent:IsA("BasePart") then
					lumieres = math.max(lumieres, ranger(lampes, o.Parent.CFrame.Position, 128))
				end
			end
		end
		local a = p.arrive("Lina", 1)
		p.m:avancer(20)
		local avant = #p.m.evenementsClient
		p.m:avancer(60)
		local octets = 0
		for k = avant + 1, #p.m.evenementsClient do
			local ok, texte = pcall(serde.encode, "json", p.m.evenementsClient[k].args[1])
			octets += if ok then #texte else 200
		end
		local mesure = {
			pieces = pieces,
			serrees = serrees,
			lumieres = lumieres,
			ombres = ombres,
			portees = portees,
			messages = #p.m.evenementsClient - avant,
			octets = octets,
		}
		if process.env.BUDGET then
			print(nom, serde.encode("json", mesure))
		end
		for cle, plafond in BUDGET do
			assert(mesure[cle] <= plafond, `{nom} : {cle} = {mesure[cle]}, plafond {plafond}`)
		end

		-- parcours du débutant : chaque étape est mesurée une fois, dans l'ordre, sans trou
		local function etapes()
			local r = {}
			for _, x in p.m.mesures do
				if x.etape then
					table.insert(r, x.etape)
				end
			end
			return r
		end
		local function valeurs(cle)
			local r = {}
			for _, x in p.m.mesures do
				if x.nom == cle and x.valeur then
					table.insert(r, x.valeur)
				end
			end
			return r
		end
		t.egal(#etapes(), 1)
		t.egal(#valeurs("LoadingSeconds"), 1)
		t.vrai(valeurs("LoadingSeconds")[1] < 15)
		p.demander(a, "fluidite", 0 / 0)
		p.demander(a, "fluidite", "vite")
		p.demander(a, "fluidite", 57.4)
		p.demander(a, "fluidite", 12)
		t.egal(#valeurs("FramesPerSecond"), 1)
		local o = a.Character.HumanoidRootPart.CFrame.Position
		p.aller(a, o.X + 30, o.Y, o.Z)
		t.vrai(#etapes() >= 2) -- ces pas peuvent déjà réussir une étape du guide
		local Carnet = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Carnet)
		local s, pas = nil, Carnet.pas
		function Carnet.pas(ctx, dt)
			for _, x in ctx.sessions do
				s = x
			end
			return pas(ctx, dt)
		end
		p.m:avancer(1)
		local Jeu = p.profil(a)
		while Carnet.guide[Jeu.aventure.guide] do
			local e = Carnet.guide[Jeu.aventure.guide]
			Carnet.evenement(nil, s, e.fait, e.n)
		end
		t.egal(#etapes(), 2 + #Carnet.guide)
		for k, n in etapes() do
			t.egal(n, k)
		end
		p.m:retirerJoueur(a)
		p.m:avancer(1)
		t.egal(#valeurs("SessionMinutes"), 1)
		t.vrai(valeurs("SessionMinutes")[1] > 1)
		p.arrive("Lina", 1) -- de retour : plus un débutant
		p.m:avancer(5)
		t.egal(#etapes(), 2 + #Carnet.guide)
		p.sansErreur()
	end
end

local function defis(nom)
	return function(t)
		local p = partie(nom)
		local a, b = p.arrive("Lina", 1), p.arrive("Tom", 2)
		local da, db = p.profil(a), p.profil(b)
		p.vers(a, "depart")
		p.vers(b, "depart")

		-- météorite : tombée au sec, brisée à deux, tous les deux payés ; un bouton martelé ne sert à rien
		local e = p.evenement("meteorite", a)
		p.m:avancer(2.6)
		t.egal(#p.messages("meteore"), 2)
		local q = e.piece.CFrame.Position
		t.vrai(q.Y > p.R.hauteur(q.X, q.Z) - 2)
		t.vrai(not p.R.niveauEau(q.X, q.Z) or q.Y > p.R.niveauEau(q.X, q.Z))
		local pv = e.pv
		p.m:actionner(e.piece, a)
		p.m:actionner(e.piece, a)
		t.egal(e.pv, pv - 1)
		for _ = 1, 60 do
			if e.fini then
				break
			end
			p.m:avancer(0.35)
			p.m:actionner(e.piece, a)
			if not e.fini then
				p.m:actionner(e.piece, b)
			end
		end
		t.vrai(e.fini)
		p.m:avancer(1)
		t.vrai(p.note("Météorite brisée"))
		t.vrai(da.compte.evenement == 1 and db.compte.evenement == 1)
		t.egal(p.jeu:FindFirstChild("Evenement"), nil)
		-- laissée seule : elle disparaît, sans récompense
		e = p.evenement("meteorite", a)
		p.m:actionner(e.piece, a)
		e.duree = 0.3
		p.m:avancer(1)
		t.vrai(p.note("Trop tard cette fois"))
		t.egal(p.jeu:FindFirstChild("Evenement"), nil)

		-- marchand : trois offres payées, effets réels, qui survivent à une chute puis s'arrêtent
		e = p.evenement("marchand", a)
		local modele = p.jeu:FindFirstChild("Evenement")
		local API = p.m:requerir(p.game:GetService("ServerScriptService").Noyau.API)
		local solde = a.leaderstats:GetChildren()[1].Value
		t.vrai(solde == 0 or API.depenserMonnaie(a, solde, "test"))
		p.m:actionner(modele.Offre1, a)
		t.vrai(p.note("Il te faut"))
		p.donner(a, 100000)
		local pied = a.Character.Humanoid.WalkSpeed
		p.m:actionner(modele.Offre1, a)
		p.m:actionner(modele.Offre2, a)
		p.m:actionner(modele.Offre3, a)
		p.m:avancer(0.5)
		t.vrai(math.abs(a.Character.Humanoid.WalkSpeed / pied - 1.25) < 0.01)
		p.m:reapparaitre(a)
		p.m:avancer(1)
		t.vrai(math.abs(a.Character.Humanoid.WalkSpeed / pied - 1.25) < 0.01)
		if (p.R.def.reliques or 0) > 0 then
			local marque
			for _, r in p.messages("repere") do
				marque = if r.cle == "carte" then r.point else marque
			end
			p.aller(a, marque.X, marque.Y - 6, marque.Z)
			t.vrai(next(da.eclats) ~= nil)
		else
			p.demander(a, "fusee")
			t.egal(da.compte.fusee, 1)
			t.vrai(p.etat(a).ensemble ~= nil)
		end
		p.m:avancer(242)
		t.vrai(math.abs(a.Character.Humanoid.WalkSpeed - pied) < 0.01)
		t.egal(p.jeu:FindFirstChild("Evenement"), nil)

		-- grande course : départ commun, classement à l'arrivée ; qui n'est pas là ne court pas
		local evenements = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Evenements)
		if table.find(evenements.liste, "course") then
			e = p.evenement("course", a)
			local c = e.course
			local depart = p.monde.Courses["Course" .. c.k].PrimaryPart.CFrame.Position
			p.poser(a, CFrame.new(depart + Vector3.new(4, 3, 0)))
			p.poser(b, CFrame.new(depart + Vector3.new(-4, 3, 0)))
			local avant = da.compte.course or 0
			e.duree = 0.3
			p.m:avancer(3.6)
			for k, porte in c.portes do
				p.poser(a, CFrame.new(porte.x, porte.y + 3, porte.z))
				p.m:avancer(0.4)
				if k < #c.portes then
					p.poser(b, CFrame.new(porte.x, porte.y + 3, porte.z))
				end
				p.m:avancer(0.4)
			end
			t.vrai(p.note("🥇 Lina : place 1"))
			t.vrai(evenements.actuel ~= nil) -- Tom court encore
			local fin = c.portes[#c.portes]
			p.poser(b, CFrame.new(fin.x, fin.y + 3, fin.z))
			p.m:avancer(1.2)
			t.vrai(p.note("🥈 Tom : place 2"))
			t.egal(da.compte.course, avant + 1)
			t.egal(evenements.actuel, nil)
			-- personne au rendez-vous : elle s'arrête sans bruit
			e = p.evenement("course", a)
			p.aller(a, depart.X + 120, p.R.hauteur(depart.X + 120, depart.Z) + 3, depart.Z)
			p.aller(b, depart.X + 120, p.R.hauteur(depart.X + 120, depart.Z) + 3, depart.Z)
			e.duree = 0.3
			p.m:avancer(1.5)
			t.egal(evenements.actuel, nil)
		end

		-- objectif commun : chaque but est faisable, compté, puis fêté par ceux qui ont aidé
		local objectif = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Objectif)
		if objectif.actuel then
			objectif.actuel.reste, objectif.actuel.fini = 0, true
			p.m:avancer(0.5)
		end
		objectif.attente = 0
		p.m:avancer(0.5)
		local o = objectif.actuel
		t.vrai(o ~= nil and o.n > 0 and #o.fr > 0 and #o.en > 0)
		local faux = {
			bonus = {},
			sessions = {},
			gagner = function()
				return 1
			end,
			echelle = function()
				return 1
			end,
			noter = function() end,
			signaler = function() end,
		}
		objectif.evenement(faux, {}, "inconnu", 5)
		t.egal(o.fait, 0)
		local moi = { joueur = a }
		objectif.evenement(faux, moi, o.cle, math.ceil(o.n / 2))
		t.vrai(o.fait >= o.n / 2 and not o.fini)
		objectif.evenement(faux, moi, o.cle, 1e6)
		t.vrai(o.fini and o.fait == o.n and o.aides[moi])
		t.egal(faux.bonus.fete, 1.5)
		local fusees = #p.messages("fusee")
		p.m:avancer(6)
		t.vrai(#p.messages("fusee") > fusees)
		p.m:avancer(90)
		t.egal(objectif.actuel, nil)
		p.sansErreur()
	end
end

local function systeme(p, nom)
	return p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes[nom])
end

local function monnaie(joueur)
	return joueur.leaderstats:GetChildren()[1].Value
end

local function aventure(nom)
	return function(t)
		local p = partie(nom)
		p.m.amis["1-2"] = true
		local a = p.arrive("Lina", 1)
		p.sansErreur()
		local d = p.profil(a)
		local av = d.aventure

		-- premiers pas affichés, puis réussis en marchant
		local carnets = p.messages("carnet")
		t.vrai(#carnets > 0)
		t.vrai(carnets[#carnets].guide ~= nil)
		t.egal(#carnets[#carnets].missions, 3)
		t.vrai(#carnets[#carnets].succes * 3 >= 30)
		t.vrai(a.PlayerGui.Bord.Gauche.Guide.Visible)
		local o = a.Character.HumanoidRootPart.CFrame.Position
		for k = 1, 8 do
			p.aller(a, o.X + (k % 2) * 40, o.Y, o.Z)
		end
		t.vrai((d.compte.marche or 0) >= 200)
		t.vrai(av.xp >= 0)
		-- un voyage instantané ne compte pas comme de la marche
		local marche = d.compte.marche
		p.aller(a, o.X + 900, o.Y, o.Z)
		p.aller(a, o.X, o.Y, o.Z)
		t.vrai(d.compte.marche - marche < 200)

		-- mission : réclamée une fois, jamais avant la fin
		local avant = monnaie(a)
		p.demander(a, "mission", 1)
		t.vrai(av.pris["1"] == nil)
		av.fait["1"] = 1e9
		p.demander(a, "mission", 1)
		t.vrai(av.pris["1"] == true and monnaie(a) > avant)
		avant = monnaie(a)
		p.demander(a, "mission", 1)
		p.demander(a, "mission", "x")
		p.demander(a, "mission", 0 / 0)
		p.demander(a, "mission")
		t.egal(p.note("Mission récompensée"), true)
		-- cadeau de présence
		p.demander(a, "cadeau")
		t.egal(av.cadeau, 0)
		av.temps = 301
		p.demander(a, "cadeau")
		p.demander(a, "cadeau")
		t.egal(av.cadeau, 1)

		-- réglages : types vérifiés
		p.demander(a, "reglage", { cle = "sons", valeur = false })
		p.demander(a, "reglage", { cle = "sons", valeur = 12 })
		p.demander(a, "reglage", { cle = "pirate", valeur = true })
		p.demander(a, "reglage", { cle = "finesse", valeur = 99 })
		t.egal(d.reglages.sons, false)
		t.egal(d.reglages.finesse, 3)
		t.egal(d.reglages.pirate, nil)

		-- trésor : l'indice change une fois le coffre déterré
		local tresors = systeme(p, "Tresors")
		t.vrai(#tresors.liste >= 8)
		local s = { joueur = a, donnees = d }
		local cible = tresors.actuel(s)
		p.aller(a, cible.x + 40, cible.y + 3, cible.z)
		t.egal(d.tresors, 0)
		p.aller(a, cible.x, cible.y + 3, cible.z)
		p.m:avancer(2)
		t.egal(d.tresors, 1)
		t.vrai(tresors.actuel(s) ~= cible)
		t.egal(d.compte.tresor, 1)

		-- course : toutes les portes dans l'ordre, record gardé
		local courses = systeme(p, "Courses")
		t.vrai(#courses.liste >= 1)
		local c = courses.liste[1]
		if c then
			local arche = p.monde.Courses.Course1.PrimaryPart
			p.m:actionner(arche, a)
			p.m:avancer(3.1)
			for _, q in c.portes do
				p.m:avancer(0.4)
				p.poser(a, CFrame.new(q.x, q.y + 3, q.z))
				p.m:avancer(0.3)
			end
			t.vrai(d.records["1"] ~= nil and d.records["1"] < c.tempsBronze)
			t.egal(d.compte.course, 1)
			p.m:actionner(arche, a) -- abandon : relancer puis retoucher la borne
			p.m:actionner(arche, a)
			t.vrai(p.note("Course abandonnée"))
		end

		-- habitants : parole, puis service accepté et rendu
		local habitants = systeme(p, "Habitants")
		local nombre = 0
		for _, l in p.R.def.lieux do
			nombre += if habitants.liste[l.cle] then 1 else 0
		end
		t.vrai(nombre >= (if MODES[nom] == "nuits" or MODES[nom] == "oeufs" then 1 else #p.R.def.lieux - 1))
		p.m:actionner(habitants.liste.depart.piece, a)
		local dit = p.messages("dialogue")
		t.vrai(#dit == 1 and #dit[1].fr > 0 and #dit[1].en > 0 and dit[1].offreFr ~= nil)
		t.vrai(a.PlayerGui.Aventure.Dialogue.Visible)
		p.demander(a, "accepter")
		t.vrai(d.service ~= nil)
		if d.service.vers then
			p.m:actionner(habitants.liste[d.service.vers].piece, a)
		else
			systeme(p, "Habitants").evenement({
				gagner = function()
					return 1
				end,
				echelle = function()
					return 1
				end,
				noter = function() end,
				repere = function() end,
				signaler = function() end,
			}, { donnees = d }, d.service.fait, 1e6)
		end
		t.egal(d.service, nil)

		-- compagnon : refusé sans argent ou sans niveau, puis acheté et montré
		p.demander(a, "compagnon", "dragonnet")
		t.egal(d.compagnons.dragonnet, nil)
		p.donner(a, 100000)
		p.demander(a, "compagnon", "dragonnet")
		t.egal(d.compagnons.dragonnet, nil) -- niveau trop bas
		p.demander(a, "compagnon", "lapin")
		t.egal(a:GetAttribute("Compagnon"), "lapin")
		p.demander(a, "compagnon", "licorne")
		p.demander(a, "trainee", {})
		p.demander(a, "compagnon", "lapin")
		t.egal(a:GetAttribute("Compagnon"), nil)

		-- ami : +10 % pour les deux
		p.arrive("Tom", 2)
		t.vrai(p.note("Avec ton ami"))

		-- événements : les trois genres se jouent et se nettoient
		local evenements = systeme(p, "Evenements")
		for _, genre in { "etoiles", "doree", "esprit" } do -- les autres : voir « défis à plusieurs »
			evenements.actuel = nil
			evenements.attente = 0
			if MODES[nom] == "peche" then -- le concours de pêche a priorité : ici, il est loin
				local mode = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode)
				t.vrai(mode.sansEvenement() == (mode.concours.attente < 100))
				mode.concours.attente = 1e6
			end
			if MODES[nom] == "nuits" then -- jamais d'événement la nuit : on se place le matin
				local mode = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Mode)
				mode.etat.phase, mode.etat.reste, mode.etat.feu = "jour", 900, 100
				p.m:avancer(8)
			end
			evenements.attente = 0
			p.m:avancer(1)
			t.vrai(evenements.actuel ~= nil)
			p.m:avancer(evenements.actuel.duree * 1.3 + 2)
			t.egal(evenements.actuel, nil)
			t.vrai(genre ~= nil)
		end
		for _, e in p.jeu:GetChildren() do
			t.vrai(e.Name ~= "Evenement")
		end
		t.vrai((d.compte.evenement or 0) >= 1)

		-- grottes : le coffre ne se vide qu'une fois
		for _, g in p.monde.Grottes:GetChildren() do
			p.m:actionner(g.PrimaryPart, a)
			t.vrai(d.grottes[g.Name] == true)
		end
		t.egal(d.compte.grotte or 0, #p.monde.Grottes:GetChildren())
		if d.compte.grotte then
			p.m:actionner(p.monde.Grottes.Grotte1.PrimaryPart, a)
			t.vrai(p.note("déjà vidé"))
			t.egal(d.compte.grotte, #p.monde.Grottes:GetChildren())
		end
		-- tyroliennes : le câble reste au-dessus du sol, et on arrive au bout
		for k, tyro in p.monde.Tyroliennes:GetChildren() do
			local fin = tyro:GetAttribute("P1")
			for i = 2, 15 do -- les pieds pendent à près de huit studs sous le câble
				local precedent = fin
				fin = tyro:GetAttribute("P" .. i)
				for n = 0, 5 do
					local q = precedent:Lerp(fin, n / 5)
					t.vrai(q.Y > p.R.hauteur(q.X, q.Z) + 8)
				end
			end
			p.m:actionner(tyro.PrimaryPart, a)
			p.m:avancer(p.messages("tyrolienne")[k].duree + 0.6)
			t.vrai((a.Character.HumanoidRootPart.CFrame.Position - fin).Magnitude < 14)
			t.egal(d.compte.tyrolienne, k)
			t.faux(a.Character.Humanoid.PlatformStand)
		end
		-- décor de saison : aux bonnes dates seulement
		local voyage = systeme(p, "Voyage")
		local function le(mois, jour)
			return voyage.saison(os.time({ year = 2026, month = mois, day = jour, hour = 12 }))
		end
		t.egal(le(12, 25), "noel")
		t.egal(le(1, 3), "noel")
		t.egal(le(10, 31), "halloween")
		t.egal(le(4, 10), "printemps")
		t.egal(le(7, 21), "ete")
		t.egal(le(11, 15), nil)
		for _, saison in { "noel", "halloween", "printemps", "ete" } do
			t.vrai(#p.game:GetService("ServerStorage").Saisons[saison]:GetChildren() > 10)
		end

		-- météo : annoncée, visible par les écrans, et les fenêtres s'allument le soir
		local ciel = systeme(p, "Ciel")
		for temps in ciel.climat(p.R.def) do
			t.vrai(ciel.NOMS[temps] ~= nil)
			ciel.changer({ monde = p.monde }, temps)
			p.m:avancer(1)
		end
		ciel.changer({ monde = p.monde }, "clair")
		t.egal(p.monde:GetAttribute("Meteo"), "clair")

		-- carnet des animaux : espèces connues seulement, à un rythme raisonnable
		local especes = p.game:GetService("ReplicatedStorage").Animaux:GetChildren()
		if p.R.def.mode == "exploration" then
			t.egal(#especes, 3)
			p.m:avancer(5)
			local function observations() -- l'appareil note aussi les animaux croisés en chemin
				local n = 0
				for _, v in d.especes do
					n += v
				end
				return n
			end
			local dejaVus = observations()
			p.demander(a, "observer", especes[1].Name)
			p.demander(a, "observer", especes[2].Name) -- trop vite
			p.demander(a, "observer", "dragon")
			p.demander(a, "observer", { 1 })
			t.vrai((d.especes[especes[1].Name] or 0) >= 1)
			t.egal(observations(), dejaVus + 1)
			t.egal(d.especes.dragon, nil)
			t.vrai(#p.monde.Cascades:GetChildren() >= 2)
			t.vrai(#p.monde.Panneaux:GetChildren() >= 6)
		end

		-- carte : une épingle par lieu, et le mode photo rend l'écran comme il était
		local carte = a.PlayerGui.Carte
		p.m:cliquer(a.PlayerGui.Monde.Boutons.Carte)
		p.m:avancer(1)
		t.vrai(carte.Panneau.Visible)
		for _, l in p.R.def.lieux do
			t.vrai(carte.Panneau.Fond.Epingles:FindFirstChild(l.cle) ~= nil)
		end
		p.m:cliquer(a.PlayerGui.Monde.Boutons.Ameliorer)
		t.vrai(not carte.Panneau.Visible and a.PlayerGui.Ameliorations.Panneau.Visible)
		p.m:cliquer(a.PlayerGui.Monde.Boutons.Photo)
		t.vrai(not a.PlayerGui.Monde.Enabled and a.PlayerGui.Photo.Enabled)
		p.m:cliquer(a.PlayerGui.Photo.Barre.Filtre)
		p.m:cliquer(a.PlayerGui.Photo.Barre.Quitter)
		t.vrai(a.PlayerGui.Monde.Enabled and not a.PlayerGui.Photo.Enabled)

		-- secours et classement
		p.demander(a, "secours")
		p.m:avancer(130)
		t.vrai(#p.messages("classement") > 0)
		local l1 = p.monde.Classement:FindFirstChild("Ligne1", true)
		t.vrai(l1 ~= nil and #l1.Text > 3)
		t.egal(p.monde.Classement:FindFirstChild("Ligne3", true).Text, "3. Toi ? · You?") -- une place à prendre
		p.m:retirerJoueur(a)
		p.m:avancer(1)
		p.sansErreur()
	end
end

-- Envie de revenir : absence récompensée, week-end, jour, semaine, anniversaire, lanterne.
local function retour(nom)
	return function(t)
		local JOUR = 86400
		local samedi = 1_760_000_000 // JOUR * JOUR + 2 * JOUR + 10 * 3600 -- le 9 octobre 2025 était un jeudi
		local p = partie(nom, {
			donnees = {
				version = 1,
				monnaie = 0,
				stats = { visites = 4 },
				jeu = {
					lieux = {},
					retour = { vu = samedi - 10 * 3600, premier = samedi - 366 * JOUR, repos = "x" },
				},
			},
		}, { debut = samedi })
		local a = p.arrive("Lina", 1)
		p.m:avancer(4)
		p.sansErreur()
		local d = p.profil(a)
		-- dix heures d'absence : 12 min 30 de gains doublés, annoncées avec le week-end
		t.vrai(d.retour.repos > 700 and d.retour.repos <= 750)
		local fenetre = a.PlayerGui.Retour.Fenetre
		t.vrai(fenetre.Visible)
		t.vrai(string.find(fenetre.Lignes.Text, "gains doublés pendant 13 min", 1, true) ~= nil)
		t.vrai(string.find(fenetre.Lignes.Text, "Week-end doré", 1, true) ~= nil)
		t.vrai(p.note("🎂 1 an que tu es venu"))
		-- le cadeau du jour laisse la place, puis revient
		local cadeau = nil
		for _, f in a.PlayerGui.FenetresNoyau:GetChildren() do
			if f:IsA("Frame") and f.Visible then
				cadeau = f
			end
		end
		t.egal(cadeau, nil)
		p.m:cliquer(fenetre.Continuer)
		t.faux(fenetre.Visible)
		for _, f in a.PlayerGui.FenetresNoyau:GetChildren() do
			if f:IsA("Frame") and f.Visible then
				cadeau = f
			end
		end
		t.vrai(cadeau ~= nil)
		cadeau.Visible = false
		-- mission de la semaine : comptée, payée une seule fois
		local Contenu = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Contenu)
		local carnets = p.messages("carnet")
		local semaine = carnets[#carnets].semaine
		t.vrai(semaine.n >= 12 and semaine.fait == 0)
		p.demander(a, "semaine")
		t.faux(p.note("Mission de la semaine +"))
		d.aventure.semaine.fait = semaine.n
		p.demander(a, "semaine")
		p.demander(a, "semaine")
		local payes = 0
		for _, n in p.messages("note") do
			payes += if string.find(n.fr, "Mission de la semaine +", 1, true) then 1 else 0
		end
		t.egal(payes, 1)
		t.vrai(d.aventure.semaine.pris)
		t.vrai(#Contenu.semaine(p.R.def.mode, 3).fr > 0)
		-- éclats du jour : seulement dans les paysages, au sec, une fois chacun
		local eclats = p.messages("eclats_jour")
		if p.R.def.mode == "exploration" then
			local points = eclats[1].points
			t.egal(#points, 5)
			for _, q in points do
				local eau = p.R.niveauEau(q.X, q.Z)
				t.vrai(not eau or q.Y > eau)
			end
			for k = 1, 5 do
				p.aller(a, points[k].X, points[k].Y, points[k].Z)
			end
			t.vrai(p.note("Les 5 éclats du jour"))
			t.egal(#p.messages("eclat_jour"), 5)
			-- la nuit, une lanterne près d'un lieu connu s'éteint ; on la rallume
			local cle = p.R.def.lieux[2].cle
			d.lieux[cle] = true
			p.game:GetService("Lighting").ClockTime = 22
			p.m:avancer(2)
			local l = p.jeu.Lanterne
			t.faux(l.PointLight.Enabled)
			local q = l.CFrame.Position
			p.aller(a, q.X, q.Y - 2, q.Z)
			p.m:actionner(l, a)
			t.vrai(l.PointLight.Enabled)
			t.vrai(p.note("a rallumé la lanterne"))
			p.game:GetService("Lighting").ClockTime = 9
			p.m:avancer(2)
			t.vrai(p.jeu:FindFirstChild("Lanterne") == nil)
		else
			t.egal(#eclats, 0)
		end
		-- règles pures
		local Retour = p.m:requerir(p.game:GetService("ServerScriptService").Monde.Systemes.Retour)
		t.egal(Retour.repos(3 * 3600), 0)
		t.egal(Retour.repos(90 * JOUR), Retour.REPOS_MAX)
		local lundi = samedi - 10 * 3600 + 2 * JOUR
		t.faux(Retour.estWeekend(lundi))
		t.faux(Retour.estWeekend(lundi + 4 * JOUR + 16 * 3600))
		t.vrai(Retour.estWeekend(lundi + 4 * JOUR + 17 * 3600))
		t.vrai(Retour.estWeekend(lundi + 6 * JOUR + 21 * 3600))
		t.faux(Retour.estWeekend(lundi + 6 * JOUR + 22 * 3600))
		t.egal(Retour.anniversaire(0, 300 * JOUR), nil)
		-- un joueur tout neuf n'a pas de fenêtre de retour
		local b = p.arrive("Tom", 2)
		p.m:avancer(4)
		t.faux(b.PlayerGui.Retour.Fenetre.Visible)
		p.sansErreur()
	end
end

-- Merci, équipes, coup de pouce aux débutants, confettis, but suivant.
local function equipe(nom)
	return function(t)
		local p = partie(nom)
		local j = {}
		for k, prenom in { "Lina", "Tom", "Zoé", "Max", "Ali" } do
			j[k] = p.m:ajouterJoueur(prenom, k)
		end
		p.m:avancer(4)
		p.sansErreur()
		-- merci : les deux y gagnent, pas deux fois de suite
		p.demander(j[1], "merci", 2)
		t.egal(p.profil(j[2]).compte.merci, 1)
		p.demander(j[1], "merci", 2)
		t.egal(p.profil(j[2]).compte.merci, 1)
		p.demander(j[1], "merci", 1) -- pas à soi-même
		p.demander(j[1], "merci", 99)
		t.vrai(#p.messages("confettis") >= 1)
		-- inviter, accepter ; pas plus de quatre
		p.demander(j[2], "equipe_accepter") -- sans invitation
		t.egal(p.etat(j[2]).ensemble.equipe, nil)
		for k = 2, 4 do
			p.demander(j[1], "equipe_inviter", k)
			t.egal(p.etat(j[k]).ensemble.invitation, "Lina")
			p.demander(j[k], "equipe_accepter")
			p.m:avancer(3)
		end
		t.egal(p.etat(j[1]).ensemble.equipe, 4)
		p.demander(j[1], "equipe_inviter", 5)
		t.vrai(p.note("Ton équipe est complète"))
		-- une invitation s'éteint toute seule
		p.demander(j[4], "equipe_quitter")
		t.egal(p.etat(j[1]).ensemble.equipe, 3)
		p.m:avancer(3)
		p.demander(j[1], "equipe_inviter", 5)
		p.m:avancer(62)
		t.egal(p.etat(j[5]).ensemble.invitation, nil)
		-- rejoindre un coéquipier qui n'est pas un ami
		p.vers(j[2], "depart")
		local loin = p.R.def.lieux[3]
		p.vers(j[1], loin.cle)
		p.demander(j[2], "rejoindre", 1)
		local function ecart()
			local a, b = j[1].Character.HumanoidRootPart, j[2].Character.HumanoidRootPart
			return (a.CFrame.Position - b.CFrame.Position).Magnitude
		end
		t.vrai(ecart() < 12)
		t.vrai(
			j[2].PlayerGui.Carte:FindFirstChild("Equipier", true) ~= nil
				or j[2].PlayerGui.Bord:FindFirstChild("Equipier", true) ~= nil
		)
		-- le dernier parti dissout l'équipe
		p.m:retirerJoueur(j[1])
		p.m:retirerJoueur(j[3])
		p.m:avancer(2)
		t.egal(p.etat(j[2]).ensemble.equipe, nil)
		-- un débutant à côté d'un joueur avancé
		local carnet = p.profil(j[5]).aventure
		carnet.xp = 20000
		p.vers(j[4], "depart")
		p.vers(j[5], "depart")
		local recus = #p.messages("confettis")
		p.demander(j[4], "merci", 5) -- donne de l'expérience : le niveau se met à jour
		p.m:avancer(3)
		t.vrai(p.note("Tu guides un débutant"))
		t.vrai(p.note("Près d'un joueur avancé"))
		t.vrai(#p.messages("confettis") > recus)
		-- premiers pas finis : le but le plus proche prend la suite
		carnet.guide = 99
		p.m:avancer(2)
		p.demander(j[2], "merci", 5)
		p.m:avancer(3)
		local dernier = nil
		for _, e in p.m.evenementsClient do
			if e.joueur == j[5] and type(e.args[1]) == "table" and e.args[1].type == "carnet" then
				dernier = e.args[1]
			end
		end
		t.vrai(dernier.guide.suite and dernier.guide.fait < dernier.guide.but)
		t.egal(j[5].PlayerGui.Bord.Gauche.Guide.Visible, true)
		p.sansErreur()
	end
end

-- Mourir au pire moment : rien ne reste accroché, et tout remarche ensuite.
-- Le sol écrit dans Roblox est à la hauteur prévue, quelle que soit sa façon de dessiner un cube à moitié
-- plein ; et une mesure impossible ou absurde laisse le monde comme avant.
local function solJuste(nom)
	return function(t)
		local function essayer(solReel)
			local game, R = assembler.place(nom)
			local ws = game:GetService("Workspace")
			ws.Monde:SetAttribute("RayonRelief", 170)
			local m = Moteur.nouveau(game, {})
			m.sol, m.solReel = R.hauteur, solReel
			m:demarrerServeur()
			m:avancer(4)
			t.egal(#m.erreurs, 0)
			local Sol = m:requerir(game:GetService("ServerScriptService").Monde.Systemes.Sol)
			return math.abs(Sol.ecart({ R = R })), ws.Monde:GetAttribute("SolMesure")
		end
		local function bombe(v) -- comme sur les captures de Studio : à moitié plein, un stud trop haut
			return v + 1.2 * v * (1 - v)
		end
		for _, courbe in
			{
				bombe,
				function(v)
					return v
				end,
				function(v)
					return v * v
				end,
				function(v)
					return v + 0.3
				end,
			}
		do
			local ecart, mesure = essayer(courbe)
			t.vrai(mesure)
			assert(ecart < 0.35, `sol à {ecart} stud(s) de la hauteur prévue`)
		end
		local _, mesure = essayer(function()
			return 5
		end)
		t.faux(mesure)
	end
end

local function mourir(nom)
	return function(t)
		local p = partie(nom)
		local a = p.arrive("Lina", 1)
		p.vers(a, "depart")
		local pied = vitesse(a)
		local function sain(quand)
			p.m:reapparaitre(a)
			p.m:avancer(2)
			p.sansErreur()
			for _, o in a.Character:GetChildren() do
				assert(not string.find(o.Name, "^Accroche_"), `{quand} : {o.Name} reste accroché`)
			end
			assert(vitesse(a) == pied, `{quand} : vitesse {vitesse(a)} au lieu de {pied}`)
		end
		local mode = p.R.def.mode
		p.demander(a, "monter")
		local montable = vitesse(a) > pied -- chez les dinosaures, il faut d'abord en élever un grand
		sain("en selle")
		p.demander(a, "planer", true)
		sain("en vol")
		p.demander(a, "monter") -- la monture obéit toujours après
		if montable then
			t.vrai(vitesse(a) > pied)
			p.demander(a, "monter")
		end
		local quais = p.monde:FindFirstChild("Quais") or p.monde:FindFirstChild("Amarres")
		for _, d in quais and quais:GetDescendants() or {} do
			if d:IsA("ProximityPrompt") and d.Enabled then
				p.m:actionner(d.Parent, a)
				p.m:avancer(1)
				sain("en barque")
				break
			end
		end
		if mode == "oeufs" then
			local function voler()
				p.m:actionner(p.jeu.Nid1.Oeuf1.Coquille, a)
				t.vrai(a.Character:FindFirstChild("Accroche_oeuf1") ~= nil)
			end
			voler()
			sain("un œuf dans les bras")
			p.m:avancer(25) -- l'œuf est revenu au nid
			voler()
		elseif mode == "peche" then
			local d = p.R.lieux.depart
			for k = 0, 71 do
				local dir = Vector3.new(math.cos(k * math.pi / 36), 0, math.sin(k * math.pi / 36))
				local q = Vector3.new(d.x, 0, d.z)
				for r = 60, 500, 6 do
					q = Vector3.new(d.x, 0, d.z) + dir * r
					if p.R.hauteur(q.X, q.Z) < -4 then
						break
					end
				end
				p.poser(a, CFrame.lookAt(q - dir * 14 + Vector3.new(0, 8, 0), q + Vector3.new(0, 8, 0)))
				p.demander(a, "lancer")
				if vitesse(a) == 0 then
					break
				end
			end
			t.egal(vitesse(a), 0)
			sain("la ligne à l'eau")
			local panier = #p.profil(a).panier
			p.demander(a, "ferrer", true) -- l'ancienne ligne ne rapporte plus rien
			t.egal(#p.profil(a).panier, panier)
		end
		p.sansErreur()
	end
end

-- Le cavalier est assis sur sa monture : ni enfoncé dedans, ni au-dessus, et elle regarde devant (-Z).
local function enSelle(nom)
	return function(t)
		local vus = 0
		for _, m in assembler.place(nom):GetService("ServerStorage").Montures:GetChildren() do
			local chair = m:GetAttribute("Chair")
			if chair and (m.Name == "cheval" or string.find(m.Name, "^selle")) then
				vus += 1
				local ech, assise = m:GetAttribute("Echelle") or 1, m:GetAttribute("Assise")
				assert(assise, `{m.Name} : pas de hauteur de selle`)
				local z0, dessus, tete, nez = -(m:GetAttribute("Recul") or 0), 0, 0, 0
				for _, q in monde.Chair.creature(monde.Chair.lire(chair), 1) do
					for k = 1, #q.p, 3 do
						local x, y, z = q.p[k] * ech, q.p[k + 1] * ech, q.p[k + 2] * ech
						if q.nom == "tete" then
							tete, nez = tete + 1, nez + z
						elseif math.abs(x) < 0.5 and math.abs(z + z0) < 0.45 then
							dessus = math.max(dessus, y)
						end
					end
				end
				t.vrai(tete > 0)
				assert(nez / tete < -1, `{m.Name} ne regarde pas devant`)
				-- le bassin est à 1,7 stud au-dessus des pieds du cavalier, que « Assise » soulève
				local ecart = assise + 1.7 - dessus
				assert(math.abs(ecart) < 0.75, `{m.Name} : cavalier à {ecart} stud(s) du dos ({dessus})`)
			end
		end
		local monture = monde.relief(nom).def.monture
		t.egal(vus > 0, monture == "cheval" or monture == "dino")
	end
end

-- Pose écrite dans le script d'écran : { hanche x, hanche z, genou x, genou z } de la jambe droite.
local function poseDe(nom)
	local bloc = string.match(fs.readFile("mondes/moteur/Ecran.client.luau"), `local {nom} = (%b\{\})`)
	local pose = {}
	for _, joint in { "RightHip", "RightKnee" } do
		local x, z = string.match(bloc, joint .. " = CFrame%.Angles%(([%d%.%-]+), 0, ([%d%.%-]+)%)")
		table.insert(pose, tonumber(x))
		table.insert(pose, tonumber(z))
	end
	assert(#pose == 4, "pose illisible")
	return pose
end

-- En selle, on voit les jambes : vues de côté, elles ne sont pas dans le corps de la bête. Et le jeu plie
-- les deux sortes d'articulations que Roblox donne aux personnages (vu dans Studio le 23/12/2026).
local function jambes(nom)
	return function(t)
		local def = monde.relief(nom).def
		if def.monture ~= "cheval" and def.monture ~= "dino" then
			return
		end
		local function tourne(a, b, v)
			local x, y = v[1] * math.cos(b) - v[2] * math.sin(b), v[1] * math.sin(b) + v[2] * math.cos(b)
			return { x, y * math.cos(a) - v[3] * math.sin(a), y * math.sin(a) + v[3] * math.cos(a) }
		end
		local pose = poseDe(if def.monture == "dino" then "SUR_LE_DOS" else "EN_SELLE")
		local essayees = 0
		for _, m in assembler.place(nom):GetService("ServerStorage").Montures:GetChildren() do
			local chair = m:GetAttribute("Chair")
			if not chair or not (m.Name == "cheval" or m.Name == "selle1") then
				continue
			end
			local ech, faces = m:GetAttribute("Echelle") or 1, {}
			for _, q in monde.Chair.creature(monde.Chair.lire(chair), 1) do
				if q.nom == "corps" or q.nom == "cou" then
					for k = 1, #q.t do
						local i = q.t[k] * 3
						table.insert(faces, { q.p[i - 2] * ech, q.p[i - 1] * ech, q.p[i] * ech })
					end
				end
			end
			local function dehors(p) -- rien du corps entre ce point et qui regarde de côté
				for k = 1, #faces, 3 do
					local a, b, c = faces[k], faces[k + 1], faces[k + 2]
					local uy, uz, vy, vz = b[2] - a[2], b[3] - a[3], c[2] - a[2], c[3] - a[3]
					local d = uy * vz - uz * vy
					if math.abs(d) > 1e-9 then
						local y, z = p[2] - a[2], p[3] - a[3]
						local u, v = (y * vz - z * vy) / d, (uy * z - uz * y) / d
						if u >= 0 and v >= 0 and u + v <= 1 and a[1] + u * (b[1] - a[1]) + v * (c[1] - a[1]) > p[1] then
							return false
						end
					end
				end
				return true
			end
			local hanche = { 0.8, m:GetAttribute("Assise") + 1.85, m:GetAttribute("Recul") or 0 }
			local cuisse = tourne(pose[1], pose[2], { 0, -0.95, 0 })
			local mollet = tourne(pose[1], pose[2], tourne(pose[3], pose[4], { 0, -0.95, 0 }))
			local vus = 0
			for _, f in { { 0.5, 0 }, { 1, 0 }, { 1, 0.5 }, { 1, 1 } } do
				local p = {}
				for k = 1, 3 do
					p[k] = hanche[k] + cuisse[k] * f[1] + mollet[k] * f[2]
				end
				vus += if dehors(p) then 1 else 0
			end
			essayees += 1
			assert(vus >= 3, `{m.Name} : {vus} point(s) de la jambe sur 4 hors du corps`)
		end
		t.vrai(essayees > 0)
		local p = partie(nom)
		local a = p.arrive("Lina", 1)
		p.m:avancer(3)
		local joints = {}
		for joint, classe in { LeftHip = "AnimationConstraint", RightHip = "Motor6D" } do
			local o = Instance.new(classe)
			o.Name, o.Parent = joint, a.Character
			joints[joint] = o
		end
		a.Character:SetAttribute("Monture", def.monture)
		p.m:avancer(0.2)
		for joint, o in joints do
			assert(o.Transform ~= CFrame.new(), `{joint} ({o.ClassName}) reste droit en selle`)
		end
	end
end

-- Joueur imprévisible : deux robots font tout ce qu'un joueur peut faire, dans le désordre (cliquer
-- sur chaque bouton visible, actionner ce qui est à portée, monter, planer, voyager, embarquer, tomber
-- à l'eau, mourir, partir et revenir). Après chaque geste, leur état doit rester sain. La graine rend
-- la suite rejouable : l'erreur donne les derniers gestes.
local NB_GESTES = tonumber(process.env.GESTES or "") or 260
local GRAINE = tonumber(process.env.GRAINE or "") or 11
local function imprevisible(nom)
	return function(t)
		-- œufs et refuge : Lina a déjà de quoi monter, sinon aucun robot ne serait jamais en selle
		local deja = {
			oeufs = { dinos = { { r = 3, f = 1, e = true } } },
			refuge = { betes = { { r = 3, n = 6, x = 0 } } },
		}
		local jeu = deja[MODES[nom]]
		local p = partie(nom, jeu and { donnees = { version = 1, monnaie = 500, jeu = jeu } })
		local m, R = p.m, p.R
		local alea = GRAINE
		local function hasard(n)
			alea = (alea * 1103515245 + 12345) % 2147483648
			return alea // 65536 % n + 1
		end
		local robots = { p.arrive("Lina", 1), p.arrive("Max", 2, "en-us") }
		m:avancer(4)
		local journal, faits = {}, {}
		local function boutons(joueur)
			local liste = {}
			local function parcourir(o)
				for _, e in o:GetChildren() do
					if e:IsA("ScreenGui") then
						if e.Enabled then
							parcourir(e)
						end
					elseif not e:IsA("GuiObject") then
						parcourir(e)
					elseif e.Visible then
						if e:IsA("GuiButton") then
							table.insert(liste, e)
						end
						parcourir(e)
					end
				end
			end
			parcourir(joueur.PlayerGui)
			return liste
		end
		local function invites()
			local liste = {}
			for _, d in p.game:GetService("Workspace"):GetDescendants() do
				if d:IsA("ProximityPrompt") and d.Enabled and d.Parent and d.Parent:IsA("BasePart") then
					table.insert(liste, d)
				end
			end
			return liste
		end
		local G = {}
		function G.bouton(j)
			local liste = boutons(j)
			local b = liste[hasard(math.max(1, #liste))]
			if b then
				local nomBouton = b.Name -- le clic peut effacer le bouton lui-même
				m:signal(b, "Activated"):Fire()
				return nomBouton
			end
			return "aucun"
		end
		G.bouton2, G.bouton3 = G.bouton, G.bouton -- le geste le plus courant
		function G.actionner(j)
			local liste = invites()
			local i = liste[hasard(math.max(1, #liste))]
			if not i then
				return "rien"
			end
			local nomInvite = i.Parent.Name .. " " .. i.ActionText
			m.avantDeplacement(j)
			j.Character:PivotTo(CFrame.new(i.Parent.CFrame.Position + Vector3.new(3, 0, 0)))
			m:signal(i, "Triggered"):Fire(j)
			if hasard(3) == 1 then -- double appui
				m:signal(i, "Triggered"):Fire(j)
			end
			return nomInvite
		end
		G.actionner2 = G.actionner
		function G.monter(j)
			for _ = 1, hasard(3) do
				m:signal(p.remote, "OnServerEvent"):Fire(j, "monter")
			end
		end
		function G.planer(j)
			m:signal(p.remote, "OnServerEvent"):Fire(j, "planer", hasard(3) > 1)
		end
		function G.voyager(j)
			local l = R.def.lieux[hasard(#R.def.lieux)]
			local avant = j.Character.HumanoidRootPart.CFrame.Position
			m:signal(p.remote, "OnServerEvent"):Fire(j, "voyager", l.cle)
			if (j.Character.HumanoidRootPart.CFrame.Position - avant).Magnitude > 60 then
				assert(not j.Character:FindFirstChild("Accroche_barque"), "barque emmenée à terre par le voyage")
			end
			return l.cle
		end
		function G.debarquer(j)
			m:signal(p.remote, "OnServerEvent"):Fire(j, "debarquer")
		end
		function G.marcher(j)
			local l = R.def.lieux[hasard(#R.def.lieux)]
			local x, z = l.x + hasard(80) - 40, l.z + hasard(80) - 40
			p.poser(j, CFrame.new(x, R.hauteur(x, z) + 3, z))
			return l.cle
		end
		function G.nager(j)
			for _ = 1, 40 do
				local x, z = hasard(R.demi * 2) - R.demi, hasard(R.demi * 2) - R.demi
				local eau = R.niveauEau(x, z)
				if eau and R.hauteur(x, z) < eau - 4 then
					p.poser(j, CFrame.new(x, eau, z))
					return
				end
			end
		end
		function G.mourir(j)
			local h = j.Character:FindFirstChildOfClass("Humanoid")
			h.Health = 0
			m:signal(h, "Died"):Fire()
			m:avancer(0.3)
			m:signal(p.remote, "OnServerEvent"):Fire(j, "monter") -- on insiste, même mort
			m:signal(p.remote, "OnServerEvent"):Fire(j, "planer", true)
			m:avancer(7)
			if j.Character:FindFirstChildOfClass("Humanoid").Health <= 0 then
				m:reapparaitre(j)
			end
			m:avancer(1)
		end
		function G.argent(j)
			p.donner(j, 10 ^ hasard(5))
		end
		function G.attendre()
			m:avancer(hasard(8))
		end
		function G.revenir(j)
			if hasard(3) > 1 then
				return
			end
			local k = table.find(robots, j)
			m:retirerJoueur(j)
			m:avancer(1.5)
			robots[k] = p.arrive(j.Name, j.UserId, j.LocaleId)
			m:avancer(3)
		end
		local noms = {}
		for g in G do
			table.insert(noms, g)
		end
		table.sort(noms)

		local function sain(j)
			local c = j.Character
			assert(c and c.Parent, "plus de personnage")
			local compte = {}
			for _, o in c:GetChildren() do
				if string.find(o.Name, "^Accroche_") then
					compte[o.Name] = (compte[o.Name] or 0) + 1
					assert(compte[o.Name] == 1, `{o.Name} accroché deux fois`)
				end
			end
			for a in compte do
				faits[a] = (faits[a] or 0) + 1
			end
			local sur = c:GetAttribute("Monture")
			local barque, aile = compte.Accroche_barque, compte.Accroche_planeur
			local bete = nil
			for a in compte do
				if
					string.find(a, "^Accroche_selle")
					or a == "Accroche_cheval"
					or string.find(a, "^Accroche_voiture")
				then
					assert(not bete, `{a} et {bete} ensemble`)
					bete = a
				end
			end
			assert(not (bete and barque), "monté ET en barque")
			assert(not (bete and aile), "monté ET sous l'aile")
			assert(not (barque and aile), "en barque ET sous l'aile")
			assert((sur ~= nil) == ((bete or barque) ~= nil), `Monture = {sur}, porté par {bete or barque}`)
			p.libre(j)
			local h, r = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
			assert(h.WalkSpeed == h.WalkSpeed and h.WalkSpeed >= 0 and h.WalkSpeed < 400, `vitesse {h.WalkSpeed}`)
			local q = r.CFrame.Position
			assert(q.X == q.X and q.Y == q.Y and q.Magnitude < 1e5, `position {q}`)
			local v = j.leaderstats:GetChildren()[1].Value
			assert(v == v and v >= 0 and v == math.floor(v), `argent {v}`)
		end

		for k = 1, NB_GESTES do
			local j = robots[hasard(#robots)]
			local g = noms[hasard(#noms)]
			local ok, detail = pcall(G[g], j)
			table.insert(journal, `{k}. {j.Name} {g} {detail or ""}`)
			local ok2, message = true, nil
			if ok then
				m:avancer(0.4)
				ok2, message = pcall(function()
					for _, x in robots do
						sain(x)
					end
					p.sansErreur()
				end)
			end
			if not ok or not ok2 then
				error(
					`{message or detail}\n  derniers gestes : {table.concat(journal, " | ", math.max(1, #journal - 7))}`
				)
			end
		end
		-- à la fin, chacun peut de nouveau marcher : personne ne reste figé
		m:avancer(45)
		for _, j in robots do
			m:signal(p.remote, "OnServerEvent"):Fire(j, "debarquer")
			m:avancer(12)
			sain(j)
			t.vrai(vitesse(j) > 0)
		end
		p.sansErreur()
		if process.env.GESTES then -- ce que les robots ont vraiment vécu
			local vus = {}
			for a, n in faits do
				table.insert(vus, `{a}={n}`)
			end
			table.sort(vus)
			print(`  {nom} : {table.concat(vus, " ")}`)
		end
	end
end

-- Serveur ouvert longtemps : des joueurs vont et viennent, la mémoire ne grossit pas.
local function longue(nom)
	return function(_)
		local p = partie(nom)
		local id = 0
		local function cycle(n)
			for _ = 1, n do
				id += 1
				local j = p.m:ajouterJoueur("J" .. id, id)
				p.m:avancer(6)
				p.demander(j, "monter")
				p.demander(j, "planer", true)
				p.m:avancer(6)
				p.m:retirerJoueur(j)
				p.m:avancer(1)
				table.clear(p.m.evenementsClient) -- journal du simulateur, pas du jeu
			end
		end
		-- seulement le monde partagé : le décor propre à chaque écran part avec le joueur dans Roblox,
		-- mais reste ici, où tous les écrans partagent le même Workspace
		local function objets()
			return #p.monde:GetDescendants()
		end
		cycle(4)
		local avant = objets()
		cycle(16)
		local apres = objets()
		assert(apres <= avant * 1.03 + 60, `objets : {avant} → {apres} après 16 visites`)
		p.sansErreur()
	end
end

-- Chaque fenêtre, du petit téléphone à l'ordinateur : rien ne se chevauche, tout se lit. Tous les
-- articles de la boutique sont en vente, comme sur une page Roblox complète.
local function ecrans(nom, langue)
	return function(_)
		local p = partie(nom, nil, { boutique = boutique.fictifs(nom) })
		local a = p.arrive("Lina", 1, langue)
		p.m:avancer(8)
		local fautes = {}
		visite(p.m, p.game, a, function(titre)
			for _, appareil in miseEnPage.APPAREILS do
				p.m:ecran(appareil.l, appareil.h)
				p.m:avancer(0.2)
				local boites = miseEnPage.calculer(a.PlayerGui, appareil.l, appareil.h)
				assert(#boites > 2, `{titre} : écran vide`)
				for _, x in miseEnPage.problemes(boites, appareil.l, appareil.h, miseEnPage.zones(appareil)) do
					table.insert(fautes, `{appareil.nom}, {titre} : {x}`)
				end
			end
		end)
		if #fautes > 0 then
			error(`{#fautes} défaut(s) d'écran\n` .. table.concat(fautes, "\n", 1, math.min(12, #fautes)))
		end
		p.sansErreur()
	end
end

-- Messages absurdes, arrivées en rafale, morts au pire moment, système en panne : le monde tient.
local ABSURDES = {
	0,
	-1,
	1,
	2,
	3,
	1e9,
	0 / 0,
	math.huge,
	-math.huge,
	1.5,
	"",
	"a",
	"depart",
	"maison",
	string.rep("x", 5000),
	true,
	false,
	{},
	{ cle = "sons", valeur = 1 },
	{ cle = {}, valeur = {} },
	{ cle = "finesse", valeur = 0 / 0 },
	{ 1, 2, 3 },
	Vector3.new(0 / 0, 0, 0),
	Vector3.new(1e9, 0, 0),
}
local ACTIONS = nil
local function actions() -- toutes les demandes que le code du jeu sait traiter
	if not ACTIONS then
		local vues = {}
		for _, dossier in { "mondes/moteur/", "mondes/moteur/Modes/", "mondes/moteur/Systemes/" } do
			for _, f in fs.readDir(dossier) do
				if string.find(f, "%.luau$") then
					local source = fs.readFile(dossier .. f)
					for _, motif in { 'FireServer%("([%w_]+)"', 'action == "([%w_]+)"' } do
						for nom in string.gmatch(source, motif) do
							vues[nom] = true
						end
					end
				end
			end
		end
		ACTIONS = {}
		for nom in vues do
			table.insert(ACTIONS, nom)
		end
		table.sort(ACTIONS)
	end
	return ACTIONS
end

local function robuste(nom)
	return function(t)
		local p = partie(nom)
		local m = p.m
		-- rafale d'arrivées et de départs pendant que le monde se crée
		local joueurs = {}
		for k = 1, 8 do
			joueurs[k] = m:ajouterJoueur("J" .. k, k, if k % 2 == 0 then "en-us" else "fr-fr")
			if k % 3 == 0 then
				m:retirerJoueur(joueurs[k])
				joueurs[k] = m:ajouterJoueur("J" .. k, k)
			end
		end
		m:avancer(6)
		p.sansErreur()
		local signal = m:signal(p.remote, "OnServerEvent")
		local alea = 7
		local function hasard(n)
			alea = (alea * 1103515245 + 12345) % 2147483648
			return alea // 65536 % n + 1
		end
		local function bombarder(tours)
			for _ = 1, tours do
				for _, action in actions() do
					for _, v in ABSURDES do
						signal:Fire(joueurs[hasard(8)], action, v, ABSURDES[hasard(#ABSURDES)])
					end
					m:avancer(0.25)
				end
			end
		end
		local function objets()
			return #p.game:GetService("Workspace"):GetDescendants()
		end
		bombarder(1)
		local avant = objets()
		-- mourir au milieu de tout cela, plusieurs fois
		for k = 1, 8 do
			if joueurs[k].Character and joueurs[k].Character:FindFirstChildOfClass("Humanoid") then
				m:reapparaitre(joueurs[k])
			end
		end
		bombarder(3)
		p.sansErreur()
		-- la mémoire ne grossit pas : quelques objets de décor vont et viennent, pas davantage
		local apres = objets()
		assert(apres < avant * 1.12 + 400, `objets : {avant} → {apres}`)
		for k = 1, 8 do
			local v = joueurs[k].leaderstats:GetChildren()[1].Value
			assert(v == v and v >= 0 and v < 1e9 and v == math.floor(v), `argent absurde : {v}`)
			assert(joueurs[k].Character and joueurs[k].Character.Humanoid.WalkSpeed < 400, "vitesse absurde")
		end
		-- un système en panne : les autres et la boucle du monde continuent
		local Systemes = p.game:GetService("ServerScriptService").Monde.Systemes
		local premier, dernier = m:requerir(Systemes.Amis), m:requerir(Systemes.Voyage)
		local ancien, suivant, tours = premier.pas, dernier.pas, 0
		m:requerir(Systemes.Mesures).proprietaire = function(j)
			return j == joueurs[2]
		end
		premier.pas = function()
			error("panne volontaire")
		end
		dernier.pas = function(...)
			tours += 1
			if suivant then
				suivant(...)
			end
		end
		m:avancer(5)
		t.vrai(tours >= 10)
		t.vrai(#m.erreurs >= 1 and #m.erreurs <= 3)
		premier.pas, dernier.pas = ancien, suivant
		-- le propriétaire du jeu le voit dans son carnet, personne d'autre
		t.egal(p.etat(joueurs[2]).pannes[1].ou, "Amis.pas")
		t.egal(p.etat(joueurs[1]).pannes, nil)
	end
end

--------------------------------------------------------------------------------
-- Créatures en peau lisse (moteur/Chair, moteur/Betes.client)
--------------------------------------------------------------------------------

local function volume(m)
	local v, p = 0, m.p
	for k = 1, #m.t, 3 do
		local a, b, c = m.t[k] * 3, m.t[k + 1] * 3, m.t[k + 2] * 3
		v += p[a - 2] * (p[b - 1] * p[c] - p[b] * p[c - 1]) - p[a - 1] * (p[b - 2] * p[c] - p[b] * p[c - 2]) + p[a] * (p[b - 2] * p[c - 1] - p[b - 1] * p[c - 2])
	end
	return v / 6
end

-- Ces genres nagent ou volent : leur zéro n'est pas le sol.
local SANS_PIEDS = {
	poisson = true,
	oiseau = true,
	pieuvre = true,
	loch = true,
	serpent = true,
	baleine = true,
	pilier = true,
}
-- Ces objets se portent, flottent ou penchent.
local SUSPENDUS = {
	facade = true,
	applique = true,
	planeur = true,
	chapeau = true,
	cape = true,
	casier = true,
	epave = true,
	avion = true,
	-- posés sur un mur ou sur une charpente
	ecailles = true,
	rosace = true,
	couverture = true,
}

-- Le plan écrit sur un modèle donne une peau saine : de près, sur téléphone, et de loin.
local function peauSaine(t, m)
	local texte = m:GetAttribute("Chair")
	local Chair = monde.Chair
	t.vrai(m:HasTag("Chair") and m.PrimaryPart ~= nil and m:GetAttribute("Repere") ~= nil)
	local plan = Chair.lire(texte)
	t.egal(Chair.ecrire(plan), texte) -- le plan voyage sans se déformer
	local haut = -math.huge
	local de_pres, taille = nil, nil
	for _, fin in { 1, 0.6, 0.35 } do
		local total, bas = 0, math.huge
		local etendue = { 0, 0, 0 }
		for _, q in Chair.creature(plan, fin) do
			t.egal(#q.p, q.nb * 3)
			t.egal(#q.n, q.nb * 3)
			t.egal(#q.c, q.nb * 3)
			t.vrai(q.nb <= 60000 and #q.t / 3 <= 20000) -- limites de Roblox
			if volume(q) <= 0 then -- faces vers l'extérieur : sinon la peau est invisible
				error(`{m.Name} : {q.nom} est retourné`)
			end
			for _, i in q.t do
				t.vrai(i >= 1 and i <= q.nb and i % 1 == 0)
			end
			for k = 1, #q.p, 3 do
				local x, y, z = q.p[k], q.p[k + 1], q.p[k + 2]
				t.vrai(x == x and y == y and z == z)
				bas, haut = math.min(bas, y), math.max(haut, y)
				for axe, v in { x, y, z } do
					etendue[axe] = math.max(etendue[axe], math.abs(v))
				end
				local n = q.n[k] ^ 2 + q.n[k + 1] ^ 2 + q.n[k + 2] ^ 2
				t.vrai(math.abs(n - 1) < 0.02)
			end
			for _, c in q.c do
				t.vrai(c >= 0 and c <= 1)
			end
			for _, allure in { 0, 1 } do
				for instant = 0, 12 do
					for _, angle in { Chair.pose(q.nom, q.phase, instant * 1.7, instant * 0.6, allure, 0.5, plan) } do
						t.vrai(angle == angle and math.abs(angle) < (if q.nom == "roue" then 3.15 else 2.2))
					end
				end
			end
			if q.lueur then -- yeux, flammes : une couleur, sur du blanc à peine ombré pour ne pas l'éteindre
				t.egal(#q.lueur, 3)
				for _, c in q.c do
					t.vrai(c > 0.6)
				end
			end
			total += #q.t / 3
		end
		if fin == 0.35 then -- vue de loin : bien plus légère, même silhouette
			if (total > de_pres * 0.75 + 60 and math.max(table.unpack(taille)) > 2) or total < 90 or total > 6000 then
				error(`{m.Name} ({plan.g}) de loin : {total} triangles pour {de_pres} de près`)
			end
			for axe = 1, 3 do
				local r = etendue[axe] / math.max(0.4, taille[axe])
				if r < 0.6 or r > 1.4 then
					error(`{m.Name} ({plan.g}) de loin : silhouette × {r} sur l'axe {axe}`)
				end
			end
			continue
		end
		if fin == 1 then
			de_pres, taille = total, etendue
		end
		if total > 16000 or total < (if Chair.CHOSES[plan.g] then 200 else 300) then
			error(`{m.Name} : {total} triangles`)
		end
		if Chair.CHOSES[plan.g] then -- objet : rien ne flotte, sauf ce qui se porte ou flotte vraiment
			local enfoui = if plan.g == "menhir" or plan.g == "filon" then -1.8 else -0.95
			if not SUSPENDUS[plan.g] and (bas > 0.3 or bas < enfoui) then
				error(`{m.Name} ({plan.g}) : base à {bas} du sol`)
			end
		elseif not SANS_PIEDS[plan.g] and math.abs(bas) > 0.45 then
			error(`{m.Name} : pieds à {bas} du sol`)
		end
	end
	return plan, haut
end

local function creatures(nom)
	return function(t)
		local game = assembler.place(nom)
		local vus, nombre = {}, 0
		for _, m in game:GetDescendants() do
			local texte = m:IsA("Model") and m:GetAttribute("Chair")
			if texte and not vus[texte] then
				vus[texte] = true
				nombre += 1
				peauSaine(t, m)
			end
		end
		t.vrai(nombre >= 8)
	end
end

-- Articulations : chaque membre tient au précédent, dans toutes les attitudes ; et pas de jumeaux
local GESTES = { "salut", "parle", "broute", "assis", "cri", "picore", "leve" }
-- Une créature : ses membres connus, et de combien chacun bouge en marchant.
local function articulee(t, m, plan)
	local Chair = monde.Chair
	local connus, bouge = {}, {}
	for _, q in Chair.creature(plan, 1) do
		local tronc = connus[q.parent]
		assert(tronc or not q.parent, `{m.Name} : {q.nom} avant {q.parent}`)
		if tronc and not q.lueur then -- l'articulation est dans la chair de son parent, ou tout contre
			local d = math.huge
			for k = 1, #tronc.p, 3 do
				d = math.min(
					d,
					(tronc.p[k] - q.pivot[1]) ^ 2
						+ (tronc.p[k + 1] - q.pivot[2]) ^ 2
						+ (tronc.p[k + 2] - q.pivot[3]) ^ 2
				)
			end
			local haut, bas = 0, 0 -- `bas` : ce qu'un monstre marin a sous l'eau
			for k = 2, #tronc.p, 3 do
				haut, bas = math.max(haut, tronc.p[k]), math.min(bas, tronc.p[k])
			end
			assert(math.sqrt(d) < (haut - bas) * 0.22, `{m.Name} : {q.nom} décroché de {q.parent} ({math.sqrt(d)})`)
		end
		connus[q.nom] = q
		for _, geste in GESTES do
			if (geste == "broute" or geste == "assis") and plan.g ~= "quadrupede" and plan.g ~= "lapin" then
				continue -- réservé aux bêtes à quatre pattes (Betes.client)
			end
			if geste == "broute" and plan.g == "lapin" then
				continue
			end
			for instant = 0, 8 do
				local x, y, z, h = Chair.pose(q.nom, q.phase, instant * 1.3, 0, 0, 0.4, plan, { [geste] = 1 })
				assert(
					math.abs(x) < 2.6 and math.abs(y) < 1.6 and math.abs(z) < 2.6,
					`{m.Name} : {q.nom} se tord ({geste})`
				)
				t.vrai(h == h and math.abs(h or 0) < 6)
			end
		end
		for pas = 0, 6 do
			bouge[q.nom] = math.max(bouge[q.nom] or 0, math.abs((Chair.pose(q.nom, q.phase, 1, pas, 0.6, 0, plan))))
		end
	end
	return connus, bouge
end

local function articulations(nom)
	return function(t)
		local game = assembler.place(nom)
		local Chair, vus, genres = monde.Chair, {}, {}
		for _, m in game:GetDescendants() do
			local texte = m:IsA("Model") and m:GetAttribute("Chair")
			if not texte or vus[texte] then
				continue
			end
			vus[texte] = true
			local plan = Chair.lire(texte)
			if Chair.CHOSES[plan.g] then
				continue
			end
			local connus, bouge = articulee(t, m, plan)
			genres[plan.g] = true
			if plan.g == "humain" then -- coudes et genoux plient, les yeux se ferment
				t.vrai(bouge.molletG > 0.3 and bouge.molletD > 0.3)
				t.vrai(plan.poseBras ~= nil or bouge.avantG > 0.3)
				t.vrai(connus.paupieres ~= nil)
			elseif plan.g == "quadrupede" then
				t.vrai(connus.cou and connus.machoire and bouge.jarretPG > 0.2 and bouge.canonAD > 0.2)
			elseif plan.g == "dino" then
				t.vrai(connus.machoire ~= nil and bouge.jarretPG > 0.2)
			end
		end
		t.vrai(genres.humain and genres.quadrupede and genres.oiseau)
		local ferme = 0
		for k = 0, 400 do -- un clignement est bref : fermés moins d'un dixième du temps
			ferme += if Chair.pose("paupieres", 0, k * 0.05, 0, 0, 0, { g = "humain" }) < -0.4 then 1 else 0
		end
		t.vrai(ferme > 3 and ferme < 40)

		local gens = {}
		for _, d in
			{
				game:GetService("Workspace").Monde:FindFirstChild("Habitants"),
				game:GetService("ReplicatedStorage"):FindFirstChild("Passants"),
			}
		do
			for _, m in d:GetChildren() do
				local texte = m:GetAttribute("Chair")
				if texte then
					local q = Chair.lire(texte)
					local allure = table.concat({
						tostring(q.coiffure),
						tostring(q.tenue),
						table.concat(q.haut, "-"),
						table.concat(q.peau, "-"),
						tostring(q.enfant),
					}, "/")
					assert(not gens[allure], `{m.Name} et {gens[allure]} sont jumeaux`)
					gens[allure] = m.Name
				end
			end
		end
	end
end

-- Toute la ménagerie de la fabrique, même celle qu'aucun monde n'utilise encore : un monde composé
-- cette nuit ne doit pas découvrir une créature cassée.
local SANS_PAUPIERES =
	{ oeuf = true, pieuvre = true, loup = true, renarde = true, lion = true, veilleur = true, pilier = true }
local function menagerie(t)
	local reserve = Instance.new("Folder")
	batir.dans(reserve)
	local o = CFrame.new(12, 7, -30) * CFrame.Angles(0, 0.7, 0)
	local modeles = {}
	for _, nom in Creatures.NOMS do
		for _, k in { 1.4, 0.34 } do
			local m = Creatures.batir(
				nom,
				o,
				k,
				{ 90, 120, 160 },
				{ 240, 190, 80 },
				reserve,
				{ petit = if k < 1 then 1 else nil }
			)
			m.Name = nom
			table.insert(modeles, { m, k })
		end
	end
	for _, nom in Creatures.RODEURS do
		local m = Creatures.rodeur(nom, o, reserve)
		m.Name = nom
		table.insert(modeles, { m, 1.18 })
	end
	for _, genre in Monstres.GENRES do
		table.insert(modeles, { Monstres.poser("monstre " .. genre, o, { genre = genre }), 1 })
	end
	for motif = 0, 3 do -- 0 : œuf moucheté, sans dessin
		local m = batir.oeuf(o, 1.5, { 90, 120, 160 }, { 240, 190, 80 }, if motif > 0 then motif else nil)
		m.Name = "oeuf " .. motif
		table.insert(modeles, { m, 1.5 })
	end
	t.vrai(#modeles >= 8 * 2 + 4 + 5 + 4)
	for _, q in modeles do
		local m, k = q[1], q[2]
		local plan, haut = peauSaine(t, m)
		local connus = articulee(t, m, plan)
		t.vrai(connus.paupieres ~= nil or SANS_PAUPIERES[plan.g] ~= nil)
		haut *= m:GetAttribute("Echelle") or 1
		-- peau et pièces simples ont la même taille : le joueur ne voit pas la créature changer
		local simple = 0
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				t.egal(p:GetAttribute("Chair"), true) -- rien ne dépasse de la peau
				local c, s = o:ToObjectSpace(p.CFrame), p.Size
				local _, _, _, _, _, _, a, b, d = c:GetComponents()
				simple = math.max(simple, c.Y + (math.abs(a) * s.X + math.abs(b) * s.Y + math.abs(d) * s.Z) / 2)
			end
		end
		if plan.g ~= "dino" and math.abs(haut / simple - 1) > 0.25 then
			error(`{m.Name} (échelle {k}) : peau haute de {haut}, pièces de {simple}`)
		end
		if k < 1 or plan.g == "dino" then
			continue
		end
		-- un modèle doré reste une peau saine (compagnons légendaires)
		plan.robe = "dore"
		for _, membre in monde.Chair.creature(plan, 0.6) do
			t.vrai(volume(membre) > 0)
		end
	end
end

-- Passants : tous différents, ils marchent, s'arrêtent face à face pour discuter, puis repartent
local function passants(nom)
	return function()
		local p = partie(nom)
		p.vers(p.arrive("Lina", 1), "depart")
		local ws = p.game:GetService("Workspace")
		local places, causent, repartent, face = {}, {}, 0, 0
		local R = monde.relief(nom)
		for _ = 1, 150 do
			p.m:avancer(1)
			local gens = {}
			for _, m in ws:GetChildren() do
				if m:IsA("Model") and string.match(m.Name, "^passant%d") then
					assert(not gens[m.Name], `{m.Name} en double`)
					gens[m.Name] = m
				end
			end
			for cle, m in gens do
				local ici = m.PrimaryPart.CFrame
				if not places[cle] then -- vu dans le vrai Roblox : une habitante apparue sur un toit
					local sol = R.hauteur(ici.Position.X, ici.Position.Z)
					assert(ici.Position.Y - sol < 8, `{m.Name} marche {ici.Position.Y - sol} studs au-dessus du sol`)
				end
				places[cle] = places[cle] or ici.Position
				if m:GetAttribute("Parle") then
					causent[cle] = true
					for autre, n in gens do
						local vers = n.PrimaryPart.CFrame.Position - ici.Position
						if autre ~= cle and n:GetAttribute("Parle") and vers.Magnitude < 10 then
							face += if vers.Unit:Dot(ici.LookVector) > 0.8 then 1 else 0
						end
					end
				elseif causent[cle] then
					causent[cle] = nil
					repartent += 1
				end
			end
		end
		p.sansErreur()
		local nombre = 0
		for _ in places do
			nombre += 1
		end
		assert(nombre >= 5, `{nombre} passants seulement`)
		assert(repartent >= 2 and face >= 2, `{repartent} conversations finies, {face} face à face`)
	end
end

local function peaux(nom)
	return function(t)
		local p = partie(nom, nil, { modeles3d = true })
		p.monde:SetAttribute("CoteTextures", 32)
		p.arrive("Lina", 1)
		local ws = p.game:GetService("Workspace")
		-- un renard du jeu, posé devant la caméra puis déplacé
		local c = p.game:GetService("ReplicatedStorage").Compagnons.renard:Clone()
		local ici = CFrame.new(ws.CurrentCamera.CFrame.Position)
		c.PrimaryPart.CFrame = ici * CFrame.new(6, 0, 0)
		c.Parent = ws
		p.m:avancer(8)
		p.sansErreur()
		t.egal(p.monde:GetAttribute("Creatures"), "3d")
		local soudures, cachees = {}, 0
		for _, d in c:GetDescendants() do
			if d.Name == "Peau" then
				t.vrai(d.ClassName == "MeshPart" and not d.Anchored and d.Massless and not d.CanCollide)
				table.insert(soudures, d:FindFirstChildOfClass("Weld"))
				t.vrai(d:FindFirstChildOfClass("Weld").Part0 == c.PrimaryPart)
			elseif d:IsA("BasePart") and d:GetAttribute("Chair") then
				t.egal(d.Transparency, 1)
				cachees += 1
			end
		end
		t.vrai(#soudures >= 6 and cachees >= 6)
		-- les pattes bougent quand il avance
		local avant = {}
		for k, w in soudures do
			avant[k] = w.C0
		end
		local bouge, nombre = {}, 0
		for k = 1, 10 do
			c.PrimaryPart.CFrame = ici * CFrame.new(6, 0, -k * 0.7)
			p.m:avancer(0.05)
			for i, w in soudures do -- à chaque pas : au dernier, une patte peut être revenue à son départ
				if not bouge[i] and (w.C0.LookVector - avant[i].LookVector).Magnitude > 0.02 then
					bouge[i] = true
					nombre += 1
				end
			end
		end
		t.vrai(nombre >= 4)
		-- changer de robe refait la peau, sans laisser l'ancienne
		local premiere = c:FindFirstChild("Peau")
		c:SetAttribute("Robe", "dore")
		p.m:avancer(3)
		p.sansErreur()
		local restantes = 0
		for _, d in c:GetChildren() do
			restantes += if d.Name == "Peau" then 1 else 0
		end
		t.egal(restantes, #soudures)
		t.vrai(premiere.Parent == nil)
		-- appareil qui refuse : les pièces simples restent visibles, sans erreur
		local q = partie(nom)
		q.arrive("Lina", 1)
		local d = q.game:GetService("ReplicatedStorage").Compagnons.renard:Clone()
		d.PrimaryPart.CFrame = ici * CFrame.new(6, 0, 0)
		d.Parent = q.game:GetService("Workspace")
		q.m:avancer(3)
		q.sansErreur()
		t.egal(q.monde:GetAttribute("Creatures"), "simples")
		t.vrai(d.PrimaryPart.Transparency < 1 and d:FindFirstChild("Peau") == nil)
	end
end

-- Objets du décor et objets qui roulent (moteur/Objets)
local function objets(nom)
	return function(t)
		local p = partie(nom, nil, { modeles3d = true })
		p.monde:SetAttribute("CoteTextures", 32)
		p.arrive("Lina", 1)
		local ws = p.game:GetService("Workspace")
		local ici = CFrame.new(ws.CurrentCamera.CFrame.Position)
		local modele, genres, nombre = nil, {}, 0
		for _, m in p.monde:GetDescendants() do
			if m:IsA("Model") and m:GetAttribute("Pose") then
				local g = string.match(m:GetAttribute("Chair"), "g=(%w+)")
				local seul = true -- un objet simple : sans autre modèle habillé à l'intérieur
				for _, d in m:GetDescendants() do
					seul = seul and not d:GetAttribute("Pose")
				end
				modele = modele or if seul then m else nil
				nombre += if genres[g] then 0 else 1
				genres[g] = true
				t.vrai(m.PrimaryPart.Anchored)
				t.egal(m.ModelStreamingMode.Name, "Atomic")
			end
		end
		assert(nombre >= 4, `seulement {nombre} sortes d'objets`)
		-- agrandis à la demande : ce qu'on voit a la taille de ce qu'on touche
		local vus = {}
		for _, m in p.game:GetDescendants() do
			local g = m:IsA("Model") and m:GetAttribute("Echelle") and string.match(m:GetAttribute("Chair"), "g=(%w+)")
			if g and (vus[g] or 0) < 6 and not m:FindFirstChild("Peau") then
				vus[g] = (vus[g] or 0) + 1
				local vu, touche = { 0, 0 }, { 0, 0 } -- étendue à plat et en hauteur, depuis le centre
				local repere = m.PrimaryPart.CFrame
					* CFrame.new(m:GetAttribute("Repere").Position * m:GetAttribute("Echelle"))
				local function noter(r, q)
					local d = q - repere.Position
					r[1] = math.max(r[1], math.sqrt(d.X * d.X + d.Z * d.Z))
					r[2] = math.max(r[2], d.Y)
				end
				for _, q in peauxApercu.liste(m) do
					for k = 1, #q.p, 3 do
						noter(vu, Vector3.new(q.p[k], q.p[k + 1], q.p[k + 2]))
					end
				end
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						for coin = 0, 7 do
							local x, y, z = coin % 2 - 0.5, coin // 2 % 2 - 0.5, coin // 4 - 0.5
							noter(touche, (d.CFrame * CFrame.new(d.Size * Vector3.new(x, y, z))).Position)
						end
					end
				end
				for k = 1, 2 do
					local r = vu[k] / touche[k]
					assert(r > 0.55 and r < 1.7, `{m:GetFullName()} : {vu[k]} vu pour {touche[k]} touché`)
				end
			end
		end
		local function copier() -- sans la peau, si le client l'a déjà posée sur l'original
			local c = modele:Clone()
			for _, d in c:GetDescendants() do
				if d.Name == "Peau" then
					d:Destroy()
				end
			end
			return c
		end
		local pose = copier()
		pose.PrimaryPart.CFrame = ici * CFrame.new(8, 0, 0)
		pose.Parent = ws
		-- et le même, porté par quelque chose qui bouge
		local mobile = copier()
		mobile:SetAttribute("Pose", nil)
		mobile.PrimaryPart.Anchored = false
		mobile.PrimaryPart.CFrame = ici * CFrame.new(-8, 0, 0)
		mobile.Parent = ws
		local auto = Instance.new("Model")
		local chassis = Instance.new("Part")
		chassis.CFrame, chassis.Anchored = ici * CFrame.new(0, 0, 9), true
		chassis:SetAttribute("Chair", true)
		chassis.Parent = auto
		auto.PrimaryPart = chassis
		auto:SetAttribute("Chair", monde.Chair.ecrire({ g = "voiture", couleur = { 200, 60, 50 } }))
		auto:SetAttribute("Repere", CFrame.new())
		auto:AddTag("Chair")
		auto.Parent = ws
		p.m:avancer(8)
		p.sansErreur()
		local function peau(m)
			local liste = {}
			for _, d in m:GetDescendants() do
				if d.Name == "Peau" then
					table.insert(liste, d)
				elseif d:IsA("BasePart") and d:GetAttribute("Chair") then
					t.egal(d.Transparency, 1)
				end
			end
			assert(#liste >= 1, `{m.Name} : pas habillé`)
			return liste
		end
		for _, d in peau(pose) do -- posé : ancré, sans soudure à calculer
			t.vrai(d.Anchored and d:FindFirstChildOfClass("Weld") == nil)
		end
		for _, d in peau(mobile) do
			t.vrai(not d.Anchored and d:FindFirstChildOfClass("Weld").Part0 == mobile.PrimaryPart)
		end
		-- les roues tournent quand la voiture avance, la carrosserie non
		local membres = peau(auto)
		local avant, plus = {}, {}
		for k, d in membres do
			avant[k] = d:FindFirstChildOfClass("Weld").C0
		end
		for n = 1, 8 do
			chassis.CFrame = ici * CFrame.new(0, 0, 9 - n * 0.5)
			p.m:avancer(0.05)
			for k, d in membres do
				local c = d:FindFirstChildOfClass("Weld").C0
				plus[k] = math.max(plus[k] or 0, (c.LookVector - avant[k].LookVector).Magnitude)
			end
		end
		local tournent = 0
		for _, ecart in plus do
			tournent += if ecart > 0.1 then 1 else 0
		end
		assert(tournent == 4, `{tournent} roues tournent`)
	end
end

-- Deux versions selon la distance, et les pièces simples hors de portée
local function eloignement(nom)
	return function(t)
		local p = partie(nom, nil, { modeles3d = true })
		p.monde:SetAttribute("CoteTextures", 32)
		p.arrive("Lina", 1)
		local ws = p.game:GetService("Workspace")
		local c = p.game:GetService("ReplicatedStorage").Compagnons.renard:Clone()
		local simples = {}
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Chair") then
				simples[d] = d.Transparency
			end
		end
		c.Parent = ws
		local function a(distance)
			c.PrimaryPart.CFrame = CFrame.new(ws.CurrentCamera.CFrame.Position) * CFrame.new(distance, 0, 0)
			p.m:avancer(6)
			p.sansErreur()
			local peau = 0
			for _, d in c:GetDescendants() do
				peau += if d.Name == "Peau" then 1 else 0
			end
			for d, avant in simples do
				t.egal(d.Transparency, if peau > 0 then 1 else avant)
			end
			return c:GetAttribute("Detail"), peau
		end
		-- finesse « Équilibrée », celle du départ : limites à 63 et 231 studs
		local detail, pres = a(10)
		t.egal(detail, 1)
		t.vrai(pres >= 6)
		t.egal((a(70)), 1) -- un pas au-delà de la limite : on ne rechange pas pour si peu
		local loin
		detail, loin = a(120)
		t.egal(detail, 2)
		t.vrai(loin >= 1 and loin <= pres) -- l'ancienne peau est bien partie
		t.egal((a(66)), 2)
		t.egal((a(40)), 1)
		detail, loin = a(900)
		t.egal(detail, nil)
		t.egal(loin, 0)
		p.m:avancer(200) -- la sorte est oubliée, puis refaite à la demande
		detail, loin = a(10)
		t.egal(detail, 1)
		t.egal(loin, pres)
	end
end

-- On apparaît debout au sol, sans tente, étal ni lampadaire sur soi ; la nuit, autour du feu aussi
-- Voyager par la carte : à l'arrivée, aucun mur dans le dos du joueur, sinon la caméra se colle à sa tête.
local function arrivees(nom)
	return function(t)
		local game, R = assembler.place(nom)
		local m = game:GetService("Workspace").Monde
		local vues = 0
		for _, b in m.Balises:GetChildren() do
			local a = b:GetAttribute("Arrivee")
			local n = Depart.cameraBloquee(
				R,
				Depart.pieces(m, a.X, a.Z, 10),
				a.X,
				a.Y - 3.4,
				a.Z,
				R.lieux[string.sub(b.Name, #"Balise_" + 1)].genre == "ville"
			)
			assert(n <= 3, `{b.Name} : caméra bloquée dans {n} directions sur 24`)
			vues += 1
		end
		t.vrai(vues > 0)
	end
end

local function apparition(nom)
	return function(t)
		local game, R = assembler.place(nom)
		local m = game:GetService("Workspace").Monde
		local pieces = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p ~= m.Depart and (p.Transparency < 0.9 or p.CanCollide) then
				table.insert(pieces, p)
			end
		end
		local function degage(quoi, x, y, z, voulu)
			for _, p in pieces do
				local c, r = p.CFrame, p.Size / 2
				if (c.Position - Vector3.new(x, y, z)).Magnitude < r.Magnitude + 10 then
					for h = 1.3, 6.1, 0.6 do -- des genoux au-dessus de la tête
						local l = c:PointToObjectSpace(Vector3.new(x, y + h, z))
						local e = Vector3.new(
							math.max(0, math.abs(l.X) - r.X),
							math.max(0, math.abs(l.Y) - r.Y),
							math.max(0, math.abs(l.Z) - r.Z)
						)
						-- ce qui est sous les pieds est un sol
						assert(
							e.Magnitude > math.min(voulu, h - 0.6),
							`{quoi} : {p.Parent.Name} à {e.Magnitude} stud(s)`
						)
					end
				end
			end
		end
		local d = m.Depart.CFrame.Position
		local sol = if nom == "ville" then 14 else R.hauteur(d.X, d.Z)
		assert(math.abs(d.Y - 1 - sol) < 0.6, `départ à {d.Y - 1 - sol} du sol`)
		degage("départ", d.X, sol, d.Z, 3.5)
		-- première image du monde : rien de grand devant ; et des textes lisibles sur chaque panneau
		t.vrai(m:GetAttribute("PremiereVue") >= 9)
		local bases = m.Jeu:FindFirstChild("Enclos") or m.Jeu:FindFirstChild("Potagers")
		for _, base in if bases then bases:GetChildren() else {} do -- là où les joueurs apparaissent vraiment
			local ici = base:GetAttribute("Arrivee")
			assert(ici, `{base.Name} : aucune place dégagée devant`)
			local q = ici.Position
			degage(base.Name, q.X, q.Y - 4, q.Z, 2.5)
			assert(base:GetAttribute("PremiereVue") >= 14, `{base.Name} : première image bouchée`)
		end
		for _, x in m:GetDescendants() do
			if x:IsA("TextLabel") and x.TextScaled and x:FindFirstAncestorWhichIsA("SurfaceGui") then
				local toile = x:FindFirstAncestorWhichIsA("SurfaceGui")
				assert(
					x.TextWrapped and x.TextSize >= 16,
					`{toile.Parent.Name} : « {x.Text} » en taille {x.TextSize}`
				)
			end
		end
		if R.def.mode == "nuits" then
			local places = string.split(m.Depart:GetAttribute("Places"), ";")
			t.vrai(#places >= 8)
			for k, texte in places do
				local p = string.split(texte, ",")
				local x, z = tonumber(p[1]), tonumber(p[2])
				degage(`place {k}`, x, R.hauteur(x, z), z, 2.5)
			end
		end
	end
end

-- Coins de vie : posés, variés, sans gêner personne ; et la vue la plus chargée reste supportable
local PLAFOND_TRIANGLES = 175000
local function coins(nom)
	return function(t)
		local game, R = assembler.place(nom)
		local m = game:GetService("Workspace").Monde
		local places = m:FindFirstChild("Places")
		if nom ~= "ville" then
			local genres, nombre = {}, 0
			local depart = m.Depart.CFrame.Position
			for _, o in places:GetChildren() do
				t.vrai(o:IsA("Model") and o.PrimaryPart ~= nil)
				local q = o:GetAttribute("Repere")
				local pied = if q
					then (o.PrimaryPart.CFrame * q).Position
					else o:GetAttribute("Pied") or o.PrimaryPart.CFrame.Position
				if o.Name ~= "Bac" then
					nombre += if genres[o.Name] then 0 else 1
					genres[o.Name] = true
					local h = R.hauteur(pied.X, pied.Z)
					assert(math.abs(h - pied.Y) < 0.6, `{o.Name} : pied à {pied.Y - h} du sol`)
				end
				assert((pied - depart).Magnitude > 7, `{o.Name} : sur le point de départ`)
				for _, points in R.chemins do
					for _, c in ipairs(points) do
						local d = math.sqrt((c.x - pied.X) ^ 2 + (c.z - pied.Z) ^ 2)
						assert(d > (points.largeur or 7), `{o.Name} : au milieu d'un sentier`)
					end
				end
			end
			local assez = if R.def.mode == "nuits" then 4 else 10
			assert(nombre >= assez, `seulement {nombre} sortes d'objets sur les places`)
		end
		-- vue la plus chargée, finesse « Belle » (voir Betes.client : 90 et 330 studs)
		local Chair, poids, liste = monde.Chair, {}, {}
		local LOIN, GRANDS = Chair.LOIN, Chair.GRANDS
		for _, o in m:GetDescendants() do
			local c = o:IsA("Model") and o:GetAttribute("Chair")
			if c and o.PrimaryPart then
				if not poids[c] then
					poids[c] = {}
					for k, fin in { 1, 0.35 } do
						local n = 0
						for _, q in Chair.creature(Chair.lire(c), fin) do
							n += #q.t / 3
						end
						poids[c][k] = n
					end
				end
				table.insert(liste, { c = poids[c], g = string.match(c, "g=(%w+)"), p = o.PrimaryPart.CFrame.Position })
			end
		end
		local pire = 0
		for i = 1, #liste, 3 do
			local n = 0
			for _, b in liste do
				local d = (liste[i].p - b.p).Magnitude
				if d < math.max(330, LOIN[b.g] or 0) then
					n += b.c[if d > 90 * (GRANDS[b.g] or 1) then 2 else 1]
				end
			end
			pire = math.max(pire, n)
		end
		assert(pire < PLAFOND_TRIANGLES, `{pire} triangles d'objets dans une seule vue`)
	end
end

-- Un village : place pavée, terre et herbe entre les maisons
local function village(nom)
	return function(t)
		local game, R = assembler.place(nom)
		for _, l in R.def.lieux do
			if R.MAISONS[l.genre] or l.genre == "cabane" or l.genre == "phare" then
				-- l'herbe de Roblox passait à travers le plancher des porches (capture du 23/12/2026)
				local points, herbe = 0, 0
				for _, p in game:GetService("Workspace").Monde.Lieux[l.cle]:GetDescendants() do
					local plancher = p:IsA("BasePart")
						and p.Material.Name == "WoodPlanks"
						and p.Size.Y < 0.75
						and math.min(p.Size.X, p.Size.Z) > 4
						and p.CFrame.UpVector.Y > 0.99
						and p.CFrame.Position.Y - l.y < 3
					for k = 0, if plancher then 24 else -1 do
						local dx, dz = (k % 5) * 0.2 - 0.4, k // 5 * 0.2 - 0.4
						local q = (p.CFrame * roblox.CFrame.new(dx * p.Size.X, 0, dz * p.Size.Z)).Position
						local _, _, _, _, m = R.surface(q.X, q.Z)
						points += 1
						herbe += if m == "Grass" or m == "LeafyGrass" then 1 else 0
					end
				end
				assert(herbe <= points * 0.1, `{l.cle} : herbe sous {herbe} points de plancher sur {points}`)
			end
			if ({ village = true, bourg = true, port = true })[l.genre] then
				local vus = {}
				for k = 1, 400 do
					local d, a = math.sqrt(k / 400) * l.r * 0.7, k * 2.4
					local _, _, _, _, matiere = R.surface(l.x + math.cos(a) * d, l.z + math.sin(a) * d)
					if matiere then
						vus[matiere] = (vus[matiere] or 0) + 1
						if d < l.r * 0.28 then
							t.egal(matiere, "Cobblestone")
						end
					end
				end
				t.vrai((vus.Cobblestone or 0) > 60)
				t.vrai((vus[R.def.herbeVillage or "Grass"] or 0) > 25)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Défauts vus en se promenant à pied dans la visite
--------------------------------------------------------------------------------

-- Tout ce qui est dessiné en belle version, avec sa place : deux fabrications doivent se ressembler.
local function inventaire(game)
	local n = {}
	for _, o in game:GetService("Workspace").Monde:GetDescendants() do
		local c = o:IsA("Model") and o:GetAttribute("Chair")
		if c then
			local p = o.PrimaryPart.CFrame.Position
			table.insert(n, `{c} @ {math.round(p.X)},{math.round(p.Y)},{math.round(p.Z)}`)
		end
	end
	table.sort(n)
	return table.concat(n, "\n")
end

local function contraste(a, b)
	local function clarte(c)
		local s = 0
		for k, v in { c.R, c.G, c.B } do
			s += (if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4) * ({ 0.2126, 0.7152, 0.0722 })[k]
		end
		return s + 0.05
	end
	local x, y = clarte(a), clarte(b)
	return math.max(x, y) / math.min(x, y)
end

local function aPied(nom)
	return function(t)
		local game, R = assembler.place(nom)
		local place = game:GetService("Workspace").Monde
		-- chaque borne de lieu et chaque départ de course a sa belle version
		local bornes, departs = 0, 0
		for _, o in place:GetDescendants() do
			if o:IsA("Model") and string.find(o.Name, "^Balise_") then
				bornes += 1
				assert(o:FindFirstChild("Stele"), `{o.Name} : borne en blocs`)
				local c = o:FindFirstChild("Cristal")
				assert(c and c.Size.X < 0.8, `{o.Name} : le cristal dépasse de sa monture`)
			elseif o:IsA("Model") and string.find(o.Name, "^Course%d") then
				departs += 1
				assert(o:FindFirstChild("Depart"), `{o.Name} : départ en planches`)
				assert(o:FindFirstChild("Cloche"), `{o.Name} : cloche de départ absente`)
				assert(o.PrimaryPart and o.PrimaryPart.Parent == o, `{o.Name} : borne à toucher perdue`)
			end
		end
		t.egal(bornes, #R.def.lieux)
		t.vrai(departs >= 1)
		-- monuments : leur belle version, jamais un tas de cylindres
		local compte = {}
		for _, o in place:GetDescendants() do
			if o:IsA("Model") and o:GetAttribute("Chair") or o.Name == "LampeDeGuet" then
				compte[o.Name] = (compte[o.Name] or 0) + 1
			end
		end
		local ATTENDUS = {
			ruines = { Colonne = 13, Pierre = 11 },
			pierres = { Menhir = 9, Pierre = 3 },
			phare = if R.def.style.tour then { LampeDeGuet = 1 } else { Phare = 1 }, -- phare, ou tour de guet
			station = { Solaire = 4 },
			eglise = { Tombe = 9, Dragon = 2 },
			belvedere = { LongueVue = 1 },
		}
		for _, l in R.def.lieux do
			-- loin de la mer, une tour de guet remplace le phare
			local tour = l.genre == "phare" and R.def.style.tour
			for objet, nb in if tour then {} else ATTENDUS[l.genre] or {} do
				assert((compte[objet] or 0) >= nb, `{l.cle} : {compte[objet] or 0} {objet} sur {nb}`)
			end
		end
		if R.def.moulin then
			t.egal(compte.Moulin, 1)
		end
		-- ce qui est écrit se lit : l'encre tranche sur sa planche
		local ecrits = 0
		for _, g in place:GetDescendants() do
			if not (g:IsA("SurfaceGui") and g.Parent:IsA("BasePart")) then
				continue
			end
			for _, mot in g:GetChildren() do
				if mot:IsA("TextLabel") and mot.BackgroundTransparency == 1 then
					ecrits += 1
					local r = contraste(mot.TextColor3, g.Parent.Color)
					assert(r > 3, `{g.Parent:GetFullName()} : « {mot.Text} » illisible (contraste {r})`)
				end
			end
		end
		t.vrai(ecrits > 5)
		-- classement : une ardoise dans un cadre, avec un dos de bois
		local tableau = place:FindFirstChild("Classement", true)
		local dos = 0
		for _, p in tableau:GetChildren() do
			dos += if p.Material.Name == "WoodPlanks" then 1 else 0
			assert(p.Size.X < 9 and p.Size.Y < 11, "le classement bouche la vue de la place")
		end
		t.vrai(dos >= 1)
		-- aucun poteau devant les mots d'un panneau
		for _, g in place:GetDescendants() do
			local p = g.Parent
			if not (g:IsA("SurfaceGui") and p:IsA("BasePart")) then
				continue
			end
			local cote = if g.Face.Name == "Back" then 1 elseif g.Face.Name == "Front" then -1 else nil
			for _, q in if cote then p.Parent:GetChildren() else {} do
				if q ~= p and q:IsA("BasePart") and q.Transparency < 0.5 then
					local c = p.CFrame:PointToObjectSpace(q.CFrame.Position)
					local devant = c.Z * cote - p.Size.Z / 2
					local haut = p.CFrame.UpVector -- demi-hauteur de la pièce, vue dans le repère du panneau
					local ey = math.abs(haut:Dot(q.CFrame.RightVector)) * q.Size.X
						+ math.abs(haut:Dot(q.CFrame.UpVector)) * q.Size.Y
						+ math.abs(haut:Dot(q.CFrame.LookVector)) * q.Size.Z
					local cache = math.abs(c.X) < p.Size.X * 0.42 and math.abs(c.Y) < (p.Size.Y + ey) / 2 - 0.3
					assert(
						not (cache and devant > 0 and devant < 0.8 and q.Size.X < p.Size.X),
						`{p:GetFullName()} : poteau devant le texte`
					)
				end
			end
		end
		-- le terrain d'un joueur (potager, enclos) reste à lui : ni banc, ni feu, ni habitant dedans
		local tout = place:GetDescendants()
		for _, dalle in place.Jeu:GetDescendants() do
			for _, p in if dalle.Name == "Dalle" then tout else {} do
				if p:IsA("BasePart") and p.Transparency < 1 and not p:IsDescendantOf(dalle.Parent) then
					local c, taille = dalle.CFrame:PointToObjectSpace(p.CFrame.Position), dalle.Size
					local dedans = math.abs(c.X) < taille.X / 2
						and math.abs(c.Z) < taille.Z / 2
						and c.Y > 0
						and c.Y < 12
					assert(not dedans, `{p:GetFullName()} posé dans {dalle.Parent.Name}`)
				end
			end
		end
		-- fuir un nid tout droit : aucun rocher du sentier sur la route
		for _, m in place.Bords:GetChildren() do
			local q = if m:IsA("Model") then m.PrimaryPart.CFrame.Position else m.CFrame.Position
			assert(Decor.horsFuite(R, q.X, q.Z) > 9, `rocher sur une ligne de fuite ({q})`)
		end
		-- rien ne pousse à travers une maison
		local emprises = monde.Nature.emprises(place:GetAttribute("Emprises"))
		t.vrai(#emprises > 0 or batir.maisons == 0) -- certains camps n'ont aucune maison
		R.def.emprises = emprises
		local fautes = {}
		for _, e in emprises do
			for i = -1, 1 do
				for j = -1, 1 do
					local catalogue = monde.Nature.catalogue(R.def)
					local ci, cj = math.floor(e[1] / 32) + i, math.floor(e[2] / 32) + j
					for _, p in
						monde.Nature.semis(R.def, catalogue, ci, cj, function(x, z)
							return R.surface(x, z)
						end)
					do
						if
							string.find(p.modele, "^rocher") and monde.Nature.occupe({ e }, p.x, p.z, 1.2 * p.echelle)
						then
							table.insert(fautes, `{p.modele} en ({p.x}, {p.z})`)
						end
					end
				end
			end
		end
		assert(#fautes == 0, `dans une maison : {fautes[1]}`)
		for _, o in place:GetDescendants() do
			if o:IsA("Model") and string.find(o:GetAttribute("Chair") or "", "g=rocher") then
				local p, r = o.PrimaryPart.CFrame, o.PrimaryPart.Size
				assert(
					not monde.Nature.occupe(emprises, p.X, p.Z, math.min(r.X, r.Z) * 0.3),
					`{o:GetFullName()} : rocher dans une maison`
				)
			end
		end
		-- aucun rocher accroché à une paroi, ni bord bas en l'air
		local Nature = monde.Nature
		local catalogue = Nature.catalogue(R.def)
		local rochers = 0
		local function sol(x, z)
			return R.surface(x, z)
		end
		for _, l in R.def.lieux do
			for i = -3, 3 do
				for j = -3, 3 do
					local ci, cj = math.floor(l.x / 32) + i, math.floor(l.z / 32) + j
					for _, p in Nature.semis(R.def, catalogue, ci, cj, sol) do
						if string.sub(p.modele, 1, 6) == "rocher" then
							rochers += 1
							assert(p.ny > 0.6, `{l.cle} : rocher sur une paroi ({p.ny})`)
						end
						-- au départ, l'herbe reste rase : on voit ses pieds et le chemin
						local loin = math.sqrt((p.x - l.x) ^ 2 + (p.z - l.z) ^ 2)
						if
							l.cle == "depart"
							and loin < l.r * 0.75
							and (p.modele == "touffe" or p.modele == "fleurs")
						then
							assert(p.echelle < 0.69, `herbe haute au départ ({p.echelle})`)
						end
					end
				end
			end
		end
		t.vrai(rochers > 5 or nom == "ville")
		-- le même monde, fabriqué une deuxième fois, est exactement le même
		t.vrai(inventaire(game) == inventaire((assembler.place(nom))))
	end
end

--------------------------------------------------------------------------------
-- Premier lancement : quoi que Roblox refuse, le joueur entre dans le monde
--------------------------------------------------------------------------------

local function lancer(nom, avant, options)
	local game, R = assembler.place(nom)
	local ws = game:GetService("Workspace")
	assert(ws:FindFirstChild("A_lire"), "panneau « Cliquez sur Play » absent du fichier")
	assert(ws.CurrentCamera, "caméra d'ouverture absente")
	ws.Monde:SetAttribute("RayonRelief", 170)
	local m = Moteur.nouveau(game, options)
	m.sol = R.hauteur
	avant(m, game)
	m:demarrerServeur()
	local a = m:ajouterJoueur("Lina", 1)
	m:avancer(12)
	assert(a.Character and a.Character:FindFirstChild("HumanoidRootPart"), "le joueur n'apparaît jamais")
	assert(not a.PlayerGui.Accueil.Accueil.Visible, "écran de chargement bloqué")
	assert(not ws:FindFirstChild("A_lire"), "panneau encore là pendant le jeu")
	return m, a, ws.Monde, game
end

local function lancement(nom)
	return function(t)
		-- quelques morceaux de sol refusés, puis tous
		local n = 0
		local m, _, monde1 = lancer(nom, function(q)
			function q.refuseSol()
				n += 1
				return n % 3 == 0
			end
		end)
		t.vrai(monde1:GetAttribute("BlocsRates") >= 1)
		t.egal(#m.erreurs, 0)
		lancer(nom, function(q)
			function q.refuseSol()
				return true
			end
		end)
		-- le personnage ne vient qu'à la troisième demande
		local demandes = 0
		lancer(nom, function(q)
			function q.refusePersonnage()
				demandes += 1
				return demandes < 3
			end
		end)
		t.egal(demandes, 3)
		-- le mode de jeu tombe en panne en plein démarrage
		local _, _, monde2 = lancer(nom, function(q, game)
			local mode = q:requerir(game:GetService("ServerScriptService").Monde.Mode)
			local demarrer = mode.demarrer
			function mode.demarrer(ctx)
				local invite, posees = ctx.invite, 0
				function ctx.invite(...)
					posees += 1
					assert(posees < 3, "panne d'essai")
					return invite(...)
				end
				local ok = pcall(demarrer, ctx)
				ctx.invite = invite
				error(if ok then "panne d'essai après coup" else "panne d'essai")
			end
		end)
		t.vrai(monde2:GetAttribute("Avancement") == 1)
	end
end

-- Roblox démarre les scripts d'écran dans l'ordre qu'il veut (vu dans Studio le 23/12/2026 : Faune avant
-- Carnet). Quel que soit cet ordre : aucune erreur, et le même écran avec les mêmes onglets.
local function ordres(nom)
	return function(t)
		local function ecran(ordre)
			local m, a, _, game = lancer(nom, function(q)
				q.ordreEcrans = ordre
			end)
			assert(#m.erreurs == 0, m.erreurs[1])
			local O = m:requerir(game:GetService("ReplicatedStorage").MondeEcran.Outils).pour(a)
			local noms = {}
			for _, o in O.onglets do
				table.insert(noms, "onglet " .. o.cle)
			end
			local function lire(objet, chemin, reste)
				for _, e in objet:GetChildren() do
					table.insert(noms, chemin .. e.Name)
					if reste > 1 then
						lire(e, chemin .. e.Name .. ".", reste - 1)
					end
				end
			end
			lire(a.PlayerGui, "", 3)
			table.sort(noms)
			return table.concat(noms, "\n"), #O.onglets
		end
		local reference, onglets = ecran(nil)
		t.vrai(onglets >= 15)
		local function essayer(titre, ordre)
			local vu = ecran(ordre)
			assert(vu == reference, `{titre} : l'écran n'est pas le même`)
		end
		essayer("ordre inverse", function(l)
			for i = 1, #l // 2 do
				l[i], l[#l + 1 - i] = l[#l + 1 - i], l[i]
			end
		end)
		for graine = 1, 5 do
			essayer(`ordre au hasard n° {graine}`, function(l)
				math.randomseed(graine * 7919)
				for i = #l, 2, -1 do
					local j = math.random(i)
					l[i], l[j] = l[j], l[i]
				end
			end)
		end
	end
end

local function bilan(nom)
	return function(t)
		-- jamais dans le jeu publié
		local publie, x, _, enLigne = lancer(nom, function() end)
		t.vrai(x.PlayerGui:FindFirstChild("Bilan") == nil)
		local function avancer(moteur, joueur, place) -- argent avant et après la demande « avancer »
			local argent = joueur.leaderstats:GetChildren()[1]
			local avant = argent.Value
			moteur:demander(place:GetService("ReplicatedStorage").MondeMessages.VersServeur, joueur, "avancer")
			return avant, argent.Value
		end
		local avant, apres = avancer(publie, x, enLigne)
		t.egal(apres, avant)
		local k = 0
		local m, a, _, jeu = lancer(nom, function(q)
			function q.refuseSol()
				k += 1
				return k == 4 -- 1 et 2 : la mesure de la hauteur du sol
			end
		end, { studio = true })
		m:avancer(6)
		local fiche = a.PlayerGui.Bilan.Fenetre
		t.faux(fiche.Visible) -- on joue d'abord
		m:cliquer(a.PlayerGui.Monde.Boutons.Bilan)
		m:avancer(4)
		t.vrai(fiche.Visible)
		local lignes = fiche.Lignes.Text
		for _, mot in
			{ "Sol : 1 morceaux manquent", "Arbres", "Animaux", "Fluidité", "Mémoire", "Aucune erreur", "À essayer" }
		do
			if not string.find(lignes, mot, 1, true) then
				error(`« {mot} » absent du bilan :\n{lignes}`)
			end
		end
		-- « Avancer » : de quoi voir la suite, une fois par seconde au plus
		local semis = m:requerir(jeu:GetService("ServerScriptService").Noyau.API).donneesJeu(a).semis
		if semis then -- jardin : une plante qui en avait pour une heure est mûre
			semis["1"] = { c = 1, d = m:maintenant(), f = m:maintenant() + 3600 }
		end
		avant, apres = avancer(m, a, jeu)
		t.vrai(apres > avant)
		t.vrai(not semis or semis["1"].f <= m:maintenant())
		t.egal(select(2, avancer(m, a, jeu)), apres)
		-- une erreur du jeu s'y lit en clair
		m:signal(jeu:GetService("LogService"), "MessageOut")
			:Fire("Porte coincée", roblox.Enum.MessageType.MessageError)
		m:avancer(4)
		t.vrai(string.find(fiche.Lignes.Text, "Porte coincée", 1, true) ~= nil)
		for _, appareil in miseEnPage.APPAREILS do
			m:ecran(appareil.l, appareil.h)
			m:avancer(0.3)
			local boites = miseEnPage.calculer(a.PlayerGui, appareil.l, appareil.h)
			local fautes = miseEnPage.problemes(boites, appareil.l, appareil.h, miseEnPage.zones(appareil))
			if #fautes > 0 then
				error(`{appareil.nom} : {table.concat(fautes, " ; ")}`)
			end
		end
		t.egal(#m.erreurs, 0)
	end
end

M["fabrique : toute la ménagerie est bien formée"] = menagerie

-- Pierres et statues sculptées dans Blender : lisibles, posées au sol, à chaque niveau de détail.
M["fabrique : pierres et statues sculptées"] = function(t)
	local P = require("../../mondes/moteur/Pierres")
	local sortes = 0
	for _, formes in { P.FORMES, require("../../mondes/moteur/Statues") } do
		for nom, forme in formes do
			sortes += 1
			local avant = math.huge
			for detail in forme.niveaux do
				local f = P.lire(forme, detail)
				local nb, bas, haut = #f.o, math.huge, -math.huge
				t.egal(#f.p, nb * 3)
				t.egal(#f.n, nb * 3)
				t.egal(#f.t % 3, 0)
				for i = 1, nb do
					bas, haut = math.min(bas, f.p[i * 3 - 1]), math.max(haut, f.p[i * 3 - 1])
					t.vrai(f.o[i] >= 0 and f.o[i] <= 1)
					local x, y, z = f.n[i * 3 - 2], f.n[i * 3 - 1], f.n[i * 3]
					t.vrai(math.abs(x * x + y * y + z * z - 1) < 1e-6)
				end
				for _, i in f.t do
					t.vrai(i >= 1 and i <= nb)
				end
				if #f.t / 3 >= avant or haut - bas < 0.5 then
					error(`{nom}, niveau {detail} : {#f.t / 3} triangles, {haut - bas} de haut`)
				end
				avant = #f.t / 3
				-- un menhir garde son signe gravé, qui brille même de loin
				t.egal(table.find(f.m, 1) ~= nil, string.find(nom, "menhir") ~= nil)
			end
		end
	end
	t.egal(sortes, 17)
end

-- Grands monuments bâtis seuls : leurs sculptures sont là, et un linteau repose sur ses deux pierres.
M["fabrique : monuments sculptés"] = function(t)
	local function bati(genre, nom)
		local d = Decor.seul(genre, monde.definition(nom).style)
		local n = {}
		for _, m in d:GetDescendants() do
			local plan = m:IsA("Model") and m:GetAttribute("Chair")
			if plan then
				plan = monde.Chair.lire(plan)
				local cle = plan.sorte or plan.g
				n[cle] = n[cle] or {}
				table.insert(n[cle], m)
				if
					table.find({
						"statue",
						"toitjaponais",
						"ecailles",
						"fleche",
						"rosace",
						"epave",
						"avion",
						"couverture",
						"guet",
					}, plan.g)
				then
					peauSaine(t, m)
				end
			end
		end
		return n
	end
	local pagode = bati("pagode", "automne")
	t.egal(#pagode.toitjaponais, 5)
	t.egal(#pagode.lion, 2)
	local sanctuaire = bati("sanctuaire", "automne")
	t.egal(#sanctuaire.toitjaponais, 1)
	t.egal(#sanctuaire.lion, 2)
	t.egal(#bati("temple", "jungle").serpent, 2)
	t.egal(#bati("ruines", "jungle").geant, 1)

	for g = 1, 4 do -- un rocher de loin reste léger (il reprenait sa version complète)
		local n = 0
		for _, q in monde.Chair.creature({ g = "rocher", graine = g, couleur = { 120, 120, 120 } }, 0.35) do
			n += #q.t / 3
		end
		t.vrai(n >= 90 and n < 300)
	end
	local eglise = bati("eglise", "fjord")
	t.egal(#eglise.ecailles, 3)
	t.egal(#eglise.fleche, 2) -- clocher et abside
	t.egal(#eglise.rosace, 2)
	-- une maison par sorte de toit : tuile, planches et neige, chaume, ardoise à trous
	for _, nom in { "automne", "boreal-oeufs", "jungle", "landes-nuits" } do
		local maison = bati("cabane", nom)
		t.vrai(#maison.couverture >= 2) -- grand toit, lucarne ou appentis
		t.egal(#maison.applique, 1)
	end
	bati("epave", "fjord")
	bati("avion", "volcan")
	-- tours de guet : l'échelle longe le plancher sans passer dessous, et dépasse assez pour y poser le pied
	for _, nom in { "savane-nuits", "lavande-jardin" } do
		local tour = bati("phare", nom).guet
		t.egal(#tour, 1)
		local echelle, plancher = tour[1]:FindFirstChildWhichIsA("TrussPart", true), nil
		t.egal(echelle ~= nil, nom == "savane-nuits")
		if echelle then
			for _, q in tour[1]:GetDescendants() do
				if q:IsA("BasePart") and q.Size.X > 13 and q.Size.Z > 13 and q.Size.Y < 1 then
					plancher = q
				end
			end
			local d = plancher.CFrame:PointToObjectSpace(echelle.CFrame.Position)
			t.vrai(-d.Z - echelle.Size.Z / 2 >= plancher.Size.Z / 2 - 0.05)
			t.vrai(d.Y + echelle.Size.Y / 2 > 1)
		end
	end
	-- vases et margelles restent creux : aucune facette ne traverse l'objet d'un bord à l'autre
	for _, plan in { { g = "bassin", couleur = { 200, 200, 200 } }, { g = "fontaine" } } do
		local m = monde.Chair.creature(plan, 1)[1]
		local large = 0
		for k = 1, #m.p, 3 do
			large = math.max(large, math.abs(m.p[k]))
		end
		for k = 1, #m.t, 3 do
			local a, b = m.t[k] * 3 - 2, m.t[k + 1] * 3 - 2
			local d = math.sqrt((m.p[a] - m.p[b]) ^ 2 + (m.p[a + 2] - m.p[b + 2]) ^ 2)
			assert(d < large * 1.05, `{plan.g} : une facette le traverse`)
		end
	end

	local cercle = bati("pierres", "nuits")
	t.egal(#cercle.menhir, 9)
	t.egal(#cercle.cristaux, 1)
	t.egal(#cercle.pierre, 3)
	for _, linteau in cercle.pierre do
		local p, soutiens = linteau.PrimaryPart, 0
		local dessous = p.CFrame.Position.Y - p.Size.Y / 2
		for _, m in cercle.menhir do
			local q = m.PrimaryPart
			local d = p.CFrame:PointToObjectSpace(q.CFrame.Position)
			if math.abs(d.X) < p.Size.X / 2 and math.abs(d.Z) < 2.5 then
				local ecart = dessous - (q.CFrame.Position.Y + q.Size.Y / 2)
				if ecart > 0 or ecart < -1.5 then
					error(`linteau à {ecart} de sa pierre`)
				end
				soutiens += 1
			end
		end
		t.egal(soutiens, 2)
	end
end

-- Dans le vrai Roblox, « Pavement » et « Cobblestone » ont l'aspect de pavés posés (capture du 23/12/2026) :
-- bons pour une place ou une rue, jamais pour une rive, une prairie ou une falaise.
local function sansPaves(nom)
	return function()
		local R = monde.relief(nom)
		local def, N = R.def, R.N
		local POSES = { Pavement = true, Cobblestone = true, Brick = true, WoodPlanks = true }
		for x = -900, 900, 36 do
			for z = -900, 900, 36 do
				for _, h in { 1, 2.5, 4, 10, 40, 140, 240, 340 } do
					for _, pente in { 0.1, 0.8, 0.95, 1.4 } do
						local m = def.matiere(x, z, h, pente, N, 1, 0)
						local rue = nom == "ville" and m == "Pavement" and math.max(math.abs(x), math.abs(z)) < 480
						assert(rue or not POSES[m], `{m} en pleine nature ({x}, {z}, hauteur {h}, pente {pente})`)
					end
				end
			end
		end
	end
end

-- Autour de chaque lieu : les plantes du paysage sont là, et le sous-bois reste léger.
local function plantes(nom)
	return function(t)
		local N, R = monde.Nature, monde.relief(nom)
		local def = R.def
		local cat = N.catalogue(def)
		local poids, vus = {}, 0
		for cle, m in cat.modeles do
			poids[cle] = 0
			for _, maille in N.modele(m, 1) do
				poids[cle] += #maille.t / 3
			end
		end
		for _, l in def.lieux do
			local total = 0
			for i = -4, 3 do
				for j = -4, 3 do
					for _, p in
						N.semis(def, cat, math.floor(l.x / 32) + i, math.floor(l.z / 32) + j, function(x, z)
							return R.surface(x, z)
						end)
					do
						if (p.x - l.x) ^ 2 + (p.z - l.z) ^ 2 < 118 ^ 2 then
							total += poids[p.modele]
							vus += if string.find(p.modele, "^flore") then 1 else 0
							if
								cat.neige
								and not string.find(p.modele, "^rocher")
								and p.modele ~= "nenuphar"
								and not cat.modeles[p.modele].essence.hiver
							then
								for _, d in { { 3.5, 0 }, { -3.5, 0 }, { 0, 3.5 }, { 0, -3.5 } } do
									local _, _, _, _, m = R.surface(p.x + d[1], p.z + d[2])
									assert(m ~= "Snow" and m ~= "Glacier", `{l.cle} : {p.modele} contre la neige`)
								end
							end
						end
					end
				end
			end
			assert(total < 215000, `{l.cle} : {total // 1000} k triangles de plantes autour du joueur`)
		end
		t.vrai(vus >= 5) -- les plantes du paysage se voient près des lieux
		if def.nature and def.nature.hiver then -- neige habillée : congères, tiges rouges et jeunes sapins, là seulement
			local poses, n = { congere = 0, cornouiller = 0, pousse = 0 }, R.demi // 32
			for i = -n, n - 1, 3 do
				for j = -n, n - 1, 3 do
					for _, p in N.semis(def, cat, i, j, R.surface) do
						if poses[p.modele] then
							poses[p.modele] += 1
							local _, _, _, _, m = R.surface(p.x, p.z)
							assert(m == "Snow", `{p.modele} sur {m} ({p.x // 1}, {p.z // 1})`)
						end
					end
				end
			end
			for cle, combien in poses do
				assert(combien >= 3, `{cle} : {combien} dans tout le monde`)
			end
		end
		-- ni algue, ni oyat, ni congère en travers d'un sentier (vu en relisant : 129 dans le volcan)
		if def.nature and (def.nature.rivage or def.nature.hiver) then
			local sentiers = N.emprises(nil, N.sentiers(R))
			local surveillees = { varech = 0, coquillages = 0, etoile = 0, oyat = 0, boisflotte = 0 }
			surveillees.congere, surveillees.cornouiller, surveillees.pousse = 0, 0, 0
			def.emprises = sentiers
			local faits = {}
			for _, points in R.chemins do
				for k = 1, #points - 1 do
					local a, b = points[k], points[k + 1]
					local ci, cj = a.x // 32, a.z // 32
					if not (a.pont and b.pont) and not faits[`{ci},{cj}`] then
						faits[`{ci},{cj}`] = true
						for _, p in N.semis(def, cat, ci, cj, R.surface) do
							local sur = surveillees[p.modele] and R.surSentier(p.x, p.z)
							assert(not sur, `{p.modele} sur un sentier ({p.x // 1}, {p.z // 1})`)
						end
					end
				end
			end
		end
		if not (def.nature and def.nature.rivage) then
			return
		end
		-- bord de mer : ni roseaux ni nénuphars dans l'eau salée, mais une laisse de marée
		local depots, n = 0, R.demi // 32
		for i = -n, n - 1, 4 do
			for j = -n, n - 1, 4 do
				for _, p in N.semis(def, cat, i, j, R.surface) do
					local lac = false
					for _, l in def.lacs or {} do
						lac = lac or (p.x - l.x) ^ 2 + (p.z - l.z) ^ 2 < (l.r * 1.4) ^ 2
					end
					if not lac and (p.modele == "roseau" or p.modele == "nenuphar") then
						error(`{p.modele} au bord de la mer ({p.x // 1}, {p.z // 1})`)
					end
					depots += if p.modele == "varech" or p.modele == "coquillages" then 1 else 0
				end
			end
		end
		t.vrai(depots >= 5)
	end
end

-- Le toit de l'abri du camp ne laisse pas voir le ciel : un rayon qui monte rencontre toujours une planche.
-- Vu dans le vrai Roblox le 2026-12-23 : la queue de l'avion était montée sur le nez, et l'eau du lac
-- se voyait au fond de la barque.
M["fabrique : monuments, avion à l'endroit et barque au sec"] = function(t)
	local Chair = monde.Chair
	local function points(plan)
		local tous = {}
		for _, q in Chair.creature(plan, 1) do
			for k = 1, #q.p, 3 do
				table.insert(tous, { q.p[k], q.p[k + 1], q.p[k + 2] })
			end
		end
		return tous
	end
	local nez, queue, gauche, droite = 0, 0, 0, 0
	for _, p in points({ g = "avion", accent = { 190, 40, 40 } }) do
		if p[3] < -15 then
			nez = math.max(nez, math.abs(p[1]))
		elseif p[3] > 15 then
			queue = math.max(queue, math.abs(p[1]))
		end
		gauche, droite = math.max(gauche, -p[1]), math.max(droite, p[1])
	end
	t.vrai(nez < 4.5) -- rien ne dépasse du nez
	t.vrai(queue > 7) -- l'empennage est derrière
	t.vrai(gauche > 25 and droite < 15) -- l'aile entière est du côté du moteur, l'autre est cassée

	-- la quille plonge de 0,45 + 0,12 de houle : plancher continu au-dessus, d'un bord à l'autre
	local plancher = {}
	for _, p in points({ g = "barque", couleur = { 120, 84, 56 }, rames = 1 }) do
		if p[2] > 0.8 and p[2] < 1 and math.abs(p[3]) < 4 and math.abs(p[1]) < 2 then
			plancher[math.floor(p[3])] = (plancher[math.floor(p[3])] or 0) + 1
		end
	end
	for z = -4, 3 do
		t.vrai((plancher[z] or 0) >= 8)
	end
end

M["fabrique : abri du camp sans trou"] = function(t)
	local Chair = monde.Chair
	local plan = { g = "abri", demi = 9.6, bas = 14.4, haut = 20.4, bois = { 104, 78, 56 }, toit = { 122, 90, 62 } }
	local mailles = Chair.creature(plan, 1)
	local trous = 0
	for i = -6, 6 do
		for j = -6, 6 do
			local x, z = i * 1.37 + 0.11, j * 1.37 + 0.07
			local couvert = false
			for _, m in mailles do
				for k = 1, #m.t, 3 do
					local a, b, c = m.t[k] * 3 - 2, m.t[k + 1] * 3 - 2, m.t[k + 2] * 3 - 2
					local p = m.p
					local d1 = (p[b] - p[a]) * (z - p[a + 2]) - (p[b + 2] - p[a + 2]) * (x - p[a])
					local d2 = (p[c] - p[b]) * (z - p[b + 2]) - (p[c + 2] - p[b + 2]) * (x - p[b])
					local d3 = (p[a] - p[c]) * (z - p[c + 2]) - (p[a + 2] - p[c + 2]) * (x - p[c])
					if p[a + 1] > 12 and (d1 >= 0) == (d2 >= 0) and (d2 >= 0) == (d3 >= 0) then
						couvert = true
						break
					end
				end
			end
			trous += if couvert then 0 else 1
		end
	end
	t.egal(trous, 0)
end

-- Plantes propres à chaque paysage : présentes, variées, sans alourdir le sol autour du joueur.
M["fabrique : flore de chaque paysage"] = function(t)
	local N = monde.Nature
	local familles = {}
	for nom in MODES do
		local def = monde.definition(nom)
		local flore = def.nature and def.nature.flore
		assert(flore and #flore > 0, `{nom} : aucune plante à lui`)
		for _, f in flore do
			assert(N.FLORE[f[1]], `{nom} : plante inconnue « {f[1]} »`)
			for sol, dens in f[2] do
				assert(dens > 0 and dens <= 0.7, `{nom} : densité de {f[1]} sur {sol} = {dens}`)
			end
			familles[f[1]] = true
			t.vrai(next(f[2]) ~= nil)
		end
	end
	for cle in N.FLORE do
		assert(familles[cle], `« {cle} » ne pousse nulle part`)
	end
end

-- Le vrai Roblox assombrit certains sols et noircit certaines matières (nuancier du 23/12/2026).
M["fabrique : couleurs corrigées pour le vrai Roblox"] = function(t)
	local N = monde.Nature
	local herbe = N.teinteSol("Grass", { 100, 140, 60 })
	t.vrai(herbe[2] > 140 and herbe[2] > herbe[1] and herbe[1] > herbe[3])
	local lavande = N.teinteSol("LeafyGrass", { 142, 112, 198 })
	t.vrai(lavande[3] - lavande[2] < 198 - 112) -- moins criard, toujours violet
	t.vrai(lavande[3] > lavande[1] and lavande[1] > lavande[2])
	t.egal(N.teinteSol("Rock", { 10, 20, 30 })[3], 30) -- les autres ne bougent pas
	for _, c in N.teinteSol("Grass", { 255, 255, 255 }) do
		t.egal(c, 255)
	end
	-- plus une seule pièce dans une matière qui sort presque noire
	for _, genre in { "camp", "phare", "belvedere", "pagode" } do
		for _, p in Decor.seul(genre, monde.definition("automne").style):GetDescendants() do
			local m = p:IsA("BasePart") and p.Material.Name
			if m == "Fabric" or m == "LeafyGrass" or m == "Ground" then
				error(`{genre} : {p.Name} en {m}`)
			end
		end
	end
end
for nom, mode in MODES do
	if retenu(nom) then
		M[`{nom} : créatures bien formées`] = creatures(nom)
		if nom == "ville" or nom == "automne" then
			M[`{nom} : passants qui discutent`] = passants(nom)
		end
		M[`{nom} : articulations et attitudes`] = articulations(nom)
		M[`{nom} : créatures en peau lisse, animées`] = peaux(nom)
		M[`{nom} : objets en belle version, posés ou mobiles`] = objets(nom)
		M[`{nom} : versions proche et lointaine`] = eloignement(nom)
		M[`{nom} : départ dégagé`] = apparition(nom)
		M[`{nom} : arrivées dégagées`] = arrivees(nom)
		M[`{nom} : coins de vie et charge d'affichage`] = coins(nom)
		M[`{nom} : sol des villages`] = village(nom)
		M[`{nom} : sol réel à la hauteur prévue`] = solJuste(nom)
		M[`{nom} : vu à pied, bornes, départs et rochers`] = aPied(nom)
		M[`{nom} : premier lancement, quoi que Roblox refuse`] = lancement(nom)
		M[`{nom} : scripts d'écran démarrés dans n'importe quel ordre`] = ordres(nom)
		M[`{nom} : bilan d'essai dans Studio`] = bilan(nom)
		M[`{nom} : aventure commune`] = aventure(nom)
		M[`{nom} : merveilles et histoire`] = merveilles(nom)
		M[`{nom} : défis à plusieurs`] = defis(nom)
		M[`{nom} : budget de performance et parcours du débutant`] = budget(nom)
		M[`{nom} : plantes du paysage, sans surcharge`] = plantes(nom)
		M[`{nom} : aucun pavé dans la nature`] = sansPaves(nom)
		M[`{nom} : solidité et jeu entre amis`] = solidite(nom)
		M[`{nom} : partie jouée`] = function(t)
			JEUX[mode](t, nom) -- un mode sans partie écrite échoue : aucun monde n'échappe aux tests
		end
		M[`{nom} : écrans lisibles à toutes les tailles, en français`] = ecrans(nom, "fr-fr")
		M[`{nom} : écrans lisibles à toutes les tailles, en anglais`] = ecrans(nom, "en-us")
		M[`{nom} : tricheurs, rafales et pannes`] = robuste(nom)
		M[`{nom} : envie de revenir`] = retour(nom)
		M[`{nom} : mourir au pire moment`] = mourir(nom)
		M[`{nom} : cavalier bien en selle`] = enSelle(nom)
		M[`{nom} : jambes du cavalier visibles`] = jambes(nom)
		M[`{nom} : joueur imprévisible`] = imprevisible(nom)
		M[`{nom} : serveur ouvert longtemps`] = longue(nom)
		M[`{nom} : équipes, mercis et buts`] = equipe(nom)
	end
end

return M
