--[[
	Sons du jeu. Les identifiants sont vides tant qu'ils n'ont pas été choisis
	dans la boutique de créateurs de Roblox (sons gratuits) : un son sans
	identifiant est simplement ignoré. Réglages : profil.reglages.sons / musique.
]]

local SoundService = game:GetService("SoundService")

local Sons = {}

-- Tous ces sons ont été mis en ligne par le compte « Roblox » lui-même (boutique de
-- créateurs, recherche du 27/12/2026, prix 0). Ils ont été choisis d'après leur nom :
-- personne ne les a encore écoutés dans le jeu.
Sons.IDS = {
	lancer = "rbxassetid://15675024286", -- Roblox_UI_Whoosh_01
	anneau = "rbxassetid://16480570986", -- Roblox_Pinball_Bumper_Low_Bells_02
	parfait = "rbxassetid://15675043410", -- Roblox_UI_Tonal_Stinger
	atterrissage = "rbxassetid://16480567946", -- Roblox_Pinball_Bumper_Weighted_Click_01
	eclosion = "rbxassetid://15675055424", -- Roblox_UI_Cute_Pop
	eclosion_rare = "rbxassetid://15675016548", -- Roblox_UI_Piano_Hello
	achat = "rbxassetid://17208380755", -- Roblox GUI - Purchase
	encaisse = "rbxassetid://127645268874265", -- CoinTransfer_01
	clic = "rbxassetid://15675032796", -- Roblox_UI_Small_Click
	erreur = "rbxassetid://15675062723", -- Roblox_UI_Whistle_Low
	zone = "rbxassetid://15675046931", -- Roblox_UI_Sweep
	evenement = "rbxassetid://17208361335", -- Roblox GUI - Notification High
	musique = "",
}

Sons.actifs = true
local cache = {}

function Sons.jouer(nom: string, hauteur: number?)
	local id = Sons.IDS[nom]
	-- « EssaiMuet » : attribut posé sur Workspace pendant les essais dans Studio.
	if not Sons.actifs or not id or id == "" or workspace:GetAttribute("EssaiMuet") then
		return
	end
	local son = cache[nom]
	if not son then
		son = Instance.new("Sound")
		son.Name = nom
		son.SoundId = id
		son.Volume = 0.6
		son.Parent = SoundService
		cache[nom] = son
	end
	son.PlaybackSpeed = hauteur or 1
	son:Play()
end

function Sons.musique(active: boolean)
	local id = Sons.IDS.musique
	if id == "" or workspace:GetAttribute("EssaiMuet") then
		return
	end
	local son = cache.musique
	if not son then
		son = Instance.new("Sound")
		son.Name = "Musique"
		son.SoundId = id
		son.Volume = 0.25
		son.Looped = true
		son.Parent = SoundService
		cache.musique = son
	end
	if active and not son.IsPlaying then
		son:Play()
	elseif not active then
		son:Stop()
	end
end

return Sons
