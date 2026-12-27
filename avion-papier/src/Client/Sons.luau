--[[
	Sons du jeu. Les identifiants sont vides tant qu'ils n'ont pas été choisis
	dans la boutique de créateurs de Roblox (sons gratuits) : un son sans
	identifiant est simplement ignoré. Réglages : profil.reglages.sons / musique.
]]

local SoundService = game:GetService("SoundService")

local Sons = {}

Sons.IDS = {
	lancer = "",
	anneau = "",
	parfait = "",
	atterrissage = "",
	eclosion = "",
	eclosion_rare = "",
	achat = "",
	encaisse = "",
	clic = "",
	erreur = "",
	musique = "",
}

Sons.actifs = true
local cache = {}

function Sons.jouer(nom: string, hauteur: number?)
	local id = Sons.IDS[nom]
	if not Sons.actifs or not id or id == "" then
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
	if id == "" then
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
