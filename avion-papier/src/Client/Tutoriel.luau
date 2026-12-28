--[[
	Guide des premières minutes : une consigne à l'écran et une flèche au-dessus
	de l'endroit où aller, jusqu'au premier achat d'avion puis au premier
	entraînement. L'étape (0 à 3) est gardée dans le profil.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Catalogue = require(Partage.Catalogue)
local Guide = require(Partage.Guide)
local Textes = require(Partage.Textes)
local Etat = require(script.Parent.Etat)
local UI = require(script.Parent.UI)
local VolClient = require(script.Parent.VolClient)

local Tutoriel = {}

local joueur = Players.LocalPlayer
local bandeau: Frame
local texte: TextLabel
local fleche: BillboardGui
local envoye = -1

local function terrain(): Model?
	local dossier = workspace:FindFirstChild("Terrains")
	for _, modele in (dossier and dossier:GetChildren()) or {} do
		if modele:GetAttribute("Proprietaire") == joueur.UserId then
			return modele :: Model
		end
	end
	return nil
end

local function viser(nomPiece: string?)
	local modele = terrain()
	local piece = modele and nomPiece and modele:FindFirstChild(nomPiece)
	fleche.Adornee = if piece and piece:IsA("BasePart") then piece else nil
	fleche.Enabled = fleche.Adornee ~= nil
end

local function passer(etape: number)
	if envoye < etape then
		envoye = etape
		task.spawn(Etat.action, "tutoriel", etape)
	end
end

local function actualiser()
	local p = Etat.profil
	if not p then
		return
	end
	local etape = p.tutoriel or 0
	local consigne: string? = nil
	if etape == 0 then
		if (p.lancers or 0) >= 1 then
			passer(1)
		elseif VolClient.phase == "vol" then
			consigne = Textes.t("tuto_3")
			viser(nil)
		elseif VolClient.surPasDeTir then
			consigne = Textes.t("tuto_2")
			viser(nil)
		else
			consigne = Textes.t("tuto_1")
			viser("PasDeTir")
		end
	elseif etape == 1 then
		local nombre = 0
		for _ in p.avions or {} do
			nombre += 1
		end
		if nombre > 1 then
			passer(2)
		else
			local prix = Catalogue.AVIONS[2].prix
			local modele = terrain()
			local tirelire = (modele and modele:GetAttribute("Tirelire")) or 0
			local argent = p.argent or 0
			if argent >= prix then
				-- assez d'argent : on montre le bouton des avions
				consigne = Textes.t("tuto_acheter")
				viser(nil)
			elseif tirelire >= 50 and tirelire >= argent * 0.25 then
				-- l'argent attend dans la tirelire : il faut marcher sur la dalle verte
				consigne = Textes.t("tuto_encaisser", "$" .. tostring(math.floor(tirelire)))
				viser("Encaissement")
			else
				consigne = Textes.t("tuto_4") .. "  ($" .. tostring(math.floor(argent)) .. " / $" .. prix .. ")"
				viser(if not VolClient.surPasDeTir then "PasDeTir" else nil)
			end
		end
	elseif etape == 2 then
		if (p.puissance or 0) > 0 then
			passer(3)
		else
			consigne = Textes.t("tuto_5")
			viser("Soufflerie")
		end
	else
		viser(nil)
	end
	-- Règle commune (Partage/Guide) : rien au milieu de l'écran pendant un vol.
	local phase = VolClient.phase
	bandeau.Visible = Guide.visible(etape, phase, consigne ~= nil, UI.panneauOuvert() ~= nil)
	bandeau.Position = if Guide.enBas(phase) then UDim2.new(0.5, 0, 1, -20) else UDim2.new(0.5, 0, 1, -228)
	if not Guide.fleche(phase) then
		fleche.Enabled = false
	end
	if consigne then
		texte.Text = consigne
	end
end

function Tutoriel.demarrer()
	local racine = UI.racine()
	bandeau = UI.cadre({
		Name = "Tutoriel",
		BackgroundColor3 = UI.C.fond,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -228),
		Size = UDim2.fromOffset(560, 56),
		Visible = false,
		ZIndex = 9,
		Trait = UI.C.jaune,
		Parent = racine,
	})
	texte = UI.texte({
		Text = "",
		TextSize = 24,
		Ajuste = true,
		Position = UDim2.fromOffset(12, 4),
		Size = UDim2.new(1, -24, 1, -8),
		ZIndex = 10,
		Parent = bandeau,
	})

	fleche = Instance.new("BillboardGui")
	fleche.Name = "FlecheTutoriel"
	fleche.Size = UDim2.fromOffset(90, 90)
	fleche.AlwaysOnTop = true
	fleche.Enabled = false
	fleche.StudsOffsetWorldSpace = Vector3.new(0, 12, 0)
	local signe = Instance.new("TextLabel")
	signe.Size = UDim2.fromScale(1, 1)
	signe.BackgroundTransparency = 1
	signe.Text = "▼"
	signe.TextScaled = true
	signe.Font = Enum.Font.FredokaOne
	signe.TextColor3 = UI.C.jaune
	signe.TextStrokeTransparency = 0
	signe.Parent = fleche
	fleche.Parent = joueur:WaitForChild("PlayerGui")
	local dernierePhase = VolClient.phase
	RunService.RenderStepped:Connect(function()
		-- la consigne suit le changement de phase à l'image près (jauge, vol, éclosion)
		if VolClient.phase ~= dernierePhase then
			dernierePhase = VolClient.phase
			actualiser()
		end
		if fleche.Enabled then
			fleche.StudsOffsetWorldSpace = Vector3.new(0, 12 + math.sin(os.clock() * 4) * 1.5, 0)
		end
	end)

	Etat.ecouter(function(genre)
		if genre == "etat" or genre == "maj" then
			actualiser()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.3)
			actualiser()
		end
	end)
end

return Tutoriel
