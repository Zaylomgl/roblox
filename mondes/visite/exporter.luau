--[[
	Visite sur téléphone (voir README.md) : lune run mondes/visite/exporter <monde>
	→ build/visite/<monde>-vie.json : habitants, animaux, objets, lieux et départ.

	Les modèles et les emplacements sont ceux du jeu. Une même sorte n'est écrite qu'une fois.
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local assembler = require("../lib/assembler")
local monde = require("../lib/monde")
local regles = require("./regles")

local nom = process.args[1]
local game, R = assembler.place(nom)
local def = R.def
local Chair = monde.Chair
local FINESSE = 0.6 -- celle du jeu sur téléphone

local sortes, connues, plans = {}, {}, {}
local function sorte(m, plus: string?): number
	local texte, robe = m:GetAttribute("Chair") .. (plus or ""), m:GetAttribute("Robe")
	local cle = `{texte}|{robe}`
	if connues[cle] then
		return connues[cle]
	end
	local plan = Chair.lire(texte)
	plan.robe = robe
	local parties = {}
	for _, q in Chair.creature(plan, FINESSE) do
		table.insert(parties, {
			nom = q.nom,
			parent = q.parent,
			phase = q.phase,
			pivot = q.pivot,
			p = q.p,
			n = q.n,
			c = q.c,
			t = q.t,
			matiere = q.matiere,
			transparence = q.transparence,
			lueur = q.lueur,
		})
	end
	-- seuls les nombres et les réglages dont les gestes ont besoin (Chair.pose)
	local utile = { g = plan.g, chose = Chair.CHOSES[plan.g] ~= nil }
	for _, k in { "haut", "large", "long", "cou", "tete", "k", "poseBras", "ouvertes", "battement" } do
		utile[k] = plan[k]
	end
	for k, v in Chair.ALLURES[plan.g] or {} do -- jambes, galop, dandine : créatures de la fabrique
		utile[k] = v
	end
	for _, k in { "touffue", "griffes", "sabots", "grosses", "yeux", "enfant" } do
		utile[k] = plan[k] ~= nil and plan[k] ~= false
	end
	table.insert(sortes, { plan = utile, parties = parties })
	table.insert(plans, plan)
	connues[cle] = #sortes
	return #sortes
end

local function placer(m)
	local ech, rep = m:GetAttribute("Echelle") or 1, m:GetAttribute("Repere") or roblox.CFrame.new()
	local cf = m.PrimaryPart.CFrame * roblox.CFrame.new(rep.Position * ech) * rep.Rotation
	return cf, ech
end

-- 1. Ce qui est posé dans le monde
local poses, murs, rangDe = {}, {}, {}
for _, m in game:GetService("Workspace"):GetDescendants() do
	if m:IsA("Model") and m:GetAttribute("Chair") then
		local cf, ech = placer(m)
		table.insert(poses, { s = sorte(m), c = { cf:GetComponents() }, e = ech })
		rangDe[m] = #poses
		for _, p in m:GetDescendants() do -- la peau ne se touche pas : ses pièces simples, oui
			if p:IsA("BasePart") and p.CanCollide and p:GetAttribute("Chair") then
				table.insert(murs, { c = { p.CFrame:GetComponents() }, s = { p.Size.X, p.Size.Y, p.Size.Z } })
			end
		end
	end
end

-- Nom d'une monture, d'un petit ou d'un œuf, quand le monde a sa propre bête : « oie (Légendaire) »
local function nommer(cle)
	local quoi, k = string.match(cle, "^(%a+)(%d+)$")
	local jeu = def.jeu or {} -- rien de tel dans un monde à explorer
	local bete, rang = jeu.bete, quoi and jeu.rangs and jeu.rangs[tonumber(k)]
	local debut = bete and ({ selle = bete.fr, petit = `bébé {bete.fr}`, oeuf = "œuf" })[quoi]
	return if debut and rang then `{debut} ({rang.nom})` else nil
end

-- 2. Ce que le jeu fait vivre pendant la partie : rangé en réserve, posé ensuite par la visite
local reserve = {}
-- objets sans vie que la visite fait bouger
local OUTILS = { planeur = true, torche = true, voiture1 = true, voiture2 = true, voiture3 = true, voiture4 = true }
for r = 1, 5 do
	OUTILS["oeuf" .. r] = true
end
for k = 1, 10 do
	OUTILS["culture" .. k] = true
end
for _, service in { "ReplicatedStorage", "ServerStorage" } do
	for _, m in game:GetService(service):GetDescendants() do
		if m:IsA("Model") and m:GetAttribute("Chair") and m.PrimaryPart then
			local plan = Chair.lire(m:GetAttribute("Chair"))
			if not Chair.CHOSES[plan.g] or OUTILS[m.Name] then
				local cf, ech = placer(m)
				-- sans la rotation de la pièce principale : sinon le cheval, dont le tronc est un
				-- cylindre couché, avançait de côté dans la visite
				local axe = roblox.CFrame.new(m.PrimaryPart.CFrame.Position)
				local ecart = axe:ToObjectSpace(cf)
				local function ranger(cle, plus)
					table.insert(reserve, {
						s = sorte(m, plus),
						e = ech,
						groupe = m.Parent.Name,
						cle = cle,
						nom = m:GetAttribute("Fr") or nommer(m.Name),
						rare = m:GetAttribute("Rare"),
						assise = m:GetAttribute("Assise"), -- de combien monte son cavalier
						recul = m:GetAttribute("Recul"),
						haut = axe.Position.Y, -- hauteur du corps au-dessus du sol
						ecart = { ecart:GetComponents() },
					})
				end
				ranger(m.Name)
				if plan.g == "culture" then -- la même plante, avant ses fruits
					ranger((string.gsub(m.Name, "culture", "jeune")), ";jeune=1")
				end
			end
		end
	end
end

-- 3. Témoins : la visite rejoue ces poses dans sa propre langue et doit trouver la même chose
local temoins = {}
local h = monde.Nature.suite(77)
for k, s in sortes do
	if s.plan.chose then
		continue
	end
	for _, q in s.parties do
		for _ = 1, 3 do
			local gestes = {}
			for _, g in { "salut", "parle", "broute", "assis", "cri", "picore", "leve" } do
				local possible = g ~= "broute" and g ~= "assis" or s.plan.g == "quadrupede" or s.plan.g == "lapin"
				gestes[g] = if possible and h() < 0.35 then h() else 0
			end
			local e = { h(0, 90), h(0, 40), h(), h(-0.7, 0.7) }
			local x, y, z, m = Chair.pose(q.nom, q.phase, e[1], e[2], e[3], e[4], plans[k], gestes)
			table.insert(temoins, { s = k, nom = q.nom, phase = q.phase, e = e, g = gestes, r = { x, y, z, m or 0 } })
		end
	end
end

-- 4. Ce qui est écrit sur les panneaux, en français quand il y a les deux langues
local ecrits = {}
for _, g in game:GetService("Workspace"):GetDescendants() do
	local p = g.Parent
	if not (g:IsA("SurfaceGui") and p and p:IsA("BasePart")) or p.Name == "A_lire" then
		continue
	end
	local lignes = {}
	-- la place du visiteur porte son nom, celles des autres joueurs sont libres
	local libre = ({ Potager1 = "Mon potager", Enclos1 = "Mon enclos" })[p.Parent.Name] or "Libre"
	for _, t in g:GetChildren() do
		if t:IsA("TextLabel") then
			local mot = t:GetAttribute("Fr") or t.Text
			local rang = string.match(t.Name, "^Ligne(%d+)$")
			if mot == "" and rang then
				mot = `{rang}.  —` -- rempli par le jeu quand il y a des joueurs
			end
			table.insert(lignes, {
				t = if mot == "Libre · Open" then libre else mot,
				x = t.Position.X.Scale,
				y = t.Position.Y.Scale,
				l = t.Size.X.Scale,
				h = t.Size.Y.Scale,
				c = { t.TextColor3.R, t.TextColor3.G, t.TextColor3.B },
				f = t.Font.Name,
				g = if t.TextXAlignment.Name == "Left" then true else nil,
			})
		end
	end
	if #lignes > 0 then
		table.insert(ecrits, {
			c = { p.CFrame:GetComponents() },
			s = { p.Size.X, p.Size.Y, p.Size.Z },
			dos = if g.Face.Name == "Back" then true else nil,
			lignes = lignes,
		})
	end
end

local lieux = {}
for _, l in def.lieux do
	table.insert(
		lieux,
		{ cle = l.cle, nom = l.nom, x = l.x, y = l.y, z = l.z, r = l.r, genre = l.genre, rang = l.rang }
	)
end
local depart = game:GetService("Workspace").Monde.Depart.CFrame.Position

fs.writeDir("build/visite")
fs.writeFile(
	`build/visite/{nom}-vie.json`,
	serde.encode("json", {
		titre = def.titre,
		emoji = def.emoji,
		mode = def.mode,
		numero = def.fabrique and def.fabrique.numero, -- monde de la fabrique : le plus récent d'abord
		lieux = lieux,
		depart = { depart.X, depart.Y, depart.Z },
		sortes = sortes,
		poses = poses,
		murs = murs,
		ecrits = ecrits,
		reserve = reserve,
		jeu = regles.lire(game, R, rangDe),
		regles = regles.temoins(R),
		temoins = temoins,
	})
)
print(`{nom} : {#sortes} sortes, {#poses} posées, {#reserve} en réserve, {#temoins} témoins`)
