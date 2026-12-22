--[[
	Grand panneau « Cliquez sur Play », visible seulement quand on ouvre le fichier dans Roblox Studio :
	le sol n'existe pas encore, et un monde vide fait croire à une panne. Le jeu le retire au démarrage.
	La caméra du fichier est placée devant (non vérifié : Studio peut garder sa propre vue).
]]

local roblox = require("@lune/roblox")
local CFrame, Color3, Enum, Instance, UDim2, Vector3 =
	roblox.CFrame, roblox.Color3, roblox.Enum, roblox.Instance, roblox.UDim2, roblox.Vector3

local M = {}

function M.poser(game, depart, def)
	local ws = game:GetService("Workspace")
	local p = Instance.new("Part")
	p.Name = "A_lire"
	p.Anchored, p.CanCollide = true, false
	p.Size = Vector3.new(64, 36, 1)
	p.CFrame = CFrame.new(depart.Position + Vector3.new(0, 60, 0))
	p.Color = Color3.fromRGB(24, 34, 48)
	p.Material = Enum.Material.SmoothPlastic
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence = 0
	g.Parent = p
	local function ligne(y, h, mot, couleur)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Position, t.Size = UDim2.fromScale(0.05, y), UDim2.fromScale(0.9, h)
		t.Text, t.TextColor3 = mot, couleur
		t.TextScaled, t.TextWrapped = true, true
		t.Font = Enum.Font.GothamBold
		t.Parent = g
	end
	local blanc = Color3.fromRGB(255, 255, 255)
	ligne(0.06, 0.16, def.titre, Color3.fromRGB(255, 206, 92))
	ligne(0.26, 0.3, "▶ Cliquez sur Play, en haut", blanc)
	ligne(0.6, 0.14, "Le sol est vide : c'est normal, il se crée au lancement.", blanc)
	ligne(0.78, 0.12, "Click Play at the top. The ground appears when the game starts.", Color3.fromRGB(170, 184, 200))
	p.Parent = ws
	local camera = ws:FindFirstChildOfClass("Camera")
	if not camera then
		camera = Instance.new("Camera")
		camera.Name = "Camera"
		camera.Parent = ws
	end
	local oeil = (p.CFrame * CFrame.new(0, 0, -52)).Position
	camera.CFrame = CFrame.lookAt(oeil, p.CFrame.Position)
	camera.Focus = p.CFrame
	ws.CurrentCamera = camera
end

return M
