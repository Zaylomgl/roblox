--[[ Chasse au trésor : un indice à la fois, un coffre enterré, puis l'indice suivant. Sans fin. ]]

local M = { liste = {} }

local CHAUD, CREUSER, DUREE = 75, 9, 1.2

function M.preparer(ctx)
	M.liste = ctx.Parcours.tresors(ctx.R)
end

-- Chaque joueur suit son propre ordre, toujours le même : pas de course au même coffre.
function M.actuel(s)
	local n = #M.liste
	if n == 0 then
		return nil
	end
	local fait = s.donnees.tresors or 0
	local pas = if n % 7 == 0 then 11 else 7
	return M.liste[(s.joueur.UserId + fait * pas) % n + 1]
end

function M.entrer(_, s)
	s.donnees.tresors = s.donnees.tresors or 0
end

function M.etat(_, s, message)
	local t = M.actuel(s)
	message.tresor = t and { fr = t.fr, en = t.en, n = s.donnees.tresors }
end

function M.pas(ctx, dt)
	for _, s in ctx.sessions do
		local t = s.pret and M.actuel(s)
		local racine = t and ctx.vivant(s) and ctx.racine(s)
		if racine then
			local p = racine.CFrame.Position
			local d = math.sqrt((p.X - t.x) ^ 2 + (p.Z - t.z) ^ 2)
			local proche = d < CHAUD and math.abs(p.Y - t.y) < 60
			if proche ~= (s.chaud == true) then
				s.chaud = proche
				ctx.envoyer(s, { type = "tresor", point = if proche then Vector3.new(t.x, t.y, t.z) else nil })
				if proche then
					ctx.noter(
						s,
						"🔥 Tu brûles ! Le trésor est tout près",
						"🔥 You're hot! The treasure is close",
						"bien"
					)
				end
			end
			if d < CREUSER and math.abs(p.Y - t.y) < 14 then
				s.creuse = (s.creuse or 0) + dt
				if s.creuse >= DUREE then
					s.creuse, s.chaud = 0, false
					s.donnees.tresors += 1
					ctx.envoyer(s, { type = "tresor", ouvert = Vector3.new(t.x, t.y, t.z) })
					local gain = ctx.gagner(s, ctx.echelle(s) * 0.9, "tresor")
					ctx.noter(
						s,
						`💰 Trésor n° {s.donnees.tresors} déterré ! +{gain}`,
						`💰 Treasure #{s.donnees.tresors} dug up! +{gain}`,
						"rare"
					)
					ctx.signaler(s, "tresor", 1)
					local suite = M.actuel(s)
					ctx.noter(s, `🧭 Indice suivant : {suite.fr}`, `🧭 Next clue: {suite.en}`, "bien")
					s.change = true
				end
			else
				s.creuse = 0
			end
		end
	end
end

return M
