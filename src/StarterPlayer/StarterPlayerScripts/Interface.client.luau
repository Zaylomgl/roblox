--[[
	Interface du noyau (client) : compteur de monnaie, récompense quotidienne,
	boutique (passes et produits). Pensée d'abord pour le mobile : gros
	boutons, tailles relatives à l'écran. Textes en français ou en anglais selon
	la langue du compte Roblox (Partage/Textes.luau).
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Configuration = require(Partage:WaitForChild("Configuration"))
local Textes = require(Partage:WaitForChild("Textes"))
local T = Textes.pour(joueur)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local remoteEtat = Remotes:WaitForChild("EtatJoueur")
local remoteReclamer = Remotes:WaitForChild("ReclamerRecompense")
local remoteMiseAJour = Remotes:WaitForChild("MiseAJour")

local COULEURS = {
	fond = Color3.fromRGB(28, 24, 44),
	fondClair = Color3.fromRGB(46, 40, 70),
	contour = Color3.fromRGB(120, 104, 190),
	texte = Color3.fromRGB(245, 240, 255),
	texteDoux = Color3.fromRGB(190, 180, 220),
	or_ = Color3.fromRGB(255, 199, 92),
	vert = Color3.fromRGB(96, 214, 140),
	rouge = Color3.fromRGB(240, 90, 110),
}
local POLICE = Enum.Font.FredokaOne
local MONNAIE = Configuration.MONNAIE.icone .. " "

local etat = nil -- dernier état reçu du serveur

--------------------------------------------------------------------------------
-- Petits outils de construction d'interface
--------------------------------------------------------------------------------

local function creer(classe: string, proprietes: { [string]: any }, enfants: { Instance }?)
	local objet = Instance.new(classe)
	for cle, valeur in proprietes do
		if cle ~= "Parent" then
			objet[cle] = valeur
		end
	end
	for _, enfant in enfants or {} do
		enfant.Parent = objet
	end
	objet.Parent = proprietes.Parent
	return objet
end

local function arrondi(rayon: number)
	return creer("UICorner", { CornerRadius = UDim.new(0, rayon) })
end

local function contour(couleur: Color3, epaisseur: number)
	return creer("UIStroke", { Color = couleur, Thickness = epaisseur, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- `_max` (option de ce helper, pas une propriété Roblox) : taille de texte maximale.
local function texte(proprietes: { [string]: any })
	local tailleMax = proprietes._max or 28
	proprietes._max = nil
	proprietes.BackgroundTransparency = proprietes.BackgroundTransparency or 1
	proprietes.Font = proprietes.Font or POLICE
	proprietes.TextColor3 = proprietes.TextColor3 or COULEURS.texte
	proprietes.TextScaled = if proprietes.TextScaled == nil then true else proprietes.TextScaled
	return creer("TextLabel", proprietes, { creer("UITextSizeConstraint", { MaxTextSize = tailleMax }) })
end

local function bouton(proprietes: { [string]: any })
	proprietes.Font = proprietes.Font or POLICE
	proprietes.TextColor3 = proprietes.TextColor3 or COULEURS.fond
	proprietes.BackgroundColor3 = proprietes.BackgroundColor3 or COULEURS.or_
	proprietes.TextScaled = true
	proprietes.AutoButtonColor = true
	return creer("TextButton", proprietes, {
		arrondi(12),
		creer("UITextSizeConstraint", { MaxTextSize = 24 }),
		creer("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
end

local function formaterDuree(secondes: number): string
	secondes = math.max(0, math.floor(secondes))
	return string.format("%02d:%02d:%02d", secondes // 3600, (secondes % 3600) // 60, secondes % 60)
end

--------------------------------------------------------------------------------
-- Écran principal
--------------------------------------------------------------------------------

local ecran = creer("ScreenGui", {
	Name = "InterfaceNoyau",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = joueur:WaitForChild("PlayerGui"),
})

-- Les fenêtres passent devant tout le reste, y compris l'interface propre au jeu.
local ecranFenetres = creer("ScreenGui", {
	Name = "FenetresNoyau",
	ResetOnSpawn = false,
	DisplayOrder = 10,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = joueur:WaitForChild("PlayerGui"),
})
local COMPACTE = Configuration.INTERFACE_COMPACTE == true

-- Compteur de monnaie (en haut, visible aussi sur mobile où le classement est masqué).
local compteur = creer("Frame", {
	Name = "Compteur",
	AnchorPoint = Vector2.new(if COMPACTE then 0 else 0.5, 0),
	Position = if COMPACTE then UDim2.fromOffset(10, 4) else UDim2.new(0.5, 0, 0, 8),
	Size = if COMPACTE then UDim2.fromOffset(110, 40) else UDim2.new(0, 180, 0, 44),
	BackgroundColor3 = COULEURS.fond,
	BackgroundTransparency = 0.15,
	Parent = ecran,
}, { arrondi(22), contour(COULEURS.contour, 2) })
local texteCompteur = texte({ Size = UDim2.fromScale(1, 1), Text = MONNAIE .. "…", Parent = compteur })

-- Barre de boutons à gauche.
local barre = creer("Frame", {
	Name = "Barre",
	AnchorPoint = Vector2.new(0, if COMPACTE then 0 else 0.5),
	Position = if COMPACTE then UDim2.fromOffset(126, 4) else UDim2.new(0, 10, 0.5, 0),
	Size = if COMPACTE then UDim2.fromOffset(94, 40) else UDim2.new(0, 64, 0, 140),
	BackgroundTransparency = 1,
	Parent = ecran,
}, {
	creer("UIListLayout", {
		FillDirection = if COMPACTE then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		Padding = UDim.new(0, if COMPACTE then 6 else 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local function boutonBarre(icone: string, ordre: number)
	local b = bouton({
		Size = if COMPACTE then UDim2.fromOffset(44, 40) else UDim2.new(0, 64, 0, 64),
		Text = icone,
		BackgroundColor3 = COULEURS.fond,
		TextColor3 = COULEURS.texte,
		LayoutOrder = ordre,
		Parent = barre,
	})
	contour(COULEURS.contour, 2).Parent = b
	return b
end

local boutonCadeau = boutonBarre("🎁", 1)
local pastille = creer("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 4, 0, -4),
	Size = UDim2.new(0, 18, 0, 18),
	BackgroundColor3 = COULEURS.rouge,
	Visible = false,
	Parent = boutonCadeau,
}, { arrondi(9) })
local boutonBoutique = boutonBarre("🛒", 2)

-- Panneau générique (centré, fermable).
local function panneau(titre: string)
	local cadre = creer("Frame", {
		Name = "Fenetre",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.86, 0.72),
		BackgroundColor3 = COULEURS.fond,
		Visible = false,
		ZIndex = 10,
		Parent = ecranFenetres,
	}, {
		arrondi(18),
		contour(COULEURS.contour, 3),
		creer("UISizeConstraint", { MaxSize = Vector2.new(560, 440) }),
	})
	texte({
		Position = UDim2.new(0, 16, 0, 10),
		Size = UDim2.new(1, -80, 0, 40),
		Text = titre,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = COULEURS.or_,
		_max = 32,
		Parent = cadre,
	})
	local fermer = bouton({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.new(0, 44, 0, 44),
		Text = "✕",
		BackgroundColor3 = COULEURS.fondClair,
		TextColor3 = COULEURS.texte,
		Parent = cadre,
	})
	fermer.Activated:Connect(function()
		cadre.Visible = false
	end)
	local contenu = creer("Frame", {
		Position = UDim2.new(0, 16, 0, 62),
		Size = UDim2.new(1, -32, 1, -78),
		BackgroundTransparency = 1,
		Parent = cadre,
	})
	return cadre, contenu
end

-- Notification éphémère en bas de l'écran.
local function notifier(message: string, couleur: Color3?)
	local toast = texte({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.new(0, 360, 0, 48),
		BackgroundTransparency = 0.1,
		BackgroundColor3 = COULEURS.fond,
		TextColor3 = couleur or COULEURS.texte,
		Text = message,
		ZIndex = 20,
		Parent = ecranFenetres,
	})
	arrondi(14).Parent = toast
	contour(couleur or COULEURS.contour, 2).Parent = toast
	task.delay(2.5, function()
		local fondu =
			TweenService:Create(toast, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 })
		fondu:Play()
		fondu.Completed:Wait()
		toast:Destroy()
	end)
end

--------------------------------------------------------------------------------
-- Récompense quotidienne
--------------------------------------------------------------------------------

local cadreCadeau, contenuCadeau = panneau(T.cadeauTitre)
local texteSerie = texte({
	Size = UDim2.new(1, 0, 0, 30),
	TextColor3 = COULEURS.texteDoux,
	Text = "",
	_max = 22,
	Parent = contenuCadeau,
})
local grille = creer("Frame", {
	Position = UDim2.new(0, 0, 0, 40),
	Size = UDim2.new(1, 0, 0.5, -20),
	BackgroundTransparency = 1,
	Parent = contenuCadeau,
}, {
	creer("UIGridLayout", {
		CellSize = UDim2.new(1 / 7, -6, 1, 0),
		CellPadding = UDim2.new(0, 6, 0, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local cases = {}
for i, gain in Configuration.RECOMPENSES_QUOTIDIENNES do
	local case = creer(
		"Frame",
		{ BackgroundColor3 = COULEURS.fondClair, LayoutOrder = i, Parent = grille },
		{ arrondi(10) }
	)
	local trait = contour(COULEURS.fondClair, 2)
	trait.Parent = case
	texte({
		Size = UDim2.fromScale(1, 0.35),
		Text = string.format(T.jour, i),
		TextColor3 = COULEURS.texteDoux,
		_max = 18,
		Parent = case,
	})
	local montant = texte({
		Position = UDim2.fromScale(0, 0.4),
		Size = UDim2.fromScale(1, 0.5),
		Text = tostring(gain),
		TextColor3 = COULEURS.or_,
		_max = 22,
		Parent = case,
	})
	cases[i] = { cadre = case, trait = trait, montant = montant }
end
local boutonReclamer = bouton({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.new(0.7, 0, 0, 56),
	Text = T.reclamer,
	Parent = contenuCadeau,
})

local function afficherRecompense()
	if not etat then
		return
	end
	local r = etat.recompense
	local nb = #Configuration.RECOMPENSES_QUOTIDIENNES
	local indice = ((r.serieSiReclamee - 1) % nb) + 1
	for i, c in cases do
		local actuelle = i == indice
		c.trait.Color = if actuelle then COULEURS.or_ else COULEURS.fondClair
		c.cadre.BackgroundColor3 = if i < indice then COULEURS.fond else COULEURS.fondClair
		c.montant.Text = tostring(etat.recompenses and etat.recompenses[i] or Configuration.RECOMPENSES_QUOTIDIENNES[i])
	end
	if r.disponible then
		texteSerie.Text = string.format(T.serieDisponible, r.serieSiReclamee)
		boutonReclamer.Text = `{T.reclamer} {MONNAIE}{r.gainSiReclamee}`
		boutonReclamer.BackgroundColor3 = COULEURS.or_
		boutonReclamer.Active = true
	else
		texteSerie.Text = string.format(T.serieEnCours, r.serieSiReclamee)
		boutonReclamer.Text = string.format(T.prochaine, formaterDuree(r.secondesAvantProchaine))
		boutonReclamer.BackgroundColor3 = COULEURS.fondClair
		boutonReclamer.Active = false
	end
	pastille.Visible = r.disponible
end

boutonReclamer.Activated:Connect(function()
	if not etat or not etat.recompense.disponible then
		return
	end
	local ok, reponse = pcall(function()
		return remoteReclamer:InvokeServer()
	end)
	if ok and reponse and reponse.ok then
		notifier(
			string.format(T.recu, reponse.gain, Textes.champ(Configuration.MONNAIE, "nom", T.langue), reponse.serie),
			COULEURS.or_
		)
		etat = reponse.etat or etat
		afficherRecompense()
	elseif ok and reponse and reponse.etat then
		etat = reponse.etat
		afficherRecompense()
	end
end)

--------------------------------------------------------------------------------
-- Boutique
--------------------------------------------------------------------------------

local cadreBoutique, contenuBoutique = panneau(T.boutiqueTitre)
local liste = creer("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Parent = contenuBoutique,
}, { creer("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })

local boutonsPasses = {}
local aChiffrer = {} -- { bouton, id, genre } : articles dont il faut lire le prix

local function ligneBoutique(ordre: number, prefixe: string, article: { [string]: any }, action: () -> ())
	local ligne = creer("Frame", {
		Size = UDim2.new(1, -8, 0, 76),
		BackgroundColor3 = COULEURS.fondClair,
		LayoutOrder = ordre,
		Parent = liste,
	}, { arrondi(12) })
	texte({
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(0.62, -12, 0, 30),
		Text = prefixe .. Textes.champ(article, "nom", T.langue),
		TextXAlignment = Enum.TextXAlignment.Left,
		_max = 24,
		Parent = ligne,
	})
	texte({
		Position = UDim2.new(0, 12, 0, 40),
		Size = UDim2.new(0.62, -12, 0, 26),
		Text = Textes.champ(article, "description", T.langue),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = COULEURS.texteDoux,
		_max = 18,
		Parent = ligne,
	})
	local b = bouton({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0.34, 0, 0, 52),
		Text = T.voir,
		Parent = ligne,
	})
	b.Activated:Connect(action)
	return b
end

local nbArticles = 0
for i, pass in Configuration.PASSES do
	if pass.id ~= 0 then
		nbArticles += 1
		local b = ligneBoutique(i, "⭐ ", pass, function()
			if etat and etat.passes[pass.cle] then
				return
			end
			MarketplaceService:PromptGamePassPurchase(joueur, pass.id)
		end)
		boutonsPasses[pass.cle] = b
		table.insert(aChiffrer, { bouton = b, cle = pass.cle, id = pass.id, genre = Enum.InfoType.GamePass })
	end
end
for i, produit in Configuration.PRODUITS do
	if produit.id ~= 0 then
		nbArticles += 1
		local b = ligneBoutique(100 + i, "", produit, function()
			MarketplaceService:PromptProductPurchase(joueur, produit.id)
		end)
		table.insert(aChiffrer, { bouton = b, id = produit.id, genre = Enum.InfoType.Product })
	end
end
if nbArticles == 0 then
	texte({
		Size = UDim2.new(1, 0, 0, 40),
		Text = T.boutiqueVide,
		TextColor3 = COULEURS.texteDoux,
		Parent = liste,
	})
end

-- Prix réels, lus sur Roblox depuis l'appareil du joueur : un prix peut dépendre de sa région.
-- `GetProductInfo` est l'ancien nom de la fonction : essayé si le nouveau n'existe pas.
local function prixReel(id: number, genre: Enum.InfoType): number?
	for _, methode in { "GetProductInfoAsync", "GetProductInfo" } do
		local ok, infos = pcall(function()
			return MarketplaceService[methode](MarketplaceService, id, genre)
		end)
		if ok and infos and infos.PriceInRobux then
			return infos.PriceInRobux
		end
	end
	return nil
end
task.spawn(function()
	for _, a in aChiffrer do
		local prix = prixReel(a.id, a.genre)
		if prix then
			a.bouton:SetAttribute("Prix", prix)
			if not (a.cle and etat and etat.passes[a.cle]) then
				a.bouton.Text = `R$ {prix}`
			end
		end
	end
end)

local function afficherBoutique()
	if not etat then
		return
	end
	for cle, b in boutonsPasses do
		if etat.passes[cle] then
			b.Text = T.possede
			b.BackgroundColor3 = COULEURS.vert
			b.Active = false
		end
	end
end

--------------------------------------------------------------------------------
-- Synchronisation avec le serveur
--------------------------------------------------------------------------------

local function appliquer(nouvelEtat)
	if not nouvelEtat then
		return
	end
	etat = nouvelEtat
	texteCompteur.Text = MONNAIE .. tostring(etat.monnaie)
	afficherRecompense()
	afficherBoutique()
	if etat.sauvegardeActive == false then
		texteCompteur.TextColor3 = COULEURS.rouge -- signale en Studio que rien n'est sauvegardé
	end
end

remoteMiseAJour.OnClientEvent:Connect(appliquer)

boutonCadeau.Activated:Connect(function()
	cadreBoutique.Visible = false
	cadreCadeau.Visible = not cadreCadeau.Visible
	afficherRecompense()
end)
boutonBoutique.Activated:Connect(function()
	cadreCadeau.Visible = false
	cadreBoutique.Visible = not cadreBoutique.Visible
end)

-- Les mondes ont leur propre fenêtre d'accueil : elle range celle du cadeau, puis la rouvre.
if COMPACTE then
	for nom, montrer in { OuvrirCadeau = true, RangerCadeau = false } do
		local e = Instance.new("BindableEvent")
		e.Name = nom
		e.Event:Connect(function()
			cadreCadeau.Visible = montrer and etat ~= nil and etat.recompense.disponible
		end)
		e.Parent = cadreCadeau.Parent
	end
end

-- État initial (le profil peut mettre quelques secondes à charger).
task.spawn(function()
	for _ = 1, 30 do
		local ok, e = pcall(function()
			return remoteEtat:InvokeServer()
		end)
		if ok and e then
			appliquer(e)
			-- à la toute première visite, on laisse d'abord découvrir le jeu : la pastille suffit
			local retour = joueur.PlayerGui:FindFirstChild("Retour") -- « Bon retour ! » passe avant
			local occupe = COMPACTE and (e.premiereFois or (retour and retour.Fenetre.Visible))
			if e.recompense.disponible and not occupe then
				cadreCadeau.Visible = true -- on montre le cadeau dès l'arrivée s'il est disponible
			end
			return
		end
		task.wait(1)
	end
end)

-- Compte à rebours de la prochaine récompense.
task.spawn(function()
	while true do
		task.wait(1)
		if etat and not etat.recompense.disponible then
			etat.recompense.secondesAvantProchaine -= 1
			if etat.recompense.secondesAvantProchaine <= 0 then
				local ok, e = pcall(function()
					return remoteEtat:InvokeServer()
				end)
				if ok and e then
					appliquer(e)
				end
			elseif cadreCadeau.Visible then
				afficherRecompense()
			end
		end
	end
end)
