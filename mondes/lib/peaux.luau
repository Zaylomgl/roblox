--[[ Peaux des créatures pour les aperçus : mêmes maillages que dans le jeu (moteur/Chair.luau). ]]

local monde = require("./monde")

local roblox = require("@lune/roblox")

local M = {}

-- Peaux de toutes les créatures sous `racine`, placées : { { f = "Peau", p, n, k, t } }.
function M.liste(racine, place)
	local liste = {}
	local function ajouter(m)
		local texte = m:IsA("Model") and m:GetAttribute("Chair")
		if not texte then
			return
		end
		local plan = monde.Chair.lire(texte)
		plan.robe = m:GetAttribute("Robe")
		local ech, rep = m:GetAttribute("Echelle") or 1, m:GetAttribute("Repere")
		local cf = m.PrimaryPart.CFrame * roblox.CFrame.new(rep.Position * ech) * rep.Rotation
		cf = if place then place * cf else cf
		local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
		for _, q in monde.Chair.creature(plan, 1) do
			local p, n = table.create(#q.p), table.create(#q.p)
			local rx = plan.poseBras and string.sub(q.nom, 1, 4) == "bras" and plan.poseBras or 0
			local co, si = math.cos(rx), math.sin(rx)
			for k = 1, #q.p, 3 do
				local u, v, w = q.p[k] * ech, q.p[k + 1] - q.pivot[2], q.p[k + 2] - q.pivot[3]
				v, w = (v * co - w * si + q.pivot[2]) * ech, (v * si + w * co + q.pivot[3]) * ech
				p[k], p[k + 1], p[k + 2] =
					x + a * u + b * v + c * w, y + d * u + e * v + f * w, z + g * u + h * v + i * w
				u, v, w = q.n[k], q.n[k + 1], q.n[k + 2]
				v, w = v * co - w * si, v * si + w * co
				n[k], n[k + 1], n[k + 2] = a * u + b * v + c * w, d * u + e * v + f * w, g * u + h * v + i * w
			end
			table.insert(liste, {
				f = "Peau",
				p = p,
				n = n,
				k = q.c,
				t = q.t,
				m = q.matiere or (monde.Chair.CHOSES[plan.g] and "lisse" or nil),
				a = q.transparence,
			})
		end
	end
	ajouter(racine)
	for _, m in racine:GetDescendants() do
		ajouter(m)
	end
	return liste
end

return M
