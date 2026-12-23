--[[
	Carnet d'aventure (client) : fiche des premiers pas, barre de niveau, et un panneau à onglets
	(missions, succès, titres, réglages, et ceux que d'autres scripts ajoutent avec O.onglet).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local joueur = Players.LocalPlayer
local messages = ReplicatedStorage:WaitForChild("MondeMessages")
local versServeur = messages:WaitForChild("VersServeur")
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local dire, creer, texte, arrondi = O.dire, O.creer, O.texte, O.arrondi

local MEDAILLES = { "🥉", "🥈", "🥇" }
local ecran = O.ecran("Carnet", 10)
local etat = nil
local onglet = "menu"
local onglets = O.onglets -- { ordre, cle, icone, fr, en, dessiner }, remplie par O.onglet (Outils)

--------------------------------------------------------------------------------
-- Niveau et premiers pas (en haut à gauche, sous la barre de Roblox)
--------------------------------------------------------------------------------

local barre = creer("TextButton", {
	Name = "Niveau",
	Size = UDim2.new(1, 0, 0, 22),
	LayoutOrder = 1,
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.3,
	Text = "",
	Visible = false,
	Parent = O.gauche(),
}, { arrondi(9) })
local plein = creer("Frame", {
	Name = "Plein",
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = O.BLEU,
	BackgroundTransparency = 0.35,
	Parent = barre,
}, { arrondi(9) })
local niveau = texte({ Name = "Texte", Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 3, Parent = barre }, 15)

local guide = creer("Frame", {
	Name = "Guide",
	Size = UDim2.new(1, 0, 0, 58),
	LayoutOrder = 2,
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.2,
	Visible = false,
	Parent = O.gauche(),
}, { arrondi(12), creer("UIStroke", { Color = O.OR, Thickness = 1.5, Transparency = 0.3 }) })
local guideTitre = texte({
	Name = "Titre",
	Position = UDim2.fromOffset(10, 5),
	Size = UDim2.new(1, -20, 0, 17),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = O.OR,
	Text = "",
	Parent = guide,
}, 14)
local guideTexte = texte({
	Name = "Texte",
	Position = UDim2.fromOffset(10, 23),
	Size = UDim2.new(1, -20, 0, 30),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
	Text = "",
	Parent = guide,
}, 15)

--------------------------------------------------------------------------------
-- Panneau
--------------------------------------------------------------------------------

local panneau = O.fenetre(creer("Frame", {
	Name = "Panneau",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.9, 0.78),
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.05,
	Visible = false,
	ZIndex = 10,
	Parent = ecran,
}, { arrondi(18), creer("UISizeConstraint", { MaxSize = Vector2.new(580, 480) }) }))
O.format(function(petit)
	panneau.Size = UDim2.fromScale(0.9, if petit then 0.96 else 0.78)
	panneau.Position = UDim2.fromScale(0.5, if petit then 0.5 else 0.52)
end)
-- Onglets : deux rangées, pour les voir tous. Sur un petit écran, une seule, qu'on fait glisser (sa barre se
-- voit) et qui se place d'elle-même sur l'onglet ouvert.
local PAS_ONGLET = 52
local barreOnglets = creer("ScrollingFrame", {
	Name = "Onglets",
	Position = UDim2.fromOffset(12, 10),
	Size = UDim2.new(1, -72, 0, 88),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollingDirection = Enum.ScrollingDirection.X,
	CanvasSize = UDim2.new(),
	ZIndex = 11,
	Parent = panneau,
})
local titre = texte({
	Name = "Titre",
	Position = UDim2.fromOffset(18, 56),
	Size = UDim2.new(1, -36, 0, 24),
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	ZIndex = 11,
	Parent = panneau,
}, 20)
local contenu = creer("ScrollingFrame", {
	Name = "Contenu",
	Position = UDim2.fromOffset(12, 130),
	Size = UDim2.new(1, -24, 1, -142),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 11,
	Parent = panneau,
}, { creer("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }) })

O.format(function(petit)
	local bas = if petit then 48 else 92
	barreOnglets.Size = UDim2.new(1, -72, 0, bas - 4)
	titre.Position = UDim2.fromOffset(18, bas + 8)
	contenu.Position = UDim2.fromOffset(12, bas + 38)
	contenu.Size = UDim2.new(1, -24, 1, -bas - 50)
end)

-- Ligne d'un onglet : titre, détail, barre de progression et bouton, tous facultatifs.
local function ligne(ordre, o)
	local cadre = creer("Frame", {
		Name = o.nom or "Ligne",
		Size = UDim2.new(1, -8, 0, 58),
		BackgroundColor3 = O.FOND_CLAIR,
		LayoutOrder = ordre,
		ZIndex = 12,
		Parent = contenu,
	}, { arrondi(12) })
	local large = if o.action then -136 else -24
	texte({
		Name = "Haut",
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.new(1, large, 0, 22),
		Text = o.haut,
		TextColor3 = o.couleur or O.BLANC,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = cadre,
	}, 17)
	texte({
		Name = "Bas",
		Position = UDim2.fromOffset(12, 29),
		Size = UDim2.new(1, large, 0, 16),
		Text = o.bas or "",
		TextColor3 = O.GRIS,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = cadre,
	}, 14)
	if o.part then
		creer("Frame", {
			Name = "Rail",
			Position = UDim2.new(0, 12, 1, -9),
			Size = UDim2.new(1, large, 0, 4),
			BackgroundColor3 = O.FOND,
			ZIndex = 13,
			Parent = cadre,
		}, {
			arrondi(2),
			creer("Frame", {
				Name = "Part",
				Size = UDim2.fromScale(math.clamp(o.part, 0, 1), 1),
				BackgroundColor3 = if o.part >= 1 then O.VERT else O.BLEU,
				ZIndex = 14,
			}, { arrondi(2) }),
		})
	end
	if o.action then
		O.bouton({
			Name = "Action",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(108, 42),
			BackgroundColor3 = o.fond or (if o.f then O.VERT else O.FOND),
			TextColor3 = if o.f then O.FOND else O.GRIS,
			Text = o.action,
			ZIndex = 13,
			Parent = cadre,
		}, o.f)
	end
	return cadre
end
O.ligneCarnet = ligne
O.contenuCarnet = contenu

local function dessiner()
	panneau.Visible = O.carnetOuvert == true and etat ~= nil
	if not panneau.Visible then
		return
	end
	for _, zone in { barreOnglets, contenu } do
		for _, e in zone:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
	end
	table.sort(onglets, function(a, b)
		return a.ordre < b.ordre
	end)
	local parRang = if O.petit then #onglets else math.ceil(#onglets / 2)
	barreOnglets.CanvasSize = UDim2.fromOffset(parRang * PAS_ONGLET - 6, 0)
	for k, o in onglets do
		local colonne = (k - 1) % parRang
		if o.cle == onglet then
			barreOnglets.CanvasPosition = Vector2.new(math.max(0, (colonne - 3) * PAS_ONGLET), 0)
		end
		creer("TextButton", {
			Name = o.cle,
			Position = UDim2.fromOffset(colonne * PAS_ONGLET, (k - 1) // parRang * 44),
			Size = UDim2.fromOffset(46, 40),
			BackgroundColor3 = if o.cle == onglet then O.BLEU else O.FOND_CLAIR,
			Text = o.icone,
			TextSize = 20,
			Font = O.POLICE,
			TextColor3 = O.BLANC,
			LayoutOrder = k,
			ZIndex = 12,
			Parent = barreOnglets,
		}, { arrondi(12) }).Activated:Connect(function()
			O.son("clic")
			onglet = o.cle
			contenu.CanvasPosition = Vector2.zero
			dessiner()
		end)
		if o.cle == onglet then
			titre.Text = `{o.icone} {dire(o.fr, o.en)}`
			o.dessiner(ligne, etat)
		end
	end
end

O.dessinerCarnet = dessiner

function O.ouvrirCarnet(cle)
	O.fermerAutres("carnet")
	O.carnetOuvert = true
	if cle and cle ~= onglet then
		contenu.CanvasPosition = Vector2.zero
	end
	onglet = cle or onglet
	dessiner()
end

local function fermer()
	O.carnetOuvert = false
	dessiner()
end
O.declarerPanneau("carnet", fermer)
O.bouton({
	Name = "Fermer",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(42, 40),
	BackgroundColor3 = O.ROUGE,
	TextColor3 = O.BLANC,
	Text = "X",
	ZIndex = 11,
	Parent = panneau,
}, fermer)

--------------------------------------------------------------------------------
-- Onglets de base
--------------------------------------------------------------------------------

O.onglet(1, "missions", "📜", "Missions du jour", "Daily missions", function(l, e)
	for k, m in e.missions do
		local fini = m.fait >= m.n
		l(k, {
			nom = "Mission" .. k,
			haut = dire(m.fr, m.en),
			bas = `{m.fait}/{m.n}`,
			part = m.fait / m.n,
			action = if m.pris then "✅" elseif fini then dire("Réclamer", "Claim") else "🎁",
			f = if fini and not m.pris
				then function()
					versServeur:FireServer("mission", k)
				end
				else nil,
		})
	end
	local g = e.semaine
	local finie = g.fait >= g.n
	l(5, {
		nom = "Semaine",
		haut = `🗓️ {dire(g.fr, g.en)}`,
		bas = dire(`Mission de la semaine · {g.fait}/{g.n}`, `Weekly mission · {g.fait}/{g.n}`),
		part = g.fait / g.n,
		couleur = O.OR,
		action = if g.pris then "✅" elseif finie then dire("Réclamer", "Claim") else "🎁",
		f = if finie and not g.pris
			then function()
				versServeur:FireServer("semaine")
			end
			else nil,
	})
	local x = O.etat -- dernier état du jeu : bonus en cours et éclats du jour
	if x and x.eclatsJour then
		l(6, {
			nom = "EclatsDuJour",
			haut = dire("🌟 Éclats du jour", "🌟 Daily shards"),
			bas = dire(
				`{x.eclatsJour.fait}/{x.eclatsJour.n} · dorés, ailleurs chaque jour`,
				`{x.eclatsJour.fait}/{x.eclatsJour.n} · golden, somewhere new every day`
			),
			part = x.eclatsJour.fait / x.eclatsJour.n,
		})
	end
	if x and x.bonus and #x.bonus > 0 then
		local noms = {}
		for k, b in x.bonus do
			noms[k] = dire(b.fr, b.en)
		end
		l(0, {
			nom = "Bonus",
			haut = dire("Gains augmentés en ce moment", "Boosted earnings right now"),
			bas = table.concat(noms, "  ·  "),
		})
	end
	local minutes = e.cadeaux[e.cadeau + 1]
	local pret = minutes ~= nil and e.temps >= minutes * 60
	l(10, {
		nom = "Presence",
		haut = dire("Cadeau de présence", "Playtime gift"),
		bas = if minutes
			then dire(`Après {minutes} minutes de jeu aujourd'hui`, `After {minutes} minutes of play today`)
			else dire("Tous reçus : reviens demain !", "All collected: come back tomorrow!"),
		part = if minutes then e.temps / (minutes * 60) else 1,
		action = if pret then dire("Ouvrir", "Open") else "🎁",
		f = if pret
			then function()
				versServeur:FireServer("cadeau")
			end
			else nil,
	})
end)

O.onglet(2, "succes", "🏆", "Succès", "Achievements", function(l, e)
	for k, s in e.succes do
		l(if s.palier >= s.max then 100 + k else k, {
			nom = "Succes" .. k,
			haut = `{MEDAILLES[s.palier] or "▫️"} {dire(s.fr, s.en)}`,
			bas = `{dire(s.detailFr, s.detailEn)}  ·  {s.fait}/{s.n}`,
			part = s.fait / s.n,
		})
	end
end)

O.onglet(7, "titres", "🎖️", "Titre au-dessus de ta tête", "Title above your head", function(l, e)
	for k, t in e.titres do
		local ouvert = e.niveau >= t.niveau
		l(k, {
			nom = "Titre" .. k,
			haut = if ouvert then dire(t.fr, t.en) else "🔒 ???",
			bas = dire(`Niveau {t.niveau}`, `Level {t.niveau}`),
			action = if t.porte then dire("Porté", "Worn") elseif ouvert then dire("Porter", "Wear") else "🔒",
			f = if ouvert and not t.porte
				then function()
					versServeur:FireServer("titre", k)
				end
				else nil,
		})
	end
end)

local FINESSES = { { "Rapide", "Fast" }, { "Équilibrée", "Balanced" }, { "Belle", "Beautiful" } }
O.onglet(9, "reglages", "⚙️", "Réglages", "Settings", function(l)
	local function choix(ordre, cle, fr, en, basFr, basEn)
		local oui = O.reglages[cle]
		l(ordre, {
			nom = cle,
			haut = dire(fr, en),
			bas = dire(basFr, basEn),
			action = if oui then dire("Oui", "On") else dire("Non", "Off"),
			fond = if oui then O.VERT else O.GRIS,
			f = function()
				O.appliquer({ [cle] = not oui })
				versServeur:FireServer("reglage", { cle = cle, valeur = not oui })
				dessiner()
			end,
		})
	end
	choix(1, "sons", "Sons", "Sounds", "Vent, pluie, réussites", "Wind, rain, successes")
	choix(
		2,
		"meteo",
		"Effets de météo",
		"Weather effects",
		"Couper si le jeu ralentit",
		"Turn off if the game is slow"
	)
	l(3, {
		nom = "finesse",
		haut = dire("Finesse du décor", "Scenery detail"),
		bas = dire("Rapide : pour les téléphones", "Fast: for phones"),
		action = dire(FINESSES[O.reglages.finesse][1], FINESSES[O.reglages.finesse][2]),
		f = function()
			local v = O.reglages.finesse % 3 + 1
			O.appliquer({ finesse = v })
			versServeur:FireServer("reglage", { cle = "finesse", valeur = v })
			dessiner()
		end,
	})
	choix(4, "grand", "Textes plus grands", "Larger text", "Plus facile à lire", "Easier to read")
	choix(
		5,
		"mouvement",
		"Animations d'écran",
		"Screen motion",
		"Couper si ça donne le tournis",
		"Turn off if it makes you dizzy"
	)
	choix(
		6,
		"auto",
		"Finesse automatique",
		"Automatic detail",
		"Allège le décor si le jeu saccade",
		"Lightens the scenery if the game stutters"
	)
	choix(
		6.2,
		"vibrer",
		"Vibrations",
		"Vibration",
		"Manette et téléphones compatibles",
		"Controllers and supported phones"
	)
	choix(
		6.5,
		"sentier",
		"Sentier lumineux",
		"Glowing trail",
		"Des points dorés montrent le chemin",
		"Golden dots show the way"
	)
	l(7, {
		nom = "secours",
		haut = dire("Coincé ?", "Stuck?"),
		bas = dire("Te ramène en lieu sûr", "Takes you back to safety"),
		action = "🆘 " .. dire("Aide", "Help"),
		f = function()
			versServeur:FireServer("secours")
			O.fermerAutres(nil)
		end,
	})
end)

-- Accueil du carnet : une tuile nommée par onglet, avec une pastille s'il y a quelque chose à prendre.
local COURTS = {
	missions = { "Missions", "Missions" },
	histoire = { "Histoire", "Story" },
	jeu = { "Mon jeu", "My game" },
	succes = { "Succès", "Awards" },
	decouvertes = { "Découvertes", "Discoveries" },
	cuisine = { "Cuisine", "Cooking" },
	photos = { "Photos", "Photos" },
	compagnons = { "Compagnons", "Pets" },
	tenues = { "Tenues", "Outfits" },
	ensemble = { "Amis", "Friends" },
	animaux = { "Animaux", "Animals" },
	classement = { "Classement", "Top players" },
	titres = { "Titres", "Titles" },
	stats = { "Mes chiffres", "My stats" },
	reglages = { "Réglages", "Settings" },
	aide = { "Commandes", "Controls" },
}
O.onglet(0, "menu", "🏠", "Mon carnet", "My journal", function()
	local parLigne = if O.petit then 4 else 5
	local n = #onglets - 1
	local grille = creer("Frame", {
		Name = "Tuiles",
		Size = UDim2.new(1, -8, 0, math.ceil(n / parLigne) * 80),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = contenu,
	}, {
		creer("UIGridLayout", {
			CellSize = UDim2.new(1 / parLigne, -8, 0, 72),
			CellPadding = UDim2.fromOffset(8, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for k, o in onglets do
		if o.cle ~= "menu" then
			local nom = COURTS[o.cle] or { o.fr, o.en }
			local tuile = creer("TextButton", {
				Name = o.cle,
				BackgroundColor3 = O.FOND_CLAIR,
				Text = "",
				LayoutOrder = k,
				ZIndex = 12,
				Parent = grille,
			}, { arrondi(12) })
			texte({
				Name = "Icone",
				Position = UDim2.fromOffset(0, 8),
				Size = UDim2.new(1, 0, 0, 32),
				Text = o.icone,
				ZIndex = 13,
				Parent = tuile,
			}, 28)
			texte({
				Name = "Nom",
				Position = UDim2.new(0, 4, 0, 45),
				Size = UDim2.new(1, -8, 0, 20),
				Text = dire(nom[1], nom[2]),
				ZIndex = 13,
				Parent = tuile,
			}, 15)
			if O.attentes[o.cle] then
				O.pastille(tuile, true)
				tuile.Pastille.Position = UDim2.new(1, -9, 0, 9)
			end
			tuile.Activated:Connect(function()
				O.son("clic")
				O.ouvrirCarnet(o.cle)
			end)
		end
	end
end)

local function basculer()
	if O.carnetOuvert then
		fermer()
	else
		O.ouvrirCarnet("menu")
	end
end
local boutonCarnet = O.boutonColonne("Carnet", "📖", 3, basculer, "J")
O.raccourci({ Enum.KeyCode.J, Enum.KeyCode.DPadUp }, basculer)
barre.Activated:Connect(function()
	O.ouvrirCarnet("succes")
end)

--------------------------------------------------------------------------------
-- Messages
--------------------------------------------------------------------------------

local premier = true
messages:WaitForChild("VersJoueur").OnClientEvent:Connect(function(m)
	if m.type ~= "carnet" then
		return
	end
	etat = m
	if premier then
		premier = false
		O.appliquer(m.reglages)
	end
	barre.Visible = true
	plein.Size = UDim2.fromScale(math.clamp(m.xp / math.max(1, m.xpMax), 0, 1), 1)
	niveau.Text = dire(`⭐ Niveau {m.niveau}`, `⭐ Level {m.niveau}`)
	guide.Visible = m.guide ~= nil
	if m.guide then
		local g = m.guide
		guideTitre.Text = if g.suite
			then dire("Prochain but", "Next goal")
			else dire(`Premiers pas {g.k}/{g.n}`, `First steps {g.k}/{g.n}`)
		guideTexte.Text = dire(g.fr, g.en) .. (if g.but > 1 then ` ({g.fait}/{g.but})` else "")
	end
	local attend = m.semaine.fait >= m.semaine.n and not m.semaine.pris
	for _, x in m.missions do
		attend = attend or (x.fait >= x.n and not x.pris)
	end
	local minutes = m.cadeaux[m.cadeau + 1]
	attend = attend or (minutes ~= nil and m.temps >= minutes * 60)
	O.attentes.missions = attend or nil
	O.pastille(boutonCarnet, next(O.attentes) ~= nil)
	dessiner()
end)
