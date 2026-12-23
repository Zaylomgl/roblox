--[[
	Badges Roblox : cinq par monde (Contenu.badges), donnés d'après ce que la sauvegarde sait déjà. Un
	ancien joueur reçoit donc les siens à sa prochaine visite. Tant qu'un badge n'existe pas sur la page
	du jeu (identifiant à 0), rien n'est demandé à Roblox et rien n'est montré.
]]

local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Configuration = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Configuration"))

local M = {}

local PAUSE = 5 -- secondes entre deux passages : Roblox limite le nombre de demandes par minute
local REPOS = 60 -- après un refus ou une panne
local attente = PAUSE
local liste = {}

function M.demarrer(ctx)
	for _, b in ctx.Contenu.badges(ctx.def.mode) do
		b.id = (Configuration.BADGES or {})[b.cle] or 0
		if b.id ~= 0 then
			table.insert(liste, b)
		end
	end
end

function M.entrer(_, s)
	s.donnees.badges = s.donnees.badges or {}
end

-- Ce badge est-il mérité ?
function M.merite(ctx, s, b): boolean
	if b.fait == "guide" then
		return s.donnees.aventure.guide > #ctx.systemes.Carnet.guide
	elseif b.fait == "lieux" then
		return ctx.compter(s.donnees.lieux) >= #ctx.def.lieux
	end
	return (s.donnees.compte[b.fait] or 0) >= b.n
end

-- Demande le badge à Roblox. Il n'est noté comme donné que si Roblox le confirme, ou dit qu'on l'a déjà.
local function donner(s, b)
	s.badge = true
	local ok, donne = pcall(BadgeService.AwardBadgeAsync, BadgeService, s.joueur.UserId, b.id)
	if not (ok and donne) then
		ok, donne = pcall(BadgeService.UserHasBadgeAsync, BadgeService, s.joueur.UserId, b.id)
	end
	if ok and donne then
		s.donnees.badges[b.cle] = true
	else
		s.badgeRepos = os.clock() + REPOS
	end
	s.badge = nil
end

function M.pas(ctx, dt)
	attente -= dt
	if attente > 0 or not liste[1] then
		return
	end
	attente = PAUSE
	for _, s in ctx.sessions do
		if s.pret and not s.badge and os.clock() >= (s.badgeRepos or 0) then
			for _, b in liste do
				if not s.donnees.badges[b.cle] and M.merite(ctx, s, b) then
					task.spawn(donner, s, b) -- un à la fois, sans faire attendre le jeu
					break
				end
			end
		end
	end
end

return M
