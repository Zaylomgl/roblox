--[[
	Bilan d'essai (client) : dans Roblox Studio seulement. Un bouton « Bilan » ouvre une fiche qui dit,
	en mots simples, ce qui marche et ce qui ne marche pas : une photo de cette fiche suffit pour
	savoir quoi réparer. Il dit aussi ce qu'il reste à essayer, et fait avancer le jeu d'un coup.
]]

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

if not RunService:IsStudio() then
	return
end

local joueur = Players.LocalPlayer
local O = require(ReplicatedStorage:WaitForChild("MondeEcran"):WaitForChild("Outils")).pour(joueur)
local dire, creer, texte, arrondi = O.dire, O.creer, O.texte, O.arrondi
local monde = workspace:WaitForChild("Monde")
local BON, MOYEN, MAL = "✅", "🟠", "❌"

local ecran = O.ecran("Bilan", 40)
local fenetre = O.fenetre(creer("Frame", {
	Name = "Fenetre",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(0.9, 0, 0.9, 0),
	BackgroundColor3 = O.FOND,
	BackgroundTransparency = 0.03,
	Visible = false,
	ZIndex = 60,
	Parent = ecran,
}, {
	arrondi(18),
	creer("UIStroke", { Color = O.OR, Thickness = 2 }),
	creer("UISizeConstraint", { MaxSize = Vector2.new(620, 430) }),
}))
texte({
	Name = "Titre",
	Position = UDim2.fromOffset(20, 10),
	Size = UDim2.new(1, -90, 0, 30),
	TextColor3 = O.OR,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = dire("📋 Bilan d'essai : prenez une photo de cette fiche", "📋 Test report: take a photo of this card"),
	ZIndex = 61,
	Parent = fenetre,
}, 20)
local corps = texte({
	Name = "Lignes",
	Position = UDim2.fromOffset(20, 46),
	Size = UDim2.new(1, -40, 1, -112),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true,
	Text = dire("Encore quelques secondes…", "A few more seconds…"),
	ZIndex = 61,
	Parent = fenetre,
}, 17)

-- Fluidité : moyenne et pire seconde, mesurées une fois le monde affiché
local images, secondes, pire = 0, 0, math.huge
local cette, depuis = 0, os.clock()
RunService.RenderStepped:Connect(function()
	cette += 1
	local d = os.clock() - depuis
	if d >= 1 then
		if joueur.Character and (monde:GetAttribute("Avancement") or 0) >= 1 then
			images += cette
			secondes += d
			pire = math.min(pire, cette / d)
		end
		cette, depuis = 0, os.clock()
	end
end)

local miennes, combien = {}, 0
LogService.MessageOut:Connect(function(message, genre)
	if genre == Enum.MessageType.MessageError then
		combien += 1
		if #miennes < 3 and not table.find(miennes, message) then
			table.insert(miennes, string.sub(message, 1, 160))
		end
	end
end)

local recu = nil
local function dessiner()
	if not recu then
		return
	end
	local l = {}
	local function ligne(etat, fr, en)
		table.insert(l, `{etat} {dire(fr, en)}`)
	end
	local duree = recu.duree and `{math.floor(recu.duree)} s`
	if recu.rates > 0 then
		ligne(MAL, `Sol : {recu.rates} morceaux manquent`, `Ground: {recu.rates} pieces missing`)
	elseif recu.relief < 1 then
		local part = math.floor(recu.relief * 100)
		ligne(MOYEN, `Sol : en cours, {part} %`, `Ground: in progress, {part}%`)
	else
		ligne(BON, `Sol : complet en {duree or "?"}`, `Ground: complete in {duree or "?"}`)
	end
	if recu.ecart then
		local e = string.format("%.1f", recu.ecart)
		ligne(
			if math.abs(recu.ecart) < 0.6 then BON else MAL,
			`Hauteur du sol : {e} stud d'écart`,
			`Ground height: {e} stud off`
		)
	end
	for _, o in
		{
			{ "NaturePrete", "Arbres", "Trees", "NatureEchec" },
			{ "Creatures", "Animaux et personnages", "Animals and characters", "" },
		}
	do
		local v = monde:GetAttribute(o[1])
		if v == "3d" then
			ligne(BON, `{o[2]} : modèles détaillés`, `{o[3]}: detailed models`)
		elseif v then
			ligne(
				MAL,
				`{o[2]} : formes simples, Roblox a refusé les modèles`,
				`{o[3]}: simple shapes, Roblox refused`
			)
		else
			ligne(MOYEN, `{o[2]} : pas encore dessinés`, `{o[3]}: not drawn yet`)
		end
	end
	if secondes >= 3 then
		local n = math.floor(images / secondes + 0.5)
		local bas = math.floor(pire + 0.5)
		ligne(
			if n >= 45 then BON elseif n >= 28 then MOYEN else MAL,
			`Fluidité : {n} images par seconde (au pire {bas})`,
			`Smoothness: {n} frames per second (worst {bas})`
		)
	end
	local ok, memoire = pcall(function()
		return math.floor(Stats:GetTotalMemoryUsageMb())
	end)
	if ok then
		ligne(if memoire < 2500 then BON else MOYEN, `Mémoire : {memoire} Mo`, `Memory: {memoire} MB`)
	end
	-- avant les erreurs : elles peuvent être longues
	local n, pas = recu.faits, recu.faits + #recu.reste
	if #recu.reste == 0 then
		ligne(BON, `Premiers pas : les {pas} sont faits`, `First steps: all {pas} done`)
	else
		local suite = recu.reste[1]
		ligne(
			MOYEN,
			`Premiers pas : {n} sur {pas}. À essayer : {suite.fr}`,
			`First steps: {n} of {pas}. Try this: {suite.en}`
		)
	end
	local total = recu.nombre + combien
	if total == 0 then
		ligne(BON, "Aucune erreur", "No errors")
	else
		ligne(MAL, `{total} erreurs, dont :`, `{total} errors, including:`)
		for _, liste in { recu.erreurs, miennes } do
			for _, e in liste do
				table.insert(l, "• " .. e)
			end
		end
	end
	corps.Text = table.concat(l, "\n")
end

local function basculer()
	fenetre.Visible = not fenetre.Visible
	dessiner()
end
O.bouton({
	Name = "Fermer",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 8),
	Size = UDim2.fromOffset(44, 44),
	Text = "X",
	ZIndex = 62,
	Parent = fenetre,
}, basculer)
O.bouton({
	Name = "Avancer",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.new(1, -40, 0, 44),
	BackgroundColor3 = O.OR,
	Text = dire("⏩ Avancer : voir la suite sans attendre", "⏩ Skip ahead: see more without waiting"),
	ZIndex = 62,
	Parent = fenetre,
}, function()
	ReplicatedStorage.MondeMessages.VersServeur:FireServer("avancer")
end)
O.boutonColonne("Bilan", "📋", 90, basculer)

ReplicatedStorage:WaitForChild("MondeMessages"):WaitForChild("VersJoueur").OnClientEvent:Connect(function(m)
	if m.type == "bilan" then
		recu = m
		dessiner()
	end
end)
