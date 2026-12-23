--[[
	Mode « Vie en ville » : choisir sa maison, un métier, une voiture. Chaque métier donne
	des missions en ville, un salaire régulier, et rien n'oblige à travailler : on joue libre.
]]

local M = { gainLieu = 20, renaissance = 9000 }

local SALAIRE = 60 -- secondes entre deux salaires
local PAUSE = 5 -- secondes entre deux missions
local BONUS_MAIRIE = 600

M.ameliorations = {
	{
		cle = "monture",
		icone = "🚗",
		nom = "Voiture",
		nomEn = "Car",
		max = 6,
		base = 150,
		facteur = 2,
		effet = function(n)
			return `Vitesse {62 + n * 7}`, `Speed {62 + n * 7}`
		end,
	},
	{
		cle = "metier",
		icone = "💼",
		nom = "Promotion",
		nomEn = "Promotion",
		max = 15,
		base = 80,
		facteur = 1.45,
		effet = function(n)
			return `Salaire et missions +{n * 25} %`, `Salary and jobs +{n * 25}%`
		end,
	},
	{
		cle = "vitesse",
		icone = "👟",
		nom = "Baskets",
		nomEn = "Sneakers",
		max = 8,
		base = 40,
		facteur = 1.7,
		effet = function(n)
			return `Vitesse {math.floor(18 + n * 1.5)}`, `Speed {math.floor(18 + n * 1.5)}`
		end,
	},
}

-- Ajouts à sa maison : gardés d'une partie à l'autre, posés sur la maison choisie.
M.DECORS = {
	{ cle = "fleurs", icone = "🌷", fr = "Parterres de fleurs", en = "Flower beds", prix = 120 },
	{ cle = "allee", icone = "🏮", fr = "Allée de lanternes", en = "Lantern path", prix = 260 },
	{ cle = "barbecue", icone = "🍔", fr = "Coin barbecue", en = "Barbecue corner", prix = 520 },
	{ cle = "trampoline", icone = "🤸", fr = "Trampoline", en = "Trampoline", prix = 900 },
	{ cle = "balancoire", icone = "🎠", fr = "Balançoires", en = "Swings", prix = 1400 },
	{ cle = "toboggan", icone = "🎢", fr = "Toboggan de piscine", en = "Pool slide", prix = 2200 },
	{ cle = "kiosque", icone = "🎪", fr = "Kiosque", en = "Gazebo", prix = 3600 },
	{ cle = "fontaine", icone = "⛲", fr = "Fontaine dorée", en = "Golden fountain", prix = 6000 },
}
M.CONFORT = 0.03 -- chaque ajout : +3 % de gains

M.MISSIONS = {
	livreur = {
		chez = true,
		fr = "Livre le colis 📦",
		en = "Deliver the parcel 📦",
		finFr = "Colis livré",
		finEn = "Parcel delivered",
		gain = 22,
		duree = 0.5,
	},
	boulanger = {
		chez = true,
		fr = "Apporte le pain chaud 🥐",
		en = "Bring the fresh bread 🥐",
		finFr = "Client ravi",
		finEn = "Happy customer",
		gain = 22,
		duree = 0.5,
	},
	pompier = {
		chez = true,
		feu = true,
		fr = "Au feu ! Éteins la maison 🔥",
		en = "Fire! Put it out 🔥",
		finFr = "Incendie éteint",
		finEn = "Fire extinguished",
		gain = 34,
		duree = 4,
	},
	medecin = {
		fr = "Un passant est blessé 🩹",
		en = "Someone is hurt 🩹",
		finFr = "Patient soigné",
		finEn = "Patient healed",
		gain = 28,
		duree = 2.5,
	},
	police = {
		fr = "Attrape le voleur 🚨",
		en = "Catch the thief 🚨",
		finFr = "Voleur arrêté",
		finEn = "Thief arrested",
		gain = 28,
		duree = 1,
	},
	taxi = { -- un client sur le trottoir, puis sa maison
		fr = "Un client t'attend au bord de la rue 🚕",
		en = "A passenger is waiting by the street 🚕",
		suite = {
			chez = true,
			fr = "Dépose ton client chez lui 🏠",
			en = "Drop your passenger home 🏠",
			duree = 0.3,
		},
		finFr = "Client déposé",
		finEn = "Passenger dropped off",
		gain = 30,
		duree = 0.6,
	},
	facteur = { -- trois boîtes aux lettres d'affilée
		chez = true,
		fr = "Distribue le courrier : trois maisons ✉️",
		en = "Deliver the mail: three houses ✉️",
		suite = {
			chez = true,
			fois = 2,
			fr = "Boîte aux lettres suivante ✉️",
			en = "Next mailbox ✉️",
			duree = 0.3,
		},
		finFr = "Tournée finie",
		finEn = "Mail round done",
		gain = 34,
		duree = 0.3,
	},
	jardinier = {
		chez = true,
		fr = "Arrose le jardin 🌻",
		en = "Water the garden 🌻",
		finFr = "Jardin fleuri",
		finEn = "Garden in bloom",
		gain = 30,
		duree = 3,
	},
}

-- Peintures gratuites pour sa maison et sa voiture ; la première garde la couleur d'origine.
M.PEINTURES = {
	{ "D'origine", "Original" },
	{ "Blanc nacré", "Pearl white", { 244, 242, 236 } },
	{ "Rouge cerise", "Cherry red", { 196, 58, 54 } },
	{ "Bleu lagon", "Lagoon blue", { 74, 150, 196 } },
	{ "Vert sauge", "Sage green", { 142, 170, 128 } },
	{ "Jaune soleil", "Sunny yellow", { 240, 200, 92 } },
	{ "Rose poudré", "Dusty pink", { 230, 164, 172 } },
	{ "Violet prune", "Plum purple", { 118, 84, 140 } },
	{ "Noir minuit", "Midnight black", { 44, 46, 54 } },
}

local function peindre(modele, nom, k)
	local c = M.PEINTURES[k] and M.PEINTURES[k][3]
	for _, p in modele:GetDescendants() do
		if p:IsA("BasePart") and p.Name == nom then
			local origine = p:GetAttribute("Origine")
			if not origine then
				origine = p.Color
				p:SetAttribute("Origine", origine)
			end
			p.Color = if c then Color3.fromRGB(c[1], c[2], c[3]) else origine
		end
	end
end

function M.enSelle(_, s)
	peindre(s.monture, "Caisse", s.donnees.couleurs.voiture)
end

local maisons = {}

local function multiplicateur(ctx, s)
	return 1 + 0.25 * ctx.niveau(s, "metier")
end

local function etiquette(perso, texte, couleur)
	local ancienne = perso:FindFirstChild("Metier")
	if ancienne then
		ancienne:Destroy()
	end
	local tete = perso:FindFirstChild("Head") or perso:FindFirstChild("HumanoidRootPart")
	local g = Instance.new("BillboardGui")
	g.Name = "Metier"
	g.Size, g.StudsOffset, g.MaxDistance = UDim2.fromScale(5, 1), Vector3.new(0, 2.6, 0), 90
	g.Adornee = tete
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
	t.Font, t.Text, t.TextColor3, t.TextStrokeTransparency = Enum.Font.FredokaOne, texte, couleur, 0.4
	t.Parent = g
	g.Parent = perso
end

local function finirMission(s)
	if s.mission then
		if s.mission.objet then
			s.mission.objet:Destroy()
		end
		if s.mission.maison then
			s.mission.maison.feu = nil
		end
		s.mission = nil
	end
	s.pause = PAUSE
end

local function afficherMetier(s)
	if s.metier and s.joueur.Character then
		local c = s.metier.couleur
		etiquette(
			s.joueur.Character,
			`{s.metier.icone} {s.metier.nom} · {s.metier.nomEn}`,
			Color3.fromRGB(c[1], c[2], c[3])
		)
	end
end

local function embaucher(ctx, s, metier)
	finirMission(s)
	ctx.repere(s, "mission", nil)
	if s.metier ~= metier then
		s.serie = 0
	end
	s.metier = metier
	s.donnees.metier = metier.cle
	ctx.signaler(s, "embauche", 1)
	s.salaire = SALAIRE
	afficherMetier(s)
	ctx.noter(s, `{metier.icone} Te voilà {metier.nom} !`, `{metier.icone} You're now a {metier.nomEn}!`, "bien")
	s.change = true
end

local function amenager(ctx, m, s)
	for _, o in m.decors or {} do
		o:Destroy()
	end
	m.decors, m.trampoline = {}, nil
	peindre(m.dossier, "Mur", if s then s.donnees.couleurs.maison else 1)
	if not s then
		return
	end
	local base = CFrame.new(m.dossier:GetAttribute("Base")) * CFrame.Angles(0, m.dossier:GetAttribute("Cap"), 0)
	for _, d in M.DECORS do
		if s.donnees.decors[d.cle] then
			local o = ctx.montures["decor_" .. d.cle]:Clone()
			o.PrimaryPart.CFrame = base * o.PrimaryPart.CFrame
			o.Parent = m.dossier
			table.insert(m.decors, o)
			if d.cle == "trampoline" then
				m.trampoline = base * M.TRAMPOLINE
			end
		end
	end
end
M.TRAMPOLINE = Vector3.new(21, 2, -2) -- même endroit que le modèle (voir decor.luau)

local function confort(ctx, s)
	local n = ctx.compter(s.donnees.decors)
	s.bonus.maison = if s.maison and n > 0 then 1 + M.CONFORT * n else nil
end

local function changerCouleur(ctx, s, quoi)
	if quoi == "maison" and not s.maison then
		return ctx.noter(s, "Choisis d'abord une maison 🏠", "Pick a house first 🏠", "mal")
	end
	local k = s.donnees.couleurs[quoi] % #M.PEINTURES + 1
	s.donnees.couleurs[quoi] = k
	if quoi == "maison" then
		peindre(s.maison.dossier, "Mur", k)
	elseif s.monture then
		M.enSelle(ctx, s)
	end
	ctx.noter(s, `🎨 {M.PEINTURES[k][1]}`, `🎨 {M.PEINTURES[k][2]}`, "bien")
	s.change = true
end

function M.action(ctx, s, action, argument)
	if action == "peindre" and (argument == "maison" or argument == "voiture") then
		return changerCouleur(ctx, s, argument)
	elseif action ~= "decorer" or type(argument) ~= "string" then
		return
	end
	for _, d in M.DECORS do
		if d.cle == argument and not s.donnees.decors[d.cle] then
			if not s.maison then
				return ctx.noter(s, "Choisis d'abord une maison 🏠", "Pick a house first 🏠", "mal")
			elseif not ctx.API.depenserMonnaie(s.joueur, d.prix, "decor_" .. d.cle) then
				return ctx.noter(s, `Il te faut {d.prix} pour ça`, `You need {d.prix} for that`, "mal")
			end
			s.donnees.decors[d.cle] = true
			amenager(ctx, s.maison, s)
			confort(ctx, s)
			ctx.signaler(s, "decor", 1)
			ctx.noter(
				s,
				`{d.icone} {d.fr} : chez toi, c'est plus beau !`,
				`{d.icone} {d.en}: your place looks better!`,
				"rare"
			)
			s.change = true
		end
	end
end

function M.fiche(ctx, s)
	local n = ctx.compter(s.donnees.decors)
	local lignes = {
		{
			cle = "Maison",
			fr = if s.maison then `🏠 Maison n° {s.maison.numero}` else "🏠 Pas encore de maison",
			en = if s.maison then `🏠 House {s.maison.numero}` else "🏠 No house yet",
			basFr = `Confort : gains +{math.floor(n * M.CONFORT * 100 + 0.5)} % quand tu as une maison`,
			basEn = `Comfort: earnings +{math.floor(n * M.CONFORT * 100 + 0.5)}% while you own a house`,
			part = n / #M.DECORS,
		},
	}
	for _, x in
		{
			{ "maison", "🎨 Murs de ma maison", "🎨 My house walls" },
			{ "voiture", "🎨 Ma voiture", "🎨 My car" },
		}
	do
		local p = M.PEINTURES[s.donnees.couleurs[x[1]]]
		table.insert(lignes, {
			cle = "Peinture_" .. x[1],
			fr = x[2],
			en = x[3],
			basFr = `{p[1]}. Gratuit, autant de fois que tu veux`,
			basEn = `{p[2]}. Free, as often as you like`,
			boutonFr = "Changer",
			boutonEn = "Change",
			action = "peindre",
			argument = x[1],
		})
	end
	for _, d in M.DECORS do
		local eu = s.donnees.decors[d.cle]
		table.insert(lignes, {
			cle = d.cle,
			fr = `{d.icone} {d.fr}`,
			en = `{d.icone} {d.en}`,
			basFr = if eu then "Installé" else "Gardé même si tu déménages",
			basEn = if eu then "Installed" else "Kept even if you move",
			boutonFr = if eu then "✅" else tostring(d.prix),
			boutonEn = if eu then "✅" else tostring(d.prix),
			action = if eu then nil else "decorer",
			argument = d.cle,
		})
	end
	return { lignes = lignes }
end

local function sInstaller(ctx, s, m)
	if m.proprietaire == s then
		return ctx.noter(s, "Tu es chez toi 🏠", "This is your home 🏠", "bien")
	elseif m.proprietaire then
		return ctx.noter(
			s,
			`C'est la maison de {m.proprietaire.joueur.Name}`,
			`This is {m.proprietaire.joueur.Name}'s house`,
			"mal"
		)
	end
	if s.maison then
		s.maison.proprietaire = nil
		s.maison.texte.Text = "À prendre · Free"
		amenager(ctx, s.maison, nil)
	end
	s.maison, m.proprietaire = m, s
	amenager(ctx, m, s)
	confort(ctx, s)
	ctx.signaler(s, "maison", 1)
	m.texte.Text = `🏠 {s.joueur.Name}`
	ctx.noter(s, `🏠 Maison n° {m.numero} : c'est chez toi !`, `🏠 House {m.numero} is yours!`, "rare")
	s.change = true
end

function M.demarrer(ctx)
	local ville = ctx.monde.Ville
	for _, d in ville.Maisons:GetChildren() do
		local m = { dossier = d, porte = d:GetAttribute("Porte"), numero = d:GetAttribute("Numero"), foyer = d.Foyer }
		local g = Instance.new("BillboardGui")
		g.Size, g.StudsOffset, g.MaxDistance = UDim2.fromScale(9, 1.6), Vector3.new(0, 3, 0), 110
		m.texte = Instance.new("TextLabel")
		m.texte.Size, m.texte.BackgroundTransparency, m.texte.TextScaled = UDim2.fromScale(1, 1), 1, true
		m.texte.Font, m.texte.Text, m.texte.TextColor3 =
			Enum.Font.FredokaOne, "À prendre · Free", Color3.fromRGB(255, 255, 255)
		m.texte.TextStrokeTransparency = 0.4
		m.texte.Parent = g
		g.Parent = d.Boite
		ctx.invite(d.Boite, {
			fr = "S'installer",
			en = "Move in",
			objetFr = `Maison {m.numero}`,
			objetEn = `House {m.numero}`,
			duree = 0.5,
		}, function(s)
			sInstaller(ctx, s, m)
		end)
		maisons[m.numero] = m
	end
	M.maisons = maisons
	local metiers = {}
	for _, metier in ctx.def.jeu.metiers do
		metiers[metier.cle] = metier
	end
	M.metiers = metiers
	for _, borne in ville.Batiments:GetChildren() do
		local service = borne:GetAttribute("Service")
		if metiers[service] then
			local metier = metiers[service]
			ctx.invite(borne, {
				fr = "Travailler ici",
				en = "Work here",
				objetFr = metier.nom,
				objetEn = metier.nomEn,
				duree = 0.4,
				distance = 14,
			}, function(s)
				embaucher(ctx, s, metier)
			end)
		elseif service == "mairie" then
			ctx.invite(borne, {
				fr = "Prime d'habitant",
				en = "Citizen bonus",
				objetFr = "Mairie",
				objetEn = "City Hall",
				duree = 0.4,
				distance = 14,
			}, function(s)
				local reste = BONUS_MAIRIE - (os.time() - (s.donnees.prime or 0))
				if reste > 0 then
					local minutes = math.ceil(reste / 60)
					return ctx.noter(s, `Reviens dans {minutes} min`, `Come back in {minutes} min`, "mal")
				end
				s.donnees.prime = os.time()
				local gain = ctx.gagner(s, 60 * multiplicateur(ctx, s), "prime")
				ctx.noter(s, `🏛️ Prime d'habitant +{gain}`, `🏛️ Citizen bonus +{gain}`, "bien")
			end)
		elseif service == "marche" then
			ctx.invite(borne, {
				fr = "Goûter (10) : cours plus vite",
				en = "Snack (10): run faster",
				objetFr = "Marché",
				objetEn = "Market",
				duree = 0.4,
				distance = 14,
			}, function(s)
				if s.elan or not ctx.API.depenserMonnaie(s.joueur, 10, "gouter") then
					return ctx.noter(s, "Pas maintenant", "Not right now", "mal")
				end
				s.elan, s.facteur = 60, 1.4
				ctx.ajusterVitesse(s)
				ctx.noter(s, "🍎 Plein d'énergie pendant 1 min !", "🍎 Full of energy for 1 min!", "bien")
			end)
		elseif service == "voitures" then
			ctx.invite(borne, {
				fr = "Prendre ma voiture",
				en = "Take my car",
				objetFr = "Garage",
				objetEn = "Garage",
				duree = 0.3,
				distance = 14,
			}, function(s)
				ctx.noter(
					s,
					"Touche 🚗 à droite de l'écran, partout en ville",
					"Tap 🚗 on the right side, anywhere in town",
					"bien"
				)
			end)
		end
	end
end

function M.entrer(_, s)
	s.metier = M.metiers[s.donnees.metier]
	s.donnees.decors = s.donnees.decors or {}
	local c = s.donnees.couleurs or {}
	s.donnees.couleurs = {
		maison = if M.PEINTURES[c.maison] then c.maison else 1,
		voiture = if M.PEINTURES[c.voiture] then c.voiture else 1,
	}
	s.pause, s.salaire = PAUSE, SALAIRE
end

function M.sortir(ctx, s)
	finirMission(s)
	if s.maison then
		amenager(ctx, s.maison, nil)
		s.maison.proprietaire = nil
		s.maison.texte.Text = "À prendre · Free"
	end
end

function M.apparition(_, s)
	return s.maison and CFrame.new(s.maison.porte + Vector3.new(0, 3, 0))
end

function M.apparu(_, s)
	afficherMetier(s)
end

function M.objectif(_, s)
	if s.mission then
		return s.mission.fr, s.mission.en
	elseif not s.maison then
		return "Choisis une maison libre (boîte aux lettres rouge) 🏠", "Pick a free house (red mailbox) 🏠"
	elseif not s.metier then
		return "Trouve un métier autour de la place 💼", "Get a job around the square 💼"
	end
	return "Une mission arrive… ou profite de la ville 🌴", "A job is coming… or just enjoy the city 🌴"
end

-- `etape` : suite d'une mission en plusieurs arrêts (taxi, facteur).
local function nouvelleMission(ctx, s, etape)
	local t = etape or M.MISSIONS[s.metier.cle]
	local mission = { reste = t.duree, fr = t.fr, en = t.en }
	if etape then
		mission.suites = s.mission.suites - 1
	else
		mission.suites = if t.suite then t.suite.fois or 1 else 0
	end
	if t.chez then
		local m
		for _ = 1, 20 do
			m = maisons[ctx.hasard:NextInteger(1, #maisons)]
			-- jamais là où le joueur se tient déjà : l'étape serait finie avant d'être lue
			if m ~= s.maison and not (t.feu and m.feu) and ctx.distance(s, m.porte) > 40 then
				break
			end
		end
		mission.point, mission.maison = m.porte, if t.feu then m else nil
		if t.feu then
			m.feu = s
			local flamme = Instance.new("Fire")
			flamme.Size, flamme.Heat = 24, 14
			flamme.Parent = m.foyer
			mission.objet = flamme
		end
	else -- quelqu'un sur un trottoir
		local x = -390 + 156 * ctx.hasard:NextInteger(0, 5) + 17
		local z = ctx.hasard:NextInteger(-360, 360)
		local modele = ctx.montures[if s.metier.cle == "police" then "voleur" else "passant"]:Clone()
		modele.PrimaryPart.CFrame = CFrame.new(x, 14.8, z) * modele.PrimaryPart.CFrame
		modele.Parent = ctx.jeu
		mission.point, mission.objet = Vector3.new(x, 16, z), modele
	end
	local racine = ctx.racine(s)
	mission.trajet = if racine then (racine.CFrame.Position - mission.point).Magnitude else 100
	mission.debut = os.clock()
	if etape then
		mission.trajet += s.mission.trajet
		mission.debut = s.mission.debut
	end
	s.mission = mission
	ctx.repere(s, "mission", mission.point + Vector3.new(0, 14, 0), t.fr, t.en)
	ctx.noter(s, t.fr, t.en, "rare")
	s.change = true
end

-- Temps en dessous duquel le client laisse un pourboire : à l'aise en voiture, juste en courant.
function M.tempsVif(trajet, t)
	local arrets = if t.suite then (t.suite.fois or 1) * t.suite.duree else 0
	return 7 + trajet / 26 + t.duree + arrets
end

function M.pas(ctx, dt)
	for _, s in ctx.sessions do
		if s.pret and ctx.vivant(s) then
			s.saut = math.max(0, (s.saut or 0) - dt)
			if s.saut <= 0 then
				for _, m in maisons do
					if m.trampoline and ctx.distance(s, m.trampoline) < 4.6 then
						s.saut = 0.8
						ctx.systemes.Garde.elan(s, 100, 3)
						ctx.envoyer(s, { type = "rebond", force = 95 })
						break
					end
				end
			end
			if s.elan then
				s.elan -= dt
				if s.elan <= 0 then
					s.elan, s.facteur = nil, nil
					ctx.ajusterVitesse(s)
				end
			end
			if s.metier then
				s.salaire -= dt
				if s.salaire <= 0 then
					s.salaire = SALAIRE
					local paie = s.metier.salaire * multiplicateur(ctx, s) * ctx.achat(s, "salaire")
					local gain = ctx.gagner(s, paie, "salaire")
					ctx.signaler(s, "salaire", 1)
					ctx.noter(s, `💵 Salaire +{gain}`, `💵 Salary +{gain}`, "bien")
				end
				if s.mission then
					if ctx.distance(s, s.mission.point) < 14 then
						s.mission.reste -= dt
						local t = M.MISSIONS[s.metier.cle]
						if s.mission.reste <= 0 and s.mission.suites > 0 then
							if s.mission.objet then
								s.mission.objet:Destroy()
							end
							nouvelleMission(ctx, s, t.suite)
						elseif s.mission.reste <= 0 then
							-- payé selon le trajet, plafonné : un long détour n'est pas un trésor
							-- pourboire si on n'a pas traîné ; série de missions : +4 % chacune, jusqu'à +40 %
							local mis = os.clock() - s.mission.debut
							local rapide = mis <= M.tempsVif(s.mission.trajet, t)
							s.serie = (s.serie or 0) + 1
							local prime = 1 + math.min(0.4, 0.04 * (s.serie - 1))
							local gain = ctx.gagner(
								s,
								(t.gain + math.min(700, s.mission.trajet) * 0.05)
									* multiplicateur(ctx, s)
									* prime
									* (if rapide then 1.25 else 1),
								"mission"
							)
							if rapide then
								ctx.signaler(s, "vif", 1)
							end
							finirMission(s)
							ctx.signaler(s, "travail", 1)
							ctx.repere(s, "mission", nil)
							local fr = if rapide then " · pourboire 💨" else ""
							local en = if rapide then " · tip 💨" else ""
							if s.serie >= 3 then
								fr ..= ` · série {s.serie}`
								en ..= ` · streak {s.serie}`
							end
							ctx.noter(s, `✅ {t.finFr} +{gain}{fr}`, `✅ {t.finEn} +{gain}{en}`, "bien")
							s.change = true
						end
					end
				else
					s.pause -= dt
					if s.pause <= 0 then
						nouvelleMission(ctx, s)
					end
				end
			end
		end
	end
end

return M
