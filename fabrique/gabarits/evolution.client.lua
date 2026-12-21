-- Interface du format « +1 / évolution » (LocalScript installé par le script de construction).
-- Elle affiche ce que le serveur envoie et transmet les demandes du joueur ; elle ne décide
-- de rien. Pensée pour le téléphone : gros boutons, tailles relatives, pouce à droite.
-- Français si le compte Roblox est en français, anglais sinon.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local joueur = Players.LocalPlayer
local R = require(ReplicatedStorage:WaitForChild("Parcours_Regles"))
local dossierMessages = ReplicatedStorage:WaitForChild("Evolution")
local versJoueur = dossierMessages:WaitForChild("VersJoueur")
local versServeur = dossierMessages:WaitForChild("VersServeur")
local map = workspace:WaitForChild("Parcours")
local barrieres = map:WaitForChild("Barrieres")
local collectibles = map:WaitForChild("Collectibles")

local TEXTES = {
	en = {
		ramasse = "Walk into the orbs to get stronger ⚡",
		objectifForme = "Next form: %s",
		objectifPortail = "Reach %s ⚡ to open the gate",
		objectifPortailOuvert = "Gate open! Go to zone %d ➜",
		objectifTrophee = "Reach %s ⚡ and touch the trophy 🏆",
		objectifTropheeOuvert = "Touch the trophy! 🏆",
		objectifFin = "Rebirth to win again 🔄",
		renaitre = "Rebirth ×%d",
		renaitrePrix = "%s ⚡",
		renaitrePret = "READY!",
		ameliorations = "Upgrades",
		puissance = "Power +25%",
		vitesse = "Speed",
		aimant = "Magnet",
		niveau = "Lv %d / %d",
		max = "MAX",
		evolution = "EVOLVED! %s",
		renaissance = "REBIRTH! Power ×%d forever",
		portailFerme = "Locked: you need %s ⚡",
		nouvelleZone = "Zone %d unlocked!",
		pasAssez = "You need %d crystals",
		amelioration = "Upgraded!",
		trophee = "YOU WIN! 🏆 %d",
	},
	fr = {
		ramasse = "Marche sur les orbes pour devenir plus fort ⚡",
		objectifForme = "Prochaine forme : %s",
		objectifPortail = "Atteins %s ⚡ pour ouvrir le portail",
		objectifPortailOuvert = "Portail ouvert ! Va dans la zone %d ➜",
		objectifTrophee = "Atteins %s ⚡ et touche le trophée 🏆",
		objectifTropheeOuvert = "Touche le trophée ! 🏆",
		objectifFin = "Renais pour regagner 🔄",
		renaitre = "Renaître ×%d",
		renaitrePrix = "%s ⚡",
		renaitrePret = "PRÊT !",
		ameliorations = "Améliorer",
		puissance = "Puissance +25 %",
		vitesse = "Vitesse",
		aimant = "Aimant",
		niveau = "Niv. %d / %d",
		max = "MAX",
		evolution = "ÉVOLUTION ! %s",
		renaissance = "RENAISSANCE ! Puissance ×%d pour toujours",
		portailFerme = "Fermé : il faut %s ⚡",
		nouvelleZone = "Zone %d débloquée !",
		pasAssez = "Il faut %d cristaux",
		amelioration = "Amélioré !",
		trophee = "GAGNÉ ! 🏆 %d",
	},
}
local T = TEXTES.en
do
	local ok, langue = pcall(function()
		return joueur.LocaleId
	end)
	if ok and type(langue) == "string" and string.sub(langue, 1, 2) == "fr" then
		T = TEXTES.fr
	end
end

local FOND = Color3.fromRGB(26, 24, 38)
local FOND_CLAIR = Color3.fromRGB(48, 44, 68)
local BLANC = Color3.fromRGB(255, 255, 255)
local OR = Color3.fromRGB(255, 205, 84)
local VERT = Color3.fromRGB(96, 214, 140)
local GRIS = Color3.fromRGB(150, 146, 170)
local ACCENT = map:GetAttribute("CouleurAura") or OR
local POLICE = Enum.Font.FredokaOne

local etat = nil

--------------------------------------------------------------------------------
-- Construction de l'interface
--------------------------------------------------------------------------------

local function creer(classe, props, enfants)
	local objet = Instance.new(classe)
	for cle, valeur in pairs(props) do
		if cle ~= "Parent" then
			objet[cle] = valeur
		end
	end
	for _, enfant in ipairs(enfants or {}) do
		enfant.Parent = objet
	end
	objet.Parent = props.Parent
	return objet
end

local function arrondi(rayon)
	return creer("UICorner", { CornerRadius = UDim.new(0, rayon) })
end

local function contour(couleur, epaisseur)
	return creer("UIStroke", { Color = couleur, Thickness = epaisseur, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

local function texte(props, tailleMax)
	props.BackgroundTransparency = 1
	props.Font = POLICE
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or BLANC
	props.TextStrokeColor3 = FOND
	props.TextStrokeTransparency = 0.4
	return creer("TextLabel", props, { creer("UITextSizeConstraint", { MaxTextSize = tailleMax or 28 }) })
end

local ecran = creer("ScreenGui", {
	Name = "InterfaceEvolution",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = joueur:WaitForChild("PlayerGui"),
})

-- Bas de l'écran : puissance, barre jusqu'à la prochaine forme, objectif en clair.
local panneau = creer("Frame", {
	Name = "Puissance",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -14),
	Size = UDim2.new(0.5, 0, 0, 96),
	BackgroundTransparency = 1,
	Parent = ecran,
}, { creer("UISizeConstraint", { MaxSize = Vector2.new(460, 96), MinSize = Vector2.new(230, 96) }) })
local textePuissance = texte({ Name = "Valeur", Size = UDim2.new(1, 0, 0, 40), Text = "0 ⚡", TextColor3 = OR, Parent = panneau }, 38)
local fondBarre = creer("Frame", {
	Name = "Barre",
	Position = UDim2.new(0, 0, 0, 42),
	Size = UDim2.new(1, 0, 0, 24),
	BackgroundColor3 = FOND,
	BackgroundTransparency = 0.15,
	Parent = panneau,
}, { arrondi(12), contour(FOND_CLAIR, 2) })
local jauge = creer("Frame", { Name = "Jauge", Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = ACCENT, BorderSizePixel = 0, Parent = fondBarre }, { arrondi(12) })
local texteForme = texte({ Name = "Forme", Size = UDim2.new(1, 0, 1, 0), Text = R.FORMES[1], ZIndex = 2, Parent = fondBarre }, 18)
local texteObjectif = texte({ Name = "Objectif", Position = UDim2.new(0, 0, 0, 70), Size = UDim2.new(1, 0, 0, 24), Text = T.ramasse, Parent = panneau }, 20)

-- Droite : renaître, améliorer.
local function grosBouton(nom, icone, hauteur)
	local b = creer("TextButton", {
		Name = nom,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, hauteur),
		Size = UDim2.new(0, 112, 0, 72),
		BackgroundColor3 = FOND,
		BackgroundTransparency = 0.1,
		Text = "",
		AutoButtonColor = true,
		Parent = ecran,
	}, { arrondi(14) })
	local trait = contour(FOND_CLAIR, 3)
	trait.Parent = b
	texte({ Name = "Icone", Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(1, 0, 0, 26), Text = icone, Parent = b }, 24)
	local titre = texte({ Name = "Titre", Position = UDim2.new(0, 4, 0, 30), Size = UDim2.new(1, -8, 0, 20), Text = "", Parent = b }, 17)
	local sous = texte({ Name = "Sous", Position = UDim2.new(0, 4, 0, 50), Size = UDim2.new(1, -8, 0, 18), Text = "", TextColor3 = GRIS, Parent = b }, 15)
	return b, titre, sous, trait
end
local boutonRenaitre, titreRenaitre, sousRenaitre, traitRenaitre = grosBouton("Renaitre", "🔄", -120)
local boutonAmeliorer, titreAmeliorer, sousAmeliorer = grosBouton("Ameliorer", "⬆", -36)
titreAmeliorer.Text = T.ameliorations
sousAmeliorer.Text = "⚡ 👟 🧲"

-- Panneau des trois améliorations.
local volet = creer("Frame", {
	Name = "Ameliorations",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -134, 0.5, -36),
	Size = UDim2.new(0, 270, 0, 204),
	BackgroundColor3 = FOND,
	BackgroundTransparency = 0.08,
	Visible = false,
	Parent = ecran,
}, { arrondi(16), contour(ACCENT, 2) })
local lignes = {}
for cle, amelioration in pairs(R.AMELIORATIONS) do
	local cadre = creer("Frame", {
		Name = cle,
		Position = UDim2.new(0, 10, 0, 10 + (amelioration.ordre - 1) * 62),
		Size = UDim2.new(1, -20, 0, 58),
		BackgroundColor3 = FOND_CLAIR,
		Parent = volet,
	}, { arrondi(12) })
	texte({ Position = UDim2.new(0, 6, 0, 8), Size = UDim2.new(0, 40, 0, 40), Text = amelioration.icone, Parent = cadre }, 32)
	texte({ Position = UDim2.new(0, 50, 0, 6), Size = UDim2.new(0, 108, 0, 24), Text = T[cle], TextXAlignment = Enum.TextXAlignment.Left, Parent = cadre }, 20)
	local niveau = texte({ Position = UDim2.new(0, 50, 0, 31), Size = UDim2.new(0, 108, 0, 20), Text = "", TextColor3 = GRIS, TextXAlignment = Enum.TextXAlignment.Left, Parent = cadre }, 16)
	local acheter = creer("TextButton", {
		Name = "Acheter",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, 78, 0, 44),
		BackgroundColor3 = OR,
		TextColor3 = FOND,
		Font = POLICE,
		TextScaled = true,
		Text = "",
		Parent = cadre,
	}, { arrondi(10), creer("UITextSizeConstraint", { MaxTextSize = 20 }) })
	acheter.Activated:Connect(function()
		versServeur:FireServer("ameliorer", cle)
	end)
	lignes[cle] = { niveau = niveau, acheter = acheter }
end
boutonAmeliorer.Activated:Connect(function()
	volet.Visible = not volet.Visible
end)
boutonRenaitre.Activated:Connect(function()
	if etat and etat.puissance >= R.coutRenaissance(etat.renaissances) then
		versServeur:FireServer("renaitre")
	end
end)

--------------------------------------------------------------------------------
-- Sensations : sons, chiffres qui s'envolent, bandeau, zoom
--------------------------------------------------------------------------------

local function son(nom, volume)
	return creer("Sound", { Name = nom, SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = volume, Parent = ecran })
end
local sonOrbe, sonGrand = son("SonOrbe", 0.12), son("SonGrand", 0.3)
local serie, derniereOrbe = 0, 0

-- Le son monte quand on enchaîne les orbes, et redescend si l'on s'arrête.
local function sonnerOrbe()
	local maintenant = os.clock()
	serie = (maintenant - derniereOrbe < 1.2) and math.min(serie + 1, 12) or 0
	derniereOrbe = maintenant
	sonOrbe.PlaybackSpeed = 1.3 + serie * 0.07
	sonOrbe:Play()
end

local volants = 0
local function envoler(message, couleur)
	if volants >= 6 then
		return -- pas plus de six à la fois : l'écran reste lisible
	end
	volants += 1
	local decalage = ((volants * 37) % 90) - 45
	local label = texte({
		Name = "Gain",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, decalage * 2, 0.62, 0),
		Size = UDim2.new(0, 150, 0, 34),
		Text = message,
		TextColor3 = couleur,
		Parent = ecran,
	}, 30)
	local mouvement = TweenService:Create(label, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, decalage * 2, 0.5, 0),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	mouvement.Completed:Connect(function()
		volants -= 1
		label:Destroy()
	end)
	mouvement:Play()
end

local bandeau = texte({
	Name = "Bandeau",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0.16, 0),
	Size = UDim2.new(0.7, 0, 0.1, 0),
	Text = "",
	Visible = false,
	Parent = ecran,
}, 60)
local numeroBandeau = 0
local function afficherBandeau(message, couleur, duree)
	numeroBandeau += 1
	local numero = numeroBandeau
	bandeau.Text = message
	bandeau.TextColor3 = couleur
	bandeau.Visible = true
	task.delay(duree or 2.2, function()
		if numero == numeroBandeau then
			bandeau.Visible = false
		end
	end)
end

local function secousse()
	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = 82
		TweenService:Create(camera, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = 70 }):Play()
	end
	sonGrand.PlaybackSpeed = 0.8
	sonGrand:Play()
end

local ANNONCES = {
	evolution = function(forme)
		afficherBandeau(string.format(T.evolution, R.FORMES[forme]), ACCENT, 2.5)
		secousse()
	end,
	renaissance = function(multiplicateur)
		afficherBandeau(string.format(T.renaissance, multiplicateur), VERT, 3)
		secousse()
	end,
	nouvelleZone = function(zone)
		afficherBandeau(string.format(T.nouvelleZone, zone), OR)
		secousse()
	end,
	trophee = function(nb)
		afficherBandeau(string.format(T.trophee, nb), OR, 5)
		secousse()
	end,
	portailFerme = function(cout)
		afficherBandeau(string.format(T.portailFerme, R.abreger(cout)), BLANC, 1.6)
	end,
	pasAssez = function(prix)
		afficherBandeau(string.format(T.pasAssez, prix), BLANC, 1.6)
	end,
	amelioration = function()
		afficherBandeau(T.amelioration, VERT, 1.2)
		sonGrand.PlaybackSpeed = 1.4
		sonGrand:Play()
	end,
	cristal = function(nb)
		envoler("+" .. nb .. " 🔮", Color3.fromRGB(206, 170, 255))
		sonnerOrbe()
	end,
}

--------------------------------------------------------------------------------
-- Affichage de l'état envoyé par le serveur
--------------------------------------------------------------------------------

-- Une seule consigne à la fois : c'est le tutoriel, et il ne s'arrête jamais.
local function objectif()
	local p = etat
	if p.renaissances == 0 and p.zone == 1 and p.forme == 1 then
		return T.ramasse
	end
	local cout = R.coutPassage(p.zone)
	if p.zone < R.NB_ZONES then
		if p.puissance >= cout then
			return string.format(T.objectifPortailOuvert, p.zone + 1)
		end
		return string.format(T.objectifPortail, R.abreger(cout))
	end
	if p.tropheeDuCycle then
		return T.objectifFin
	elseif p.puissance >= cout then
		return T.objectifTropheeOuvert
	end
	return string.format(T.objectifTrophee, R.abreger(cout))
end

local function afficher()
	local p = etat
	textePuissance.Text = R.abreger(p.puissance) .. " ⚡"
	local bas, haut = R.SEUILS[p.forme], R.SEUILS[p.forme + 1]
	local part = haut and math.clamp((p.puissance - bas) / (haut - bas), 0, 1) or 1
	jauge.Size = UDim2.new(part, 0, 1, 0)
	texteForme.Text = R.FORMES[p.forme] .. (haut and ("  ➜  " .. R.FORMES[p.forme + 1]) or "")
	texteObjectif.Text = objectif()

	local prixRenaitre = R.coutRenaissance(p.renaissances)
	local pret = p.puissance >= prixRenaitre
	titreRenaitre.Text = string.format(T.renaitre, p.renaissances + 2)
	sousRenaitre.Text = pret and T.renaitrePret or string.format(T.renaitrePrix, R.abreger(prixRenaitre))
	sousRenaitre.TextColor3 = pret and VERT or GRIS
	traitRenaitre.Color = pret and VERT or FOND_CLAIR

	for cle, ligne in pairs(lignes) do
		local niveau = p.niveaux[cle] or 0
		local prix = R.prixAmelioration(cle, niveau)
		ligne.niveau.Text = string.format(T.niveau, niveau, R.AMELIORATIONS[cle].max)
		ligne.acheter.Text = prix and ("🔮 " .. prix) or T.max
		ligne.acheter.BackgroundColor3 = prix and OR or GRIS
	end

	-- Les portails déjà payés s'ouvrent à l'écran de ce joueur seulement.
	for _, rideau in ipairs(barrieres:GetChildren()) do
		local ouvert = rideau:GetAttribute("Numero") < p.zone or p.puissance >= R.coutPassage(rideau:GetAttribute("Numero"))
		rideau.Transparency = ouvert and 1 or 0.55
	end
end

versJoueur.OnClientEvent:Connect(function(genre, a, b)
	if genre == "etat" then
		etat = a
		if a.orbes > 0 and a.gain >= 1 then
			envoler("+" .. R.abreger(a.gain), OR)
			sonnerOrbe()
		end
		afficher()
	elseif genre == "annonce" and ANNONCES[a] then
		ANNONCES[a](b)
	end
end)
versServeur:FireServer("pret")

--------------------------------------------------------------------------------
-- Orbes de l'île où l'on est : elles flottent (dessiné ici, pour ne rien coûter au serveur)
--------------------------------------------------------------------------------

-- Sur une grande map, Roblox peut n'envoyer les pièces lointaines que plus tard (streaming) :
-- on suit donc celles qui arrivent et celles qui repartent.
local orbes = {} -- [zone] = { [pièce] = position de repos }
local function suivreOrbe(piece)
	if piece.Name == "Orbe" then
		local zone = piece:GetAttribute("Zone")
		orbes[zone] = orbes[zone] or {}
		orbes[zone][piece] = piece.CFrame
	end
end
for _, piece in ipairs(collectibles:GetChildren()) do
	suivreOrbe(piece)
end
collectibles.ChildAdded:Connect(suivreOrbe)
collectibles.ChildRemoved:Connect(function(piece)
	local liste = orbes[piece:GetAttribute("Zone")]
	if liste then
		liste[piece] = nil
	end
end)
local temps = 0
RunService.Heartbeat:Connect(function(dt)
	temps += dt
	local liste = etat and orbes[etat.zone]
	for piece, repos in pairs(liste or {}) do
		piece.CFrame = repos * CFrame.new(0, 0.45 * math.sin(temps * 2.4 + repos.Position.X * 0.5), 0)
	end
end)
