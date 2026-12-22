--[[
	Mesures anonymes du tableau de bord Roblox : où les débutants s'arrêtent, combien de temps ils
	attendent, si le jeu est fluide sur leur appareil. Rien d'autre n'est relevé, ni nom ni message.

	Entonnoir des débutants (Creator Hub, « Onboarding funnel »), une fois par joueur dans sa vie :
	  1. le monde est affiché ; 2. premiers pas ; 3 et suivantes : les étapes du guide (Carnet).
	Mesures : LoadingSeconds, FramesPerSecond, SessionMinutes.
]]

local M = { AVANT_GUIDE = 2, PAS = 20 }

local function etape(ctx, s, n, nom)
	local a = s.donnees.aventure
	if a.entonnoir < n then
		a.entonnoir = n
		ctx.mesurer("etape", s, n, nom)
	end
end

-- Étape `n` du guide réussie.
function M.guide(ctx, s, n, nom)
	etape(ctx, s, n + M.AVANT_GUIDE, nom)
end

function M.entrer(_, s)
	local a = s.donnees.aventure
	if type(a.entonnoir) ~= "number" or a.entonnoir ~= a.entonnoir then
		-- joueurs d'avant cette mesure : ils ne sont plus débutants là où le guide les a laissés
		a.entonnoir = if a.guide > 1 then a.guide - 1 + M.AVANT_GUIDE else 0
	end
	s.mesures = { arrivee = os.clock() }
end

function M.apparu(ctx, s)
	local m = s.mesures
	if m.affiche then
		return
	end
	m.affiche = os.clock()
	ctx.mesurer("valeur", s, "LoadingSeconds", math.floor((m.affiche - m.arrivee) * 10) / 10)
	etape(ctx, s, 1, "World shown")
end

function M.pas(ctx)
	for _, s in ctx.sessions do
		local m = s.mesures
		if m and m.affiche and s.donnees.aventure.entonnoir < 2 then
			local racine = ctx.racine(s)
			if racine then
				local p = racine.CFrame.Position
				m.depart = m.depart or p
				if (p - m.depart).Magnitude > M.PAS then
					etape(ctx, s, 2, "First steps")
				end
			end
		end
	end
end

-- Première panne d'un système sur ce serveur : visible dans le tableau de bord, sans rien d'autre.
function M.panne(ctx, ou)
	for _, s in ctx.sessions do
		s.change = s.change or M.proprietaire(s.joueur) -- son carnet le montre aussitôt
	end
	for _, s in ctx.sessions do
		ctx.mesurer("valeur", s, "SystemError_" .. string.sub(string.gsub(ou, "[^%w]", "_"), 1, 30), 1)
		return
	end
end

-- Propriétaire du jeu, ou n'importe qui dans Studio. Un jeu de groupe n'en a pas d'unique.
function M.proprietaire(joueur)
	if game:GetService("RunService"):IsStudio() then
		return true
	end
	local ok, oui = pcall(function()
		return game.CreatorType == Enum.CreatorType.User and game.CreatorId == joueur.UserId
	end)
	return ok and oui
end

-- Les pannes de ce serveur, montrées au seul propriétaire dans « Mes chiffres ».
function M.etat(ctx, s, message)
	if next(ctx.pannes) and M.proprietaire(s.joueur) then
		local liste = {}
		for ou, n in ctx.pannes do
			table.insert(liste, { ou = ou, n = n })
		end
		table.sort(liste, function(a, b)
			return a.n > b.n
		end)
		message.pannes = liste
	end
end

-- Images par seconde, envoyées une seule fois par l'appareil du joueur.
function M.action(ctx, s, action, valeur)
	if action ~= "fluidite" then
		return false
	end
	if type(valeur) == "number" and valeur > 0 and valeur <= 1000 and not s.mesures.fluide then
		s.mesures.fluide = true
		ctx.mesurer("valeur", s, "FramesPerSecond", math.floor(valeur + 0.5))
	end
	return true
end

function M.sortir(ctx, s)
	if s.mesures and s.mesures.affiche then
		ctx.mesurer("valeur", s, "SessionMinutes", math.floor((os.clock() - s.mesures.arrivee) / 6) / 10)
	end
end

return M
