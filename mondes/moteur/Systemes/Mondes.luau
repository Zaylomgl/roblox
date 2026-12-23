--[[
	Nos autres mondes : ceux qui ont leur page Roblox (pipeline/experience.json) sont proposés dans le
	carnet, onglet « Ensemble », et l'on y part d'un bouton. Tant qu'un seul monde est publié, rien n'est montré.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Configuration = require(ReplicatedStorage:WaitForChild("Partage"):WaitForChild("Configuration"))

local M = {}

local PAUSE = 8 -- secondes entre deux départs demandés
local mondes = Configuration.MONDES or {}

local function rate(ctx, s)
	ctx.noter(s, "Voyage impossible pour l'instant", "Can't travel there right now", "mal")
end

function M.demarrer(ctx)
	if not mondes[1] then
		return
	end
	TeleportService.TeleportInitFailed:Connect(function(joueur)
		local s = ctx.sessions[joueur]
		if s then
			rate(ctx, s)
		end
	end)
end

function M.action(ctx, s, action, argument)
	if action ~= "autre_monde" then
		return false
	end
	local m = type(argument) == "number" and mondes[argument]
	if not m or os.clock() - (s.depart or -PAUSE) < PAUSE then
		return true
	end
	s.depart = os.clock()
	ctx.noter(s, `🌍 En route pour {m.titre}…`, `🌍 Off to {m.titre}…`, "rare")
	task.spawn(function() -- la progression est enregistrée au départ du joueur, comme d'habitude
		if not pcall(TeleportService.TeleportAsync, TeleportService, m.placeId, { s.joueur }) then
			rate(ctx, s)
		end
	end)
	return true
end

function M.etat(_, _, message)
	if mondes[1] then
		message.mondes = {}
		for k, m in mondes do
			message.mondes[k] = { titre = `{m.emoji} {m.titre}`, fr = m.fr, en = m.en }
		end
	end
end

return M
