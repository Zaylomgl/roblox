--[[
	Boîte à outils des écrans (client) : couleurs, textes, boutons, panneaux à onglets, sons et
	réglages. `Outils.pour(joueur)` rend toujours le même objet pour un joueur : les scripts
	d'écran partagent ainsi les boutons, les panneaux et les réglages.
]]

local SoundService = game:GetService("SoundService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Outils = {}
local parJoueur = {}

-- Sons livrés avec Roblox (dossier du logiciel) : rien à téléverser. Un fichier absent reste muet.
local SONS = {
	clic = { "rbxasset://sounds/clickfast.wav", 0.35, 1 },
	bien = { "rbxasset://sounds/electronicpingshort.wav", 0.3, 1.1 },
	rare = { "rbxasset://sounds/electronicpingshort.wav", 0.45, 0.8 },
	mal = { "rbxasset://sounds/bass.wav", 0.3, 0.9 },
	pluie = { "rbxasset://sounds/action_falling.mp3", 0.2, 1.4 },
	tonnerre = { "rbxasset://sounds/collide.wav", 0.8, 0.28 },
	coup = { "rbxasset://sounds/snap.mp3", 0.35, 0.8 },
	eau = { "rbxasset://sounds/impact_water.mp3", 0.4, 1 },
	vent = { "rbxasset://sounds/action_falling.mp3", 0.12, 0.6 },
}

local function nouveau(joueur)
	local O = {
		FOND = Color3.fromRGB(20, 22, 30),
		FOND_CLAIR = Color3.fromRGB(44, 48, 62),
		BLANC = Color3.fromRGB(255, 255, 255),
		GRIS = Color3.fromRGB(172, 178, 192),
		OR = Color3.fromRGB(255, 206, 96),
		VERT = Color3.fromRGB(104, 208, 136),
		ROUGE = Color3.fromRGB(238, 98, 98),
		BLEU = Color3.fromRGB(112, 178, 255),
		POLICE = Enum.Font.GothamBold,
		-- valeurs de départ, remplacées par celles du joueur dès que le serveur les envoie
		reglages = {
			vibrer = true,
			sons = true,
			meteo = true,
			finesse = 2,
			grand = false,
			mouvement = true,
			auto = true,
			sentier = true,
		},
		reperes = {}, -- [clé] = { point } : objectifs affichés dans le monde, sur la carte et la boussole
		auChangement = {}, -- fonctions appelées quand un réglage change
	}
	O.fr = string.sub(string.lower(joueur.LocaleId or "en"), 1, 2) == "fr"

	-- Le serveur n'envoie que les champs changés : rend l'état complet, tenu à jour. Chaque script
	-- d'écran peut l'appeler avec le même message, le résultat ne change pas.
	O.etat = nil
	function O.fusion(m)
		if m.complet or not O.etat then
			O.etat = {}
		end
		for champ, valeur in m do
			O.etat[champ] = valeur
		end
		for _, champ in m.sans or {} do
			O.etat[champ] = nil
		end
		O.etat.sans = nil
		return O.etat
	end

	function O.dire(f, e)
		return if O.fr then f else e
	end

	function O.creer(classe, props, enfants)
		local o = Instance.new(classe)
		for cle, valeur in props do
			if cle ~= "Parent" then
				o[cle] = valeur
			end
		end
		for _, e in enfants or {} do
			e.Parent = o
		end
		o.Parent = props.Parent
		return o
	end
	local creer = O.creer

	function O.arrondi(r)
		return creer("UICorner", { CornerRadius = UDim.new(0, r) })
	end

	local textes = setmetatable({}, { __mode = "k" }) -- [contrainte] = taille normale
	function O.texte(props, taille)
		props.BackgroundTransparency = props.BackgroundTransparency or 1
		props.Font = props.Font or O.POLICE
		props.TextScaled = true
		props.TextColor3 = props.TextColor3 or O.BLANC
		local normale = taille or 20
		local limite =
			creer("UITextSizeConstraint", { MaxTextSize = math.floor(normale * (if O.reglages.grand then 1.3 else 1)) })
		textes[limite] = normale
		return creer("TextLabel", props, { limite })
	end

	function O.ecran(nom, ordre)
		return creer("ScreenGui", {
			Name = nom,
			ResetOnSpawn = false,
			DisplayOrder = ordre or 0,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = joueur:WaitForChild("PlayerGui"),
		})
	end

	-- Emplacements de l'écran de jeu, pour que rien ne se chevauche, même sur un petit téléphone :
	--   à gauche, une colonne (niveau, premiers pas, en cours), sous le compteur du noyau ;
	--   au centre, une pile (boussole, objectif, événement, chrono, messages) ;
	--   à droite, les boutons (Ecran.client). Les fenêtres sont dans des écrans d'ordre 10 et plus.
	local LARGE_GAUCHE, LARGE_DROITE = 226, 128
	local formats = {}
	O.petit = false
	local function mesurer()
		local camera = workspace.CurrentCamera
		local v = camera and camera.ViewportSize
		-- Roblox donne 1 × 1 tant que l'écran n'est pas prêt
		if v and v.X > 1 and v ~= O.dimensions then
			O.dimensions = v
			O.petit = v.Y < 500 or v.X < 1000
			for _, f in formats do
				f(O.petit, v)
			end
		end
	end
	function O.format(f) -- `f(petit, dimensions)` : appelée maintenant, puis à chaque changement de taille
		table.insert(formats, f)
		f(O.petit, O.dimensions or Vector2.new(1920, 1080))
	end
	function O.centrer(o, y, maximum) -- élément au centre, entre la colonne et les boutons
		O.format(function(petit)
			o.AnchorPoint = Vector2.new(0.5, y.ancre or 0)
			o.Position = UDim2.new(0.5, if petit then (LARGE_GAUCHE - LARGE_DROITE) / 2 else 0, y.part or 0, y.px or 0)
			local h = o.Size.Y
			o.Size = if petit
				then UDim2.new(1, -LARGE_GAUCHE - LARGE_DROITE, h.Scale, h.Offset)
				else UDim2.new(0, maximum, h.Scale, h.Offset)
		end)
	end

	local bord
	local function duBord(nom)
		if not bord then
			bord = O.ecran("Bord", 1)
			creer("Frame", {
				Name = "Gauche",
				Position = UDim2.fromOffset(10, 50),
				Size = UDim2.new(0, 210, 1, -50),
				BackgroundTransparency = 1,
				Parent = bord,
			}, { creer("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
			local haut = creer("Frame", {
				Name = "Haut",
				Size = UDim2.new(1, 0, 0, 290),
				BackgroundTransparency = 1,
				Parent = bord,
			}, {
				creer("UIListLayout", {
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					Padding = UDim.new(0, 4),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
			})
			O.centrer(haut, { px = 4 }, 560)
		end
		return bord[nom]
	end
	function O.gauche()
		return duBord("Gauche")
	end
	function O.haut()
		return duBord("Haut")
	end

	-- Fenêtres : sur un petit écran, le reste de l'interface s'efface tant que l'une est ouverte.
	local fenetres = {}
	function O.fenetre(cadre)
		table.insert(fenetres, cadre)
		return cadre
	end
	local EFFACES = { "Bord", "Monde", "InterfaceNoyau" }
	local efface = false
	local function effacer()
		local oui = false
		if O.petit then
			for _, f in fenetres do
				oui = oui or f.Visible
			end
			local noyau = joueur.PlayerGui:FindFirstChild("FenetresNoyau")
			for _, f in if noyau then noyau:GetChildren() else {} do
				oui = oui or (f.Name == "Fenetre" and f.Visible)
			end
		end
		if oui ~= efface and not O.photo then
			efface = oui
			for _, nom in EFFACES do
				local g = joueur.PlayerGui:FindFirstChild(nom)
				if g then
					g.Enabled = not oui
				end
			end
		end
	end
	RunService.Heartbeat:Connect(function()
		mesurer()
		effacer()
	end)
	mesurer()

	function O.marges(x, y)
		return creer("UIPadding", {
			PaddingTop = UDim.new(0, y),
			PaddingBottom = UDim.new(0, y),
			PaddingLeft = UDim.new(0, x),
			PaddingRight = UDim.new(0, x),
		})
	end

	-- Bouton de texte, coins arrondis. `f` est appelée au clic, au toucher et à la manette.
	function O.bouton(props, f)
		props.Font = O.POLICE
		props.TextScaled = true
		props.TextColor3 = props.TextColor3 or O.FOND
		props.AutoButtonColor = f ~= nil
		local b = creer("TextButton", props, { O.arrondi(10), O.marges(7, 9) })
		if f then
			b.Activated:Connect(function()
				O.son("clic")
				f()
			end)
		end
		return b
	end

	-- Bouton carré de la colonne de droite (créée par Ecran.client).
	function O.boutonColonne(nom, symbole, ordre, f, touche)
		local colonne = joueur:WaitForChild("PlayerGui"):WaitForChild("Monde"):WaitForChild("Boutons")
		local b = creer("TextButton", {
			Name = nom,
			Size = UDim2.fromOffset(52, 52),
			BackgroundColor3 = O.FOND_CLAIR,
			BackgroundTransparency = 0.15,
			Text = symbole,
			TextScaled = true,
			Font = O.POLICE,
			TextColor3 = O.BLANC,
			LayoutOrder = ordre,
			AutoButtonColor = true,
			Parent = colonne,
		}, { O.arrondi(14), O.marges(8, 9) })
		if touche and UserInputService.KeyboardEnabled then
			O.texte({
				Name = "Touche",
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 6, 1, 8),
				Size = UDim2.fromOffset(16, 14),
				Text = touche,
				TextColor3 = O.GRIS,
				Parent = b,
			}, 13)
		end
		b.Activated:Connect(function()
			O.son("clic")
			f()
		end)
		return b
	end

	-- Pastille rouge d'un bouton : quelque chose attend le joueur.
	function O.pastille(b, oui)
		local p = b:FindFirstChild("Pastille")
		if oui and not p then
			creer("Frame", {
				Name = "Pastille",
				AnchorPoint = Vector2.new(0.5, 0.5),
				-- le bouton a des marges : on revient dans son coin
				Position = UDim2.new(1, 1, 0, -2),
				Size = UDim2.fromOffset(14, 14),
				BackgroundColor3 = O.ROUGE,
				ZIndex = b.ZIndex + 2,
				Parent = b,
			}, { O.arrondi(7), creer("UIStroke", { Color = O.BLANC, Thickness = 1.5 }) })
		elseif p and not oui then
			p:Destroy()
		end
	end
	O.attentes = {} -- [onglet du carnet] = true : une récompense à prendre
	-- Onglets du carnet. La liste vit ici, pas dans Carnet.client : Roblox démarre les scripts d'écran
	-- dans l'ordre qu'il veut, et un onglet peut donc arriver avant le carnet qui le dessine.
	O.onglets = {}
	function O.onglet(ordre, cle, icone, fr, en, f)
		table.insert(O.onglets, { ordre = ordre, cle = cle, icone = icone, fr = fr, en = en, dessiner = f })
		if O.dessinerCarnet then
			O.dessinerCarnet()
		end
	end
	function O.appareil() -- ce que le joueur a dans les mains : "doigt", "clavier" ou "manette"
		if string.find(tostring(UserInputService:GetLastInputType()), "Gamepad") then
			return "manette"
		end
		return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "doigt" else "clavier"
	end
	function O.argent()
		local stats = joueur:FindFirstChild("leaderstats")
		local v = stats and stats:GetChildren()[1]
		return if v then v.Value else 0
	end

	-- Un seul panneau ouvert à la fois : ouvrir l'un ferme l'autre.
	local panneaux = {}
	function O.declarerPanneau(nom, fermer)
		panneaux[nom] = fermer
	end
	function O.fermerAutres(nom)
		for autre, fermer in panneaux do
			if autre ~= nom then
				fermer()
			end
		end
	end

	-- Raccourcis de clavier et de manette, écoutés par Ecran.client.
	O.raccourcis = {}
	function O.raccourci(touches, f)
		for _, touche in touches do
			O.raccourcis[touche] = f
		end
	end
	-- À la manette, un panneau ouvert doit avoir un bouton sélectionné, sinon rien n'y répond.
	function O.viser(objet)
		if objet and string.find(tostring(UserInputService:GetLastInputType()), "Gamepad") then
			GuiService.SelectedObject = objet
		end
	end

	function O.glisser(o, duree, objectifs)
		if O.reglages.mouvement then
			TweenService:Create(o, TweenInfo.new(duree), objectifs):Play()
		else
			for cle, valeur in objectifs do
				o[cle] = valeur
			end
		end
	end

	-- Vibration de la manette ou du téléphone : "leger", "fort" ou "fete". Rien si l'appareil n'en a pas.
	local effets = {}
	function O.vibrer(genre)
		if not O.reglages.vibrer then
			return
		end
		pcall(function()
			local e = effets[genre]
			if not e then
				e = creer("HapticEffect", {
					Type = Enum.HapticEffectType[if genre == "leger"
						then "UIClick"
						elseif genre == "fort" then "GameplayCollision"
						else "UINotification"],
					Parent = workspace,
				})
				effets[genre] = e
			end
			e:Play()
		end)
		O.vibrations = (O.vibrations or 0) + 1
	end

	-- Mot qui s'envole au-dessus d'un point du monde.
	function O.flotter(point, mot, couleur)
		local ancre = creer("Part", {
			Name = "Mot",
			Anchored = true,
			CanCollide = false,
			CanTouch = false,
			CanQuery = false,
			Transparency = 1,
			Size = Vector3.new(0.2, 0.2, 0.2),
			CFrame = CFrame.new(point),
			Parent = workspace,
		})
		local g = creer("BillboardGui", {
			Size = UDim2.fromOffset(200, 40),
			AlwaysOnTop = true,
			MaxDistance = 90,
			Adornee = ancre,
			Parent = ancre,
		})
		O.texte({ Size = UDim2.fromScale(1, 1), Text = mot, TextColor3 = couleur, Parent = g }, 26)
		O.glisser(ancre, 0.9, { CFrame = CFrame.new(point + Vector3.new(0, 4, 0)) })
		task.delay(0.9, ancre.Destroy, ancre)
	end

	local sons = {}
	function O.son(nom, boucle)
		local d = SONS[nom]
		if not d or not O.reglages.sons then
			return nil
		end
		local s = sons[nom]
		if not s then
			s = creer("Sound", {
				Name = "Monde_" .. nom,
				SoundId = d[1],
				Volume = d[2],
				PlaybackSpeed = d[3],
				Looped = boucle == true,
				Parent = SoundService,
			})
			sons[nom] = s
		end
		s:Play()
		return s
	end
	function O.silence(nom)
		if sons[nom] then
			sons[nom]:Stop()
		end
	end

	function O.appliquer(reglages)
		for cle, valeur in reglages do
			O.reglages[cle] = valeur
		end
		for limite, normale in textes do
			pcall(function() -- le texte a pu disparaître entre-temps
				limite.MaxTextSize = math.floor(normale * (if O.reglages.grand then 1.3 else 1))
			end)
		end
		if not O.reglages.sons then
			for _, s in sons do
				s:Stop()
			end
		end
		for _, f in O.auChangement do
			f(O.reglages)
		end
	end

	return O
end

function Outils.pour(joueur)
	parJoueur[joueur] = parJoueur[joueur] or nouveau(joueur)
	return parJoueur[joueur]
end

return Outils
