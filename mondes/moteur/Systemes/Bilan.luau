--[[
	Bilan d'essai (serveur) : dans Roblox Studio seulement, rassemble ce qui a marché ou non pour que
	la personne qui essaie n'ait qu'une photo à prendre. Rien de tout cela n'existe dans le jeu publié.
]]

local LogService = game:GetService("LogService")
local RunService = game:GetService("RunService")

local M = {}
local actif = false
local erreurs, nombre = {}, 0 -- textes différents, total
local depuis = 0

function M.preparer(ctx)
	actif = RunService:IsStudio()
	ctx.monde:SetAttribute("Essai", actif)
	if not actif then
		return
	end
	M.debut = os.clock()
	LogService.MessageOut:Connect(function(message, genre)
		if genre == Enum.MessageType.MessageError then
			nombre += 1
			if #erreurs < 4 and not table.find(erreurs, message) then
				table.insert(erreurs, string.sub(message, 1, 160))
			end
		end
	end)
end

function M.pas(ctx, dt)
	if not actif then
		return
	end
	local fait = ctx.monde:GetAttribute("Avancement") or 0
	if fait >= 1 and not M.duree then
		M.duree = os.clock() - M.debut
	end
	depuis += dt
	if depuis < 3 then
		return
	end
	depuis = 0
	for _, s in ctx.sessions do
		if s.pret and s.ecranPret then
			ctx.envoyer(s, {
				type = "bilan",
				relief = fait,
				duree = M.duree,
				rates = ctx.monde:GetAttribute("BlocsRates") or 0,
				erreurs = erreurs,
				nombre = nombre,
			})
		end
	end
end

return M
