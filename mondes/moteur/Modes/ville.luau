--[[
	Mode « Vie en ville » : choisir sa maison, un métier, une voiture. Chaque métier donne
	des missions en ville, un salaire régulier, et rien n'oblige à travailler : on joue libre.
]]

local M = { gainLieu = 20 }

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
		facteur = 1.6,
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
}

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
		etiquette(s.joueur.Character, `{s.metier.icone} {s.metier.nomEn}`, Color3.fromRGB(c[1], c[2], c[3]))
	end
end

local function embaucher(ctx, s, metier)
	finirMission(s)
	ctx.repere(s, "mission", nil)
	s.metier = metier
	s.donnees.metier = metier.cle
	s.salaire = SALAIRE
	afficherMetier(s)
	ctx.noter(s, `{metier.icone} Te voilà {metier.nom} !`, `{metier.icone} You're now a {metier.nomEn}!`, "bien")
	s.change = true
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
	end
	s.maison, m.proprietaire = m, s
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
	s.pause, s.salaire = PAUSE, SALAIRE
end

function M.sortir(_, s)
	finirMission(s)
	if s.maison then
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
		local t = M.MISSIONS[s.metier.cle]
		return t.fr, t.en
	elseif not s.maison then
		return "Choisis une maison libre (boîte aux lettres rouge) 🏠", "Pick a free house (red mailbox) 🏠"
	elseif not s.metier then
		return "Trouve un métier autour de la place 💼", "Get a job around the square 💼"
	end
	return "Une mission arrive… ou profite de la ville 🌴", "A job is coming… or just enjoy the city 🌴"
end

local function nouvelleMission(ctx, s)
	local t = M.MISSIONS[s.metier.cle]
	local mission = { reste = t.duree }
	if t.chez then
		local m
		for _ = 1, 20 do
			m = maisons[ctx.hasard:NextInteger(1, #maisons)]
			if m ~= s.maison and not (t.feu and m.feu) then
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
	s.mission = mission
	ctx.repere(s, "mission", mission.point + Vector3.new(0, 14, 0), t.fr, t.en)
	ctx.noter(s, t.fr, t.en, "rare")
	s.change = true
end

function M.pas(ctx, dt)
	for _, s in ctx.sessions do
		if s.pret and ctx.vivant(s) then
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
					local gain = ctx.gagner(s, s.metier.salaire * multiplicateur(ctx, s), "salaire")
					ctx.noter(s, `💵 Salaire +{gain}`, `💵 Salary +{gain}`, "bien")
				end
				if s.mission then
					if ctx.distance(s, s.mission.point) < 14 then
						s.mission.reste -= dt
						if s.mission.reste <= 0 then
							local t = M.MISSIONS[s.metier.cle]
							-- payé selon le trajet, plafonné : un long détour n'est pas un trésor
							local gain = ctx.gagner(
								s,
								(t.gain + math.min(700, s.mission.trajet) * 0.05) * multiplicateur(ctx, s),
								"mission"
							)
							finirMission(s)
							ctx.repere(s, "mission", nil)
							ctx.noter(s, `✅ {t.finFr} +{gain}`, `✅ {t.finEn} +{gain}`, "bien")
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
