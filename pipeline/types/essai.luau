--[[
	Fautes volontaires : controler.sh vérifie que chaque ligne marquée « FAUTE » est signalée, et
	aucune autre. Ce fichier n'est jamais exécuté.
]]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local bloc = Instance.new("Part")
bloc.Size = Vector3.new(1, 2, 3) * 2
bloc.CFrame = CFrame.new(0, 5, 0) * CFrame.Angles(0, math.pi, 0) + Vector3.yAxis
bloc.Material = Enum.Material.Neon
bloc.Taille = 3 -- FAUTE : propriété inconnue
bloc.Color = "rouge" -- FAUTE : un texte au lieu d'une couleur
bloc.Material = Enum.Material.Lave -- FAUTE : matière inconnue
bloc.AssemblyMass = 3 -- FAUTE : lecture seule
bloc.Color = Color3.new(1, 0, 0) * 2 -- FAUTE : une couleur ne se multiplie pas

local coin = bloc.CFrame * Vector3.new(1, 1, 1)
print(coin.X, coin.LookVector) -- FAUTE : un point n'a pas de direction

local cadre = Instance.new("Frame", bloc)
cadre.Position = UDim2.fromScale(0.5, 0.5)
cadre.TextSize = 12 -- FAUTE : un cadre n'a pas de texte
cadre:FindFirstChild("Titre").TextSize = 12

Players.PlayerAdded:Connect(function(joueur)
	print(joueur.Name, joueur.PlayerGui, joueur.Pseudo) -- FAUTE : un joueur n'a pas de Pseudo
	joueur:Kick("trop", "de", "raisons") -- FAUTE : un seul argument attendu
end)

bloc.Velocity = Vector3.yAxis -- FAUTE : abandonnée par Roblox, voir AssemblyLinearVelocity

local function animer(objet, but)
	TweenService:Create(objet, TweenInfo.new(1), but):Jouer() -- FAUTE : la méthode s'appelle Play
end
animer(cadre, { Position = UDim2.new() })
