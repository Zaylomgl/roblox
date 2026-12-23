--[[
	Essai d'un joueur imprévisible, dans le VRAI Roblox Studio. À exécuter côté CLIENT pendant un essai
	(Play), dans n'importe quel monde ouvert, une fois le personnage arrivé. Il ne fait pas partie du jeu.

	Pendant trois à quatre minutes, le personnage fait ce que font les robots du dépôt, mais avec la
	vraie physique : marcher dans les quatre sens, sauter, monter et descendre vite, tourner en selle,
	ouvrir l'aile, actionner ce qui est à portée, mourir en selle, insister une fois mort, repartir.
	Chaque ligne commence par [Essai] ; la dernière donne le total. Ne rien toucher pendant l'essai.

	Le personnage marche avec MoveTo : essayé dans Studio, Humanoid:Move y reste sans effet, parce que
	les contrôles du joueur redonnent leur ordre à chaque image.
	Il marche jusqu'aux boutons au lieu de s'y téléporter : la garde du serveur le ramènerait.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local joueur = Players.LocalPlayer
local versServeur = ReplicatedStorage:WaitForChild("MondeMessages"):WaitForChild("VersServeur") :: RemoteEvent
local fautes, faits = 0, 0

local function dire(ok: boolean, quoi: string, detail: string?)
	faits += 1
	if ok then
		print(`[Essai] ✔ {quoi}{if detail then " : " .. detail else ""}`)
	else
		fautes += 1
		warn(`[Essai] ✖ {quoi}{if detail then " : " .. detail else ""}`)
	end
end

local function corps(): (Model?, Humanoid?, BasePart?)
	local perso = joueur.Character
	if not perso then
		return nil, nil, nil
	end
	return perso, perso:FindFirstChildOfClass("Humanoid"), perso:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function accroches(): { string }
	local liste = {}
	local perso = corps()
	for _, o in if perso then perso:GetChildren() else {} do
		if string.find(o.Name, "^Accroche_") then
			table.insert(liste, o.Name)
		end
	end
	return liste
end

local function monture(): Model?
	local perso = corps()
	for _, o in if perso then perso:GetChildren() else {} do
		local nom = o.Name
		if nom == "Accroche_cheval" or string.find(nom, "^Accroche_selle") or string.find(nom, "^Accroche_voiture") then
			return o :: Model
		end
	end
	return nil
end

-- Ce qui doit rester vrai après chaque geste.
local function sain(quand: string)
	local perso, h, r = corps()
	if not perso or not h or not r then
		return dire(false, quand, "plus de personnage")
	end
	local liste, vus = accroches(), {}
	for _, nom in liste do
		if vus[nom] then
			return dire(false, quand, nom .. " accroché deux fois")
		end
		vus[nom] = true
	end
	local sur = perso:GetAttribute("Monture")
	local porte = monture() ~= nil or vus.Accroche_barque == true
	if (sur ~= nil) ~= porte then
		return dire(false, quand, `attribut Monture = {tostring(sur)}, accroché : {table.concat(liste, ", ")}`)
	elseif vus.Accroche_planeur and porte then
		return dire(false, quand, "aile ouverte sur une monture")
	elseif r.Anchored or r.CFrame.Position.Y ~= r.CFrame.Position.Y or r.CFrame.Position.Y < -200 then
		return dire(false, quand, `personnage figé ou tombé, en {tostring(r.CFrame.Position)}`)
	end
	return dire(
		true,
		quand,
		`vitesse {math.floor(h.WalkSpeed)}, porte : {if #liste > 0 then table.concat(liste, ", ") else "rien"}`
	)
end

local function sauter()
	local _, h = corps()
	if h then
		h:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

local function arreter()
	local _, h, r = corps()
	if h and r then
		h:MoveTo(r.CFrame.Position)
	end
end

-- Marche `duree` secondes dans une direction ; renvoie la distance parcourue et le demi-tour manqué.
local function marcher(sens: Vector3, duree: number): (number, number)
	local _, h, r = corps()
	if not h or not r then
		return 0, 180
	end
	local depart = r.CFrame.Position
	h:MoveTo(depart + sens * 150)
	task.wait(duree)
	local trajet = (r.CFrame.Position - depart) * Vector3.new(1, 0, 1)
	local face = r.CFrame.LookVector * Vector3.new(1, 0, 1)
	arreter()
	local angle = if trajet.Magnitude > 2 then math.deg(trajet:Angle(face)) else 0
	-- le long d'un mur ou d'un poteau, on glisse de côté : ce n'est pas marcher de travers
	local filtre = RaycastParams.new()
	filtre.FilterDescendantsInstances = { r.Parent :: Instance }
	filtre.FilterType = Enum.RaycastFilterType.Exclude
	filtre.RespectCanCollide = true
	for _, cote in { -1.2, 0, 1.2 } do
		local a = r.CFrame.Position + Vector3.new(-sens.Z, 0, sens.X) * cote
		local touche = workspace:Raycast(a, sens * 5, filtre)
		if touche and angle > 35 then
			print(`[Essai] · glisse de {math.floor(angle)}° contre {touche.Instance:GetFullName()}`)
			angle = 0
		end
	end
	return trajet.Magnitude, angle
end

-- Jambes de part et d'autre de la monture, et non droites dans son corps.
local function jambesEcartees(): (boolean, string)
	local perso, _, r = corps()
	local g, d = perso and perso:FindFirstChild("LeftFoot"), perso and perso:FindFirstChild("RightFoot")
	if not r or not g or not d then
		return false, "pieds introuvables : le personnage est-il en R15 ?"
	end
	local xg = r.CFrame:PointToObjectSpace((g :: BasePart).CFrame.Position).X
	local xd = r.CFrame:PointToObjectSpace((d :: BasePart).CFrame.Position).X
	local joint = (perso :: Model):FindFirstChild("LeftHip", true)
	return xg < -0.9 and xd > 0.9,
		`pieds à {math.floor(xg * 10) / 10} et {math.floor(xd * 10) / 10}, articulation {if joint
			then joint.ClassName
			else "absente"}`
end

-- Le cheval regarde-t-il là où va son cavalier ? Ses morceaux les plus hauts sont ceux de la tête.
local function chevalDevant(): (boolean?, string)
	local m, _, _, r = monture(), corps()
	if not m or not r or m.Name ~= "Accroche_cheval" then
		return nil, ""
	end
	local tete: BasePart? = nil
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Peau" then
			if not tete or p.CFrame.Position.Y > tete.CFrame.Position.Y then
				tete = p
			end
		end
	end
	if not tete then
		return nil, "" -- pas encore dessiné
	end
	local ecart = (r :: BasePart).CFrame:PointToObjectSpace((tete :: BasePart).CFrame.Position)
	return ecart.Z < -1 and math.abs(ecart.X) < 1.5,
		`tête à {math.floor(-ecart.Z * 10) / 10} studs devant, {math.floor(math.abs(ecart.X) * 10) / 10} de côté`
end

local QUATRE = { Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }

local function tourner(quand: string)
	local mieux = 0
	for k, sens in QUATRE do
		local d, angle = marcher(sens, 1.4)
		mieux = math.max(mieux, d)
		local _, _, r = corps()
		local m = monture()
		if m and m.PrimaryPart and r then
			-- la monture est-elle tournée comme le personnage ? (sa soudure garde sa pose d'origine)
			local soudure = m.PrimaryPart:FindFirstChildOfClass("Weld")
			if soudure then
				local avant = (m.PrimaryPart.CFrame * soudure.C0.Rotation:Inverse()).LookVector
				angle = math.max(angle, math.deg(avant:Angle(r.CFrame.LookVector)))
			end
		end
		if d > 6 and angle > 35 then
			dire(false, `{quand}, sens {k}`, `avance de travers de {math.floor(angle)}°`)
		end
	end
	dire(mieux > 8, `{quand} : avance dans au moins un sens`, `{math.floor(mieux)} studs au mieux`)
end

-- Va à pied jusqu'à `but`, en sautant quand quelque chose bloque ; vrai si c'est atteint.
local function rejoindre(but: Vector3, pres: number): boolean
	local fin, avant = os.clock() + 14, nil :: Vector3?
	local arrive = false
	while os.clock() < fin and not arrive do
		local _, h, r = corps()
		if not h or not r or h.Health <= 0 then
			break
		end
		local ici = r.CFrame.Position
		local reste = (but - ici) * Vector3.new(1, 0, 1)
		arrive = reste.Magnitude < pres
		if not arrive then
			h:MoveTo(but)
			if avant and (ici - avant).Magnitude < 1.5 then
				sauter()
			end
			avant = ici
			task.wait(0.4)
		end
	end
	arreter()
	return arrive
end

-- Les boutons d'action les plus proches, un seul de chaque sorte.
local function proches(rayon: number, combien: number): { ProximityPrompt }
	local _, _, r = corps()
	local liste = {}
	for _, p in if r then workspace:GetDescendants() else {} do
		if p:IsA("ProximityPrompt") and p.Enabled and p.Parent and p.Parent:IsA("BasePart") then
			local d = (p.Parent.CFrame.Position - (r :: BasePart).CFrame.Position).Magnitude
			if d < rayon then
				table.insert(liste, { p = p, d = d })
			end
		end
	end
	table.sort(liste, function(a, b)
		return a.d < b.d
	end)
	local choisis, vus = {}, {}
	for _, x in liste do
		if not vus[x.p.ActionText] and #choisis < combien then
			vus[x.p.ActionText] = true
			table.insert(choisis, x.p)
		end
	end
	return choisis
end

local function attendreCorps(): boolean
	local fin = os.clock() + 20
	repeat
		task.wait(0.5)
		local _, h = corps()
		if h and h.Health > 0 then
			task.wait(1.5)
			return true
		end
	until os.clock() > fin
	return false
end

-- Boutons d'action montrés à l'écran en ce moment.
local montres: { [ProximityPrompt]: boolean } = {}
local e1 = ProximityPromptService.PromptShown:Connect(function(p)
	montres[p] = true
end)
local e2 = ProximityPromptService.PromptHidden:Connect(function(p)
	montres[p] = nil
end)

print("[Essai] début : ne rien toucher")
sain("au départ")
tourner("à pied")
sauter()
task.wait(1)
sain("après un saut")

-- en selle (dans un monde à œufs, il faut d'abord avoir fait éclore un œuf)
versServeur:FireServer("monter")
task.wait(1.2)
if monture() then
	sain("en selle")
	if monture() and not string.find((monture() :: Model).Name, "voiture") then
		local ecartees, pieds = jambesEcartees()
		dire(ecartees, "jambes du cavalier visibles", pieds)
	end
	local droit, ou = chevalDevant()
	if droit ~= nil then
		dire(droit, "le cheval regarde devant lui, à l'arrêt", ou)
	end
	print("[Essai] 📸 capture maintenant : monture et cavalier, de côté (6 secondes)")
	task.wait(6)
	tourner("en selle")
	droit, ou = chevalDevant()
	if droit ~= nil then
		dire(droit, "le cheval regarde devant lui, après la course", ou)
	end
	print("[Essai] 📸 capture maintenant : juste après une course (3 secondes)")
	task.wait(3)
	sauter()
	versServeur:FireServer("planer", true)
	task.wait(1)
	sain("saut et aile demandée en selle")
	for _ = 1, 7 do
		versServeur:FireServer("monter")
		task.wait(0.12)
	end
	task.wait(1)
	sain("monter sept fois de suite")
	if not monture() then
		versServeur:FireServer("monter")
		task.wait(1)
	end
else
	print("[Essai] pas de monture ici : à refaire après avoir fait éclore un œuf")
end

-- mourir, en selle si possible, et insister
local _, h1 = corps()
if h1 then
	h1.Health = 0
	for _, demande in { "monter", "debarquer", "monter" } do
		task.wait(0.3)
		versServeur:FireServer(demande)
	end
end
dire(attendreCorps(), "réapparaît après une mort")
sain("après la mort")
dire(#accroches() == 0, "plus rien d'accroché après la mort", table.concat(accroches(), ", "))
tourner("après la mort")

-- marcher jusqu'à ce qui s'actionne, puis insister deux fois
local essais = 0
for _, p in proches(140, 5) do
	local support = p.Parent
	local venu = false
	if support and support:IsA("BasePart") then
		venu = rejoindre((support :: BasePart).CFrame.Position, 6)
	end
	task.wait(0.5)
	if not venu then
		print(`[Essai] « {p.ActionText} » pas atteint en ligne droite : à essayer à la main`)
	elseif p.Enabled and next(montres) == nil then
		dire(false, `le bouton « {p.ActionText} » se montre de près`)
	elseif p.Enabled then
		p = if montres[p] then p else next(montres) :: ProximityPrompt -- un voisin est plus proche
		essais += 1
		for _ = 1, 2 do
			p:InputHoldBegin()
			task.wait(p.HoldDuration + 0.2)
			p:InputHoldEnd()
			task.wait(0.4)
		end
		sain(`action « {p.ActionText} » deux fois`)
	end
end
if essais == 0 then
	print("[Essai] aucun bouton d'action actionné : relancer près d'un objet du mode")
end

-- demandes sans queue ni tête : rien ne doit changer
for _, x in
	{ { "voyager", "nulle part" }, { "ameliorer", "rien" }, { "debarquer" }, { "planer", 12 }, { "?" } } :: { { any } }
do
	versServeur:FireServer(table.unpack(x))
	task.wait(0.2)
end
sain("après des demandes absurdes")

e1:Disconnect()
e2:Disconnect()
print(`[Essai] FIN : {faits - fautes} ✔, {fautes} ✖`)
