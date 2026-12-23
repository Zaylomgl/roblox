--[[
	Bilan d'essai (serveur) : dans Roblox Studio seulement, rassemble ce qui a marché ou non pour que
	la personne qui essaie n'ait qu'une photo à prendre, et avance le jeu sur demande : cinq minutes
	suffisent pour voir la suite. Rien de tout cela n'existe dans le jeu publié.
]]

local LogService = game:GetService("LogService")
local RunService = game:GetService("RunService")

local M = { AVANCE = 30 } -- ce que donne « Avancer », en gains habituels du joueur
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

-- Premiers pas déjà faits, et ceux qu'il reste à essayer.
local function essais(ctx, s)
	local faits, reste = 0, {}
	for _, etape in ctx.systemes.Carnet.guide do
		if (s.donnees.compte[etape.fait] or 0) >= etape.n then
			faits += 1
		else
			table.insert(reste, { fr = etape.fr, en = etape.en })
		end
	end
	return faits, reste
end

function M.action(ctx, s, action)
	if action ~= "avancer" then
		return false
	end
	if actif and s.pret and os.clock() - (s.avance or -1) >= 1 then
		s.avance = os.clock()
		local gain = ctx.gagner(s, ctx.echelle(s) * M.AVANCE, "essai")
		if ctx.Mode.avancer then
			ctx.Mode.avancer(ctx, s)
		end
		ctx.noter(s, `⏩ Essai : +{gain}`, `⏩ Test: +{gain}`, "bien")
	end
	return true
end

function M.pas(ctx, dt)
	if not actif then
		return
	end
	local fait = ctx.monde:GetAttribute("Avancement") or 0
	if fait >= 1 and not M.duree then
		M.duree = os.clock() - M.debut
		M.ecart = ctx.systemes.Sol.ecart(ctx)
	end
	depuis += dt
	if depuis < 3 then
		return
	end
	depuis = 0
	for _, s in ctx.sessions do
		if s.pret and s.ecranPret then
			local faits, reste = essais(ctx, s)
			ctx.envoyer(s, {
				type = "bilan",
				faits = faits,
				reste = reste,
				relief = fait,
				duree = M.duree,
				ecart = M.ecart,
				rates = ctx.monde:GetAttribute("BlocsRates") or 0,
				erreurs = erreurs,
				nombre = nombre,
			})
		end
	end
end

return M
