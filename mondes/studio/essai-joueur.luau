--[[
	Essai d'un joueur imprévisible, dans le VRAI Roblox Studio. À exécuter côté CLIENT pendant un essai
	(Play), dans n'importe quel monde ouvert, une fois le personnage arrivé. Il ne fait pas partie du jeu.

	Pendant deux à trois minutes, le personnage fait ce que font les robots du dépôt, mais avec la
	vraie physique : marcher dans les quatre sens, sauter, monter et descendre vite, tourner en selle,
	ouvrir l'aile, actionner ce qui est à portée, mourir en selle, insister une fois mort, repartir.
	Chaque ligne commence par [Essai] ; la dernière donne le total. Ne rien toucher pendant l'essai.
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

-- Marche `duree` secondes dans une direction ; renvoie la distance parcourue et le demi-tour manqué.
local function marcher(sens: Vector3, duree: number): (number, number)
	local _, h, r = corps()
	if not h or not r then
		return 0, 180
	end
	local depart, fin = r.CFrame.Position, os.clock() + duree
	while os.clock() < fin do
		h:Move(sens, false)
		task.wait()
	end
	local trajet = (r.CFrame.Position - depart) * Vector3.new(1, 0, 1)
	local face = r.CFrame.LookVector * Vector3.new(1, 0, 1)
	h:Move(Vector3.zero, false)
	local angle = if trajet.Magnitude > 2 then math.deg(trajet:Angle(face)) else 0
	return trajet.Magnitude, angle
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
local _, h0 = corps()
if h0 then
	h0.Jump = true
end
task.wait(1)
sain("après un saut")

-- en selle (dans un monde à œufs, il faut d'abord avoir fait éclore un œuf)
versServeur:FireServer("monter")
task.wait(1.2)
if monture() then
	sain("en selle")
	print("[Essai] 📸 capture maintenant : monture et cavalier, de côté (6 secondes)")
	task.wait(6)
	tourner("en selle")
	print("[Essai] 📸 capture maintenant : juste après une course (3 secondes)")
	task.wait(3)
	local _, h = corps()
	if h then
		h.Jump = true
	end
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

-- actionner ce qui est à portée, deux fois chacun
local essais = 0
for p in table.clone(montres) do
	if essais < 6 and p.Enabled then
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
	print("[Essai] aucun bouton d'action à portée : relancer près d'un objet du mode")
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
