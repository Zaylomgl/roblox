--[[
	Barques : on embarque à une amarre, et l'écran du joueur dirige (Merveilles.client). Le serveur
	accroche la barque, borne la vitesse et ramène à terre.
]]

local M = {}
local VITESSE = 46

function M.debarquer(ctx, s)
	if not s.barque then
		return
	end
	s.barque.modele:Destroy()
	s.barque = nil
	s.joueur.Character:SetAttribute("Monture", nil)
	ctx.envoyer(s, { type = "barque" })
	-- la terre la plus proche, sinon on nage
	local racine = ctx.racine(s)
	if racine and ctx.vivant(s) then
		local p = racine.CFrame.Position
		for d = 0, 40, 5 do
			for k = 0, 15 do
				local x, z = p.X + math.cos(k * math.pi / 8) * d, p.Z + math.sin(k * math.pi / 8) * d
				local h, eau = ctx.R.hauteur(x, z), ctx.R.niveauEau(x, z)
				if (not eau or h > eau + 0.5) and h < p.Y + 12 and ctx.R.pente(x, z) < 1 then
					return ctx.placer(s, Vector3.new(x, h + 3.5, z))
				end
			end
		end
	end
end

local function embarquer(ctx, s, m)
	if s.barque or s.tyro or (ctx.Mode.aPied and ctx.Mode.aPied(s)) then
		return ctx.noter(s, "Impossible maintenant", "You can't do that now", "mal")
	end
	ctx.descendre(s)
	ctx.replier(s)
	local p, vers = m:GetAttribute("Depart"), m:GetAttribute("Vers")
	-- assis sur le banc du milieu (1,69 de haut, 0,9 en arrière) : la coque descend et avance d'autant ;
	-- sa quille plonge de 0,45, donc le plancher (0,92) reste au sec
	ctx.placer(s, p + Vector3.new(0, 2.54, 0), p + Vector3.new(0, 2.54, 0) + vers)
	local modele = ctx.accrocher(s, "barque", CFrame.new(0, -2.99, -0.9))
	if modele then
		s.barque = { modele = modele }
		s.joueur.Character:SetAttribute("Monture", "barque")
		ctx.envoyer(s, { type = "barque", eau = p.Y, vitesse = VITESSE })
		ctx.signaler(s, "barque", 1)
	end
end

function M.demarrer(ctx)
	for _, m in ctx.monde.Amarres:GetChildren() do
		ctx.invite(m.PrimaryPart, {
			fr = "Embarquer",
			en = "Board",
			objetFr = "Barque",
			objetEn = "Rowboat",
			distance = 14,
		}, function(s)
			embarquer(ctx, s, m)
		end)
	end
end

function M.action(ctx, s, action)
	if action == "debarquer" then
		M.debarquer(ctx, s)
		return true
	end
	return false
end

function M.apparu(_, s)
	s.barque = nil
end

function M.pas(ctx)
	for _, s in ctx.sessions do
		if s.barque then
			ctx.systemes.Garde.elan(s, VITESSE, 1.5)
		end
	end
end

return M
