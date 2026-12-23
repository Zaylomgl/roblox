--[[
	Codes cadeaux : à annoncer sur la page du jeu ou les réseaux. Un code sert une fois par
	joueur ; `gain` se compte en « prochaine amélioration », donc utile au débutant comme à
	l'ancien. Ajouter une ligne ici suffit pour créer un code.
]]

local M = {}

M.LISTE = {
	BIENVENUE = { gain = 1.5 },
	EXPLORATEUR = { gain = 1 },
	MERCI = { gain = 1 },
	NOEL2026 = { gain = 2, fin = os.time({ year = 2027, month = 1, day = 8, hour = 0 }) },
}
local ESSAIS = 10 -- codes faux par partie, contre les robots qui essaient tout

function M.entrer(_, s)
	s.donnees.codes = s.donnees.codes or {}
	s.essais = 0
end

function M.action(ctx, s, action, argument)
	if action ~= "code" then
		return false
	end
	if type(argument) ~= "string" or #argument > 40 or os.clock() - (s.dernierCode or -10) < 1 then
		return true
	end
	s.dernierCode = os.clock()
	local cle = string.upper((string.gsub(argument, "%s", "")))
	local code = M.LISTE[cle]
	if s.essais >= ESSAIS then
		ctx.noter(s, "Trop d'essais : reviens plus tard", "Too many tries: come back later", "mal")
	elseif not code then
		s.essais += 1
		ctx.noter(s, "Ce code n'existe pas", "This code doesn't exist", "mal")
	elseif s.donnees.codes[cle] then
		ctx.noter(s, "Tu as déjà utilisé ce code", "You already used this code", "mal")
	elseif code.fin and os.time() >= code.fin then
		ctx.noter(s, "Ce code est terminé", "This code has expired", "mal")
	else
		s.donnees.codes[cle] = true
		local gain = ctx.gagner(s, ctx.echelle(s) * code.gain, "code")
		ctx.noter(s, `🎟️ Code accepté ! +{gain}`, `🎟️ Code accepted! +{gain}`, "rare")
		s.change = true
	end
	return true
end

return M
