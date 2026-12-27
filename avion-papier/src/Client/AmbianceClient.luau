--[[
	Change doucement la lumière selon la zone que la caméra survole :
	couleur du ciel, brume, heure et teinte.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Ambiances = require(Partage.Ambiances)
local Catalogue = require(Partage.Catalogue)

local AmbianceClient = {}

AmbianceClient.zone = Catalogue.ZONES[1]

function AmbianceClient.demarrer()
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
	local couleurs = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
		or Instance.new("ColorCorrectionEffect", Lighting)
	local camera = workspace.CurrentCamera
	local heure = Lighting.ClockTime
	RunService.RenderStepped:Connect(function(dt)
		local zone = Catalogue.zoneDe(math.max(0, camera.CFrame.Position.Z)) or Catalogue.ZONES[1]
		AmbianceClient.zone = zone
		local a = Ambiances.de(zone.id)
		local k = math.clamp(dt * 1.6, 0, 1)
		atmosphere.Color = atmosphere.Color:Lerp(a.ciel, k)
		atmosphere.Decay = atmosphere.Decay:Lerp(a.brume, k)
		atmosphere.Density = atmosphere.Density + (a.densite - atmosphere.Density) * k
		couleurs.TintColor = couleurs.TintColor:Lerp(a.teinte, k)
		-- l'heure prend le chemin le plus court sur le cadran de 24 heures
		local ecart = (a.heure - heure + 12) % 24 - 12
		heure = (heure + ecart * k) % 24
		Lighting.ClockTime = heure
	end)
end

return AmbianceClient
