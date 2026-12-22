--[[
	Mode « Nuits dans la forêt » (coopératif) : le jour, on ramasse du bois, on fouille, on
	sauve les campeurs perdus. La nuit, la Bête chasse tout ce qui sort de la lumière du feu.
]]

local M = { gereLeCiel = true, gainLieu = 15, sansCourse = true, renaissance = 3000 }

local BOIS = 34 -- bûches posées dans la forêt
local BUCHE = 9 -- ce que rend une bûche au feu (sur 100)
local REPOUSSE = 28
local DEGATS, CADENCE = 34, 1.2

M.ameliorations = {
	{
		cle = "hache",
		icone = "🪓",
		nom = "Hache",
		nomEn = "Axe",
		max = 6,
		base = 40,
		facteur = 1.9,
		effet = function(n)
			return `{1 + n} bûche(s) à la fois`, `{1 + n} log(s) at once`
		end,
	},
	{
		cle = "sac",
		icone = "🎒",
		nom = "Sac",
		nomEn = "Backpack",
		max = 8,
		base = 30,
		facteur = 1.75,
		effet = function(n)
			return `{4 + n * 2} bûches`, `{4 + n * 2} logs`
		end,
	},
	{
		cle = "lampe",
		icone = "🔦",
		nom = "Lampe",
		nomEn = "Lantern",
		max = 6,
		base = 60,
		facteur = 1.9,
		effet = function(n)
			return `La Bête ralentit de {n * 8} % près de toi`, `The Beast is {n * 8}% slower near you`
		end,
	},
	{
		cle = "vitesse",
		icone = "👟",
		nom = "Vitesse",
		nomEn = "Speed",
		max = 8,
		base = 40,
		facteur = 1.7,
		effet = function(n)
			return `Vitesse {math.floor(18 + n * 1.2)}`, `Speed {math.floor(18 + n * 1.2)}`
		end,
	},
}
M.pasVitesse = 1.2

-- Défenses bâties ensemble avec les bûches ; perdues si le feu s'éteint.
M.CHANTIERS = {
	{
		cle = "Palissade",
		icone = "🚧",
		fr = "Palissade renforcée",
		en = "Reinforced palisade",
		bois = 24,
		effetFr = "La zone sûre s'agrandit",
		effetEn = "The safe zone grows",
	},
	{
		cle = "Abri",
		icone = "⛺",
		fr = "Abri du feu",
		en = "Fire shelter",
		bois = 36,
		effetFr = "Le feu brûle 25 % moins vite",
		effetEn = "The fire burns 25% slower",
	},
	{
		cle = "Tour",
		icone = "🗼",
		fr = "Tour de guet",
		en = "Watchtower",
		bois = 50,
		effetFr = "La Bête est repérée et ralentie",
		effetEn = "The Beast is tracked and slowed",
	},
}

-- Nuits spéciales : elles reviennent selon le numéro de la nuit. `prime` multiplie la récompense.
M.NUITS = {
	calme = {
		fr = "🌙 Nuit {n}. Quelque chose bouge dans les arbres…",
		en = "🌙 Night {n}. Something moves in the trees…",
		bete = 1,
		prime = 1,
	},
	brume = {
		fr = "🌫️ Nuit {n} : la brume. On n'y voit rien !",
		en = "🌫️ Night {n}: fog. You can't see a thing!",
		bete = 0.95,
		prime = 1.5,
		meteo = "brume",
	},
	etoiles = {
		fr = "🌠 Nuit {n} : nuit étoilée. La Bête est distraite",
		en = "🌠 Night {n}: starry night. The Beast is distracted",
		bete = 0.75,
		prime = 1,
	},
	rouge = {
		fr = "🩸 Nuit {n} : LUNE ROUGE. La Bête est furieuse !",
		en = "🩸 Night {n}: RED MOON. The Beast is furious!",
		bete = 1.22,
		prime = 2,
	},
}
function M.genre(nuit)
	return if nuit % 5 == 0
		then "rouge"
		elseif nuit % 5 == 3 then "brume"
		elseif nuit % 5 == 4 then "etoiles"
		else "calme"
end

local E = { nuit = 1, phase = "jour", reste = 0, feu = 70, secourus = 0, campeurs = {}, coffres = {} }
M.etat = E

function M.sansEvenement()
	return E.phase == "nuit"
end

function M.capacite(ctx, s)
	return 4 + 2 * ctx.niveau(s, "sac")
end

function M.rayon() -- lumière du feu, donc zone sûre
	return if E.feu <= 0 then 0 else 20 + E.feu * 0.5 + (if M.bati("Palissade") then 12 else 0)
end

E.bois = {} -- [chantier] = bûches données
function M.bati(cle)
	for _, c in M.CHANTIERS do
		if c.cle == cle then
			return (E.bois[cle] or 0) >= c.bois
		end
	end
	return false
end

local function montrerChantiers(ctx)
	for _, c in M.CHANTIERS do
		local modele = E.chantiers[c.cle]
		modele.Parent = if M.bati(c.cle) then ctx.jeu else nil
	end
end

local function donner(ctx, s, c)
	if M.bati(c.cle) then
		return ctx.noter(s, `{c.icone} Déjà bâti !`, `{c.icone} Already built!`, "bien")
	elseif s.bois == 0 then
		return ctx.noter(s, "Il te faut des bûches 🪵", "You need logs 🪵", "mal")
	end
	local n = math.min(s.bois, c.bois - (E.bois[c.cle] or 0))
	s.bois -= n
	E.bois[c.cle] = (E.bois[c.cle] or 0) + n
	s.aide = s.aide or {}
	s.aide[c.cle] = true
	local gain = ctx.gagner(s, n * 3, "chantier")
	ctx.noter(
		s,
		`{c.icone} {E.bois[c.cle]}/{c.bois} bûches +{gain}`,
		`{c.icone} {E.bois[c.cle]}/{c.bois} logs +{gain}`,
		"bien"
	)
	if M.bati(c.cle) then
		montrerChantiers(ctx)
		ctx.noter(nil, `{c.icone} {c.fr} : terminé ! {c.effetFr}`, `{c.icone} {c.en}: done! {c.effetEn}`, "rare")
		for _, t in ctx.sessions do
			if t.pret and t.aide and t.aide[c.cle] then
				ctx.signaler(t, "construction", 1)
				t.aide[c.cle] = nil
			end
		end
	end
	for _, t in ctx.sessions do
		t.change = true
	end
end

local function tous(ctx)
	for _, s in ctx.sessions do
		s.change = true
	end
end

local function piece(nom, taille, cf, couleur, materiau, parent)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Anchored = nom, taille, cf, true
	p.Color, p.Material = couleur, materiau
	p.Parent = parent
	return p
end

local function semer(ctx)
	local R, essai, pose = ctx.R, 0, 0
	while pose < BOIS and essai < 4000 do
		essai += 1
		local a, d = R.N.hasard(essai, 1, 71) * math.pi * 2, 80 + R.N.hasard(essai, 2, 72) * 430
		local x, z = math.cos(a) * d, math.sin(a) * d
		local loin, h = R.degagement(x, z), R.hauteur(x, z)
		if loin > 3 and loin < 45 and h > 5 and R.pente(x, z) < 0.6 then
			pose += 1
			local buche = piece(
				"Buche",
				Vector3.new(6, 1.5, 1.5),
				CFrame.new(x, h + 0.7, z) * CFrame.Angles(0, a * 3, 0),
				Color3.fromRGB(128, 92, 62),
				Enum.Material.Wood,
				ctx.jeu
			)
			buche.Shape = Enum.PartType.Cylinder
			ctx.invite(
				buche,
				{ fr = "Ramasser", en = "Pick up", objetFr = "Bûche", objetEn = "Log", duree = 0.3, distance = 10 },
				function(s)
					local place = M.capacite(ctx, s) - s.bois
					if place <= 0 then
						return ctx.noter(
							s,
							"Sac plein : nourris le feu 🔥",
							"Backpack full: feed the fire 🔥",
							"mal"
						)
					end
					local pris = math.min(place, 1 + ctx.niveau(s, "hache"))
					s.bois += pris
					ctx.signaler(s, "buche", pris)
					s.change = true
					buche.Parent = nil
					task.delay(REPOUSSE, function()
						buche.Parent = ctx.jeu
					end)
				end
			)
		end
	end
	M.bois = pose
end

local function perdreCampeurs()
	E.secourus = 0
	for _, c in E.campeurs do
		c.secouru = false
		c.modele.PrimaryPart.CFrame = c.perdu
		c.invite.Enabled = true
	end
end

function M.demarrer(ctx)
	E.reste = ctx.def.jeu.jour
	E.bete = ctx.montures.bete:Clone()
	E.hauteurBete = E.bete.PrimaryPart.CFrame.Position.Y
	E.foyer = ctx.jeu.Feu
	E.centre = E.foyer.CFrame.Position
	semer(ctx)
	E.chantiers = {}
	for _, c in M.CHANTIERS do
		local dossier = ctx.jeu.Chantiers
		E.chantiers[c.cle] = dossier[c.cle]
		ctx.invite(dossier["Panneau" .. c.cle], {
			fr = "Donner mes bûches",
			en = "Give my logs",
			objetFr = c.fr,
			objetEn = c.en,
			duree = 0.4,
			distance = 11,
		}, function(s)
			donner(ctx, s, c)
		end)
	end
	montrerChantiers(ctx)
	ctx.invite(E.foyer, {
		fr = "Nourrir le feu",
		en = "Feed the fire",
		objetFr = "Feu de camp",
		objetEn = "Campfire",
		duree = 0.3,
		distance = 15,
	}, function(s)
		if s.bois == 0 then
			return ctx.noter(s, "Trouve des bûches dans la forêt 🪵", "Find logs in the forest 🪵", "mal")
		end
		local gain = ctx.gagner(s, s.bois * 2, "bois")
		E.feu = math.min(100, E.feu + s.bois * BUCHE)
		ctx.noter(s, `🔥 +{s.bois * BUCHE} — merci ! +{gain}`, `🔥 +{s.bois * BUCHE} — thanks! +{gain}`, "bien")
		s.bois = 0
		ctx.signaler(s, "feu", 1)
		tous(ctx)
	end)
	for _, l in ctx.def.lieux do
		local sol = Vector3.new(l.x, l.y, l.z)
		if l.campeur then
			local modele = ctx.montures["campeur" .. l.campeur]:Clone()
			local perdu = CFrame.new(sol + Vector3.new(l.r * 0.5, 0, l.r * 0.3)) * modele.PrimaryPart.CFrame
			local c = { modele = modele, perdu = perdu, numero = l.campeur }
			modele.PrimaryPart.CFrame = perdu
			modele.Parent = ctx.jeu
			c.invite = ctx.invite(modele.PrimaryPart, {
				fr = "Secourir",
				en = "Rescue",
				objetFr = "Campeur perdu",
				objetEn = "Lost camper",
				duree = 1.5,
				distance = 12,
			}, function(s)
				if c.secouru then
					return
				end
				c.secouru = true
				c.invite.Enabled = false
				E.secourus += 1
				ctx.signaler(s, "campeur", 1)
				local a = l.campeur * 1.5
				local x, z = E.centre.X + math.cos(a) * 17, E.centre.Z + math.sin(a) * 17
				modele.PrimaryPart.CFrame = CFrame.new(x, ctx.R.hauteur(x, z), z)
					* CFrame.Angles(0, -a + math.pi / 2, 0)
					* ctx.montures["campeur" .. l.campeur].PrimaryPart.CFrame
				for _, t in ctx.sessions do
					if t.pret then
						ctx.gagner(t, if t == s then 80 else 40, "campeur")
					end
				end
				ctx.noter(
					nil,
					`🙌 {s.joueur.Name} a sauvé un campeur ({E.secourus}/4) ! Il aide à nourrir le feu`,
					`🙌 {s.joueur.Name} rescued a camper ({E.secourus}/4)! They help feed the fire`,
					"rare"
				)
				tous(ctx)
			end)
			table.insert(E.campeurs, c)
		elseif l.butin then
			local coffre = piece(
				"Coffre",
				Vector3.new(4.4, 3, 3),
				CFrame.new(sol + Vector3.new(-l.r * 0.45, 1.5, l.r * 0.4)),
				Color3.fromRGB(126, 84, 48),
				Enum.Material.WoodPlanks,
				ctx.jeu
			)
			local k = { piece = coffre }
			k.invite = ctx.invite(
				coffre,
				{ fr = "Ouvrir", en = "Open", objetFr = "Coffre", objetEn = "Chest", duree = 0.8, distance = 11 },
				function(s)
					if k.vide then
						return
					end
					k.vide = true
					k.invite.Enabled = false
					coffre.Color = Color3.fromRGB(70, 54, 42)
					s.bois = math.min(M.capacite(ctx, s), s.bois + 3)
					local gain = ctx.gagner(s, 25 + 12 * E.nuit, "coffre")
					ctx.signaler(s, "coffre", 1)
					ctx.noter(s, `🎁 +{gain} et des bûches`, `🎁 +{gain} and some logs`, "bien")
					s.change = true
				end
			)
			table.insert(E.coffres, k)
		end
	end
end

function M.entrer(_, s)
	s.bois = 0
	s.donnees.record = s.donnees.record or 0
	s.present = E.phase == "jour"
end

function M.mort(ctx, s)
	s.bois = 0
	s.present = false
	s.change = true
	ctx.noter(s, "La Bête t'a eu… Tu reviens au camp", "The Beast got you… Back to camp", "mal")
end

function M.apparition(ctx, s)
	local a = (s.joueur.UserId % 12) * math.pi / 6
	local x, z = E.centre.X + math.cos(a) * 22, E.centre.Z + math.sin(a) * 22
	return CFrame.new(x, ctx.R.hauteur(x, z) + 4, z)
end

function M.objectif(ctx, s)
	if E.phase == "nuit" then
		return `NUIT {E.nuit} — reste dans la lumière du feu !`, `NIGHT {E.nuit} — stay in the firelight!`
	elseif s.bois >= M.capacite(ctx, s) or (s.bois > 0 and E.feu < 45) then
		return "Rapporte le bois au feu 🔥", "Bring the wood to the fire 🔥"
	elseif E.feu < 60 then
		return "Ramasse des bûches avant la nuit 🪵", "Collect logs before nightfall 🪵"
	elseif E.secourus < #E.campeurs then
		return `Retrouve les campeurs perdus ({E.secourus}/{#E.campeurs})`,
			`Find the lost campers ({E.secourus}/{#E.campeurs})`
	end
	return "Fouille les coffres, améliore ton matériel", "Search the chests, upgrade your gear"
end

function M.fiche(_, s)
	local g = M.genre(E.nuit)
	local NOMS = {
		calme = { "nuit ordinaire", "ordinary night" },
		brume = { "brume, prime ×1,5", "fog, ×1.5 reward" },
		etoiles = { "nuit étoilée, Bête distraite", "starry night, distracted Beast" },
		rouge = { "LUNE ROUGE, prime ×2", "RED MOON, ×2 reward" },
	}
	local lignes = {
		{
			cle = "Nuit",
			fr = `🌙 Nuit {E.nuit} : {NOMS[g][1]}`,
			en = `🌙 Night {E.nuit}: {NOMS[g][2]}`,
			basFr = `Ton record : {s.donnees.record} nuit(s)`,
			basEn = `Your best: {s.donnees.record} night(s)`,
		},
	}
	for _, c in M.CHANTIERS do
		local n = E.bois[c.cle] or 0
		table.insert(lignes, {
			cle = c.cle,
			fr = `{c.icone} {c.fr}  ·  {n}/{c.bois} 🪵`,
			en = `{c.icone} {c.en}  ·  {n}/{c.bois} 🪵`,
			basFr = `{c.effetFr}. Panneau près du feu`,
			basEn = `{c.effetEn}. Sign near the fire`,
			part = n / c.bois,
		})
	end
	return { lignes = lignes }
end

function M.jauges(ctx, s)
	return {
		{ icone = "🔥", valeur = math.floor(E.feu), max = 100 },
		{
			icone = if E.phase == "jour" then "☀️" else "🌙",
			valeur = math.ceil(E.reste),
			max = if E.phase == "jour" then ctx.def.jeu.jour else ctx.def.jeu.nuit,
		},
		{ icone = "🪵", valeur = s.bois, max = M.capacite(ctx, s) },
	}
end

local function tomberLaNuit(ctx)
	E.phase, E.reste = "nuit", ctx.def.jeu.nuit
	local a = ctx.hasard:NextNumber(0, math.pi * 2)
	local x, z = E.centre.X + math.cos(a) * 320, E.centre.Z + math.sin(a) * 320
	E.bete.PrimaryPart.CFrame = CFrame.new(x, ctx.R.hauteur(x, z) + E.hauteurBete, z)
	E.bete.Parent = ctx.jeu
	E.morsure = 0
	for _, s in ctx.sessions do
		s.present = s.pret and ctx.vivant(s)
	end
	E.genre = M.genre(E.nuit)
	local g = M.NUITS[E.genre]
	ctx.monde:SetAttribute("NuitSpeciale", E.genre)
	if g.meteo then
		ctx.systemes.Ciel.changer(ctx, g.meteo)
	end
	ctx.noter(nil, (string.gsub(g.fr, "{n}", E.nuit)), (string.gsub(g.en, "{n}", E.nuit)), "mal")
	tous(ctx)
end

local function lever(ctx)
	E.bete.Parent = nil
	local eteint = E.feu <= 0
	local prime = M.NUITS[E.genre or "calme"].prime
	ctx.monde:SetAttribute("NuitSpeciale", nil)
	if M.NUITS[E.genre or "calme"].meteo then
		ctx.systemes.Ciel.changer(ctx, "clair")
	end
	for _, s in ctx.sessions do
		if s.pret then
			if s.present and not eteint then
				s.donnees.record = math.max(s.donnees.record, E.nuit)
				local gain = ctx.gagner(s, (25 + 15 * E.nuit) * prime, "nuit")
				ctx.signaler(s, "nuit", 1)
				ctx.noter(
					s,
					`🌅 Nuit {E.nuit} survécue ! +{gain}`,
					`🌅 You survived night {E.nuit}! +{gain}`,
					"rare"
				)
			end
		end
	end
	E.phase, E.reste = "jour", ctx.def.jeu.jour
	if eteint then
		E.nuit, E.feu = 1, 60
		ctx.noter(
			nil,
			"Le feu s'est éteint : l'aventure recommence à la nuit 1",
			"The fire went out: back to night 1",
			"mal"
		)
		perdreCampeurs()
		table.clear(E.bois)
		montrerChantiers(ctx)
	else
		E.nuit += 1
		if E.secourus == #E.campeurs and E.nuit % 3 == 0 then
			perdreCampeurs()
			ctx.noter(nil, "De nouveaux campeurs se sont perdus…", "More campers got lost…", "mal")
		end
	end
	for _, k in E.coffres do
		k.vide = false
		k.invite.Enabled = true
		k.piece.Color = Color3.fromRGB(126, 84, 48)
	end
	tous(ctx)
end

local function chasser(ctx, dt)
	local p = E.bete.PrimaryPart
	local ici = p.CFrame.Position
	local surete = M.rayon()
	local cible, mieux = nil, math.huge
	for _, s in ctx.sessions do
		if s.pret and ctx.vivant(s) then
			local racine = ctx.racine(s)
			if racine and (racine.CFrame.Position - E.centre).Magnitude > surete then
				local d = (racine.CFrame.Position - ici).Magnitude
				if d < mieux then
					cible, mieux = s, d
				end
			end
		end
	end
	E.morsure -= dt
	local but, vitesse
	if cible then
		but = ctx.racine(cible).CFrame.Position
		vitesse = math.min(29, 15 + E.nuit * 0.8)
		if mieux < 50 then
			vitesse *= 1 - 0.08 * ctx.niveau(cible, "lampe")
		end
		if mieux < 9 and E.morsure <= 0 then
			E.morsure = CADENCE
			cible.joueur.Character:FindFirstChildOfClass("Humanoid"):TakeDamage(DEGATS)
		end
	else -- rôde à la limite de la lumière
		local a = os.clock() * 0.12
		but = E.centre + Vector3.new(math.cos(a), 0, math.sin(a)) * (surete + 26)
		vitesse = 12
	end
	vitesse *= M.NUITS[E.genre or "calme"].bete * (if M.bati("Tour") then 0.88 else 1)
	local vers = Vector3.new(but.X - ici.X, 0, but.Z - ici.Z)
	if vers.Magnitude > 4 then
		local q = ici + vers.Unit * math.min(vers.Magnitude - 3, vitesse * dt)
		local d = Vector3.new(q.X - E.centre.X, 0, q.Z - E.centre.Z)
		if d.Magnitude < surete + 4 then -- repoussée par la lumière
			q = E.centre + (if d.Magnitude > 0.1 then d.Unit else Vector3.new(1, 0, 0)) * (surete + 4)
		end
		local y = ctx.R.hauteur(q.X, q.Z) + E.hauteurBete
		p.CFrame = CFrame.lookAt(Vector3.new(q.X, y, q.Z), Vector3.new(but.X, y, but.Z))
	end
end

function M.pas(ctx, dt)
	local joueurs = 0
	for _, s in ctx.sessions do
		joueurs += if s.pret then 1 else 0
	end
	if joueurs == 0 then
		return -- personne : le temps s'arrête
	end
	local J = ctx.def.jeu
	E.reste -= dt
	-- le feu tient environ un jour et demi ; plus de joueurs = il brûle un peu plus vite
	local usure = 100 / ((J.jour + J.nuit) * 0.85) * (1 + 0.2 * (joueurs - 1)) * (1 - 0.12 * E.secourus)
	usure *= if M.bati("Abri") then 0.75 else 1
	E.feu = math.max(0, E.feu - usure * dt)
	local Lighting = game:GetService("Lighting")
	if E.phase == "jour" then
		Lighting.ClockTime = 18.4 - 11 * math.max(0, E.reste) / J.jour
	else
		Lighting.ClockTime = (19.4 + 10 * (1 - math.max(0, E.reste) / J.nuit)) % 24
	end
	local flamme = E.foyer:FindFirstChildOfClass("PointLight")
	if flamme then
		flamme.Range, flamme.Brightness = math.min(60, M.rayon()), if E.feu > 0 then 1 + E.feu / 60 else 0
	end
	E.foyer.Transparency = if E.feu > 0 then 0 else 1
	for _, e in E.foyer:GetChildren() do
		if e:IsA("ParticleEmitter") then
			e.Enabled = E.feu > 0
		end
	end
	if E.phase == "nuit" then
		chasser(ctx, dt)
	end
	if E.reste <= 0 then
		if E.phase == "jour" then
			tomberLaNuit(ctx)
		else
			lever(ctx)
		end
	end
	M.temps = (M.temps or 0) + dt
	if M.temps >= 1 then
		M.temps = 0
		local vue = E.phase == "nuit" and M.bati("Tour") and E.bete.PrimaryPart.CFrame.Position
		for _, s in ctx.sessions do -- du haut de la tour, on voit venir la Bête
			if s.pret then
				ctx.repere(s, "bete", vue and vue + Vector3.new(0, 10, 0) or nil, "La Bête", "The Beast")
			end
		end
		tous(ctx)
	end
end

return M
