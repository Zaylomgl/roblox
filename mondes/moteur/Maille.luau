--[[
	Transforme un maillage (tableaux plats de Nature ou de Chair) en MeshPart, côté client.
	Maillage : p et n (3 par sommet), u (2 par sommet, facultatif), t (3 indices par triangle),
	c = clarté (1 par sommet) ou couleur (3 par sommet), nb = nombre de sommets.
]]

local AssetService = game:GetService("AssetService")

local Maille = {}

-- Renvoie la pièce et le centre du maillage : les sommets sont recentrés, la pièce se pose par là.
function Maille.piece(m, options, souffler)
	local ax, ay, az, bx, by, bz = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
	for k = 1, #m.p, 3 do
		local x, y, z = m.p[k], m.p[k + 1], m.p[k + 2]
		ax, ay, az = math.min(ax, x), math.min(ay, y), math.min(az, z)
		bx, by, bz = math.max(bx, x), math.max(by, y), math.max(bz, z)
	end
	local cx, cy, cz = (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2
	local e = AssetService:CreateEditableMesh()
	assert(e, "mémoire des maillages épuisée")
	local sommets, normales, uvs, teintes = {}, {}, {}, {}
	local palette = {}
	local couleurs = #m.c == m.nb * 3
	for k = 1, m.nb do
		local a, b = k * 3, k * 2
		sommets[k] = e:AddVertex(Vector3.new(m.p[a - 2] - cx, m.p[a - 1] - cy, m.p[a] - cz))
		normales[k] = e:AddNormal(Vector3.new(m.n[a - 2], m.n[a - 1], m.n[a]))
		if m.u then
			uvs[k] = e:AddUV(Vector2.new(m.u[b - 1], m.u[b]))
		end
		-- peu de teintes différentes : elles sont partagées
		local r, v, l
		if couleurs then
			r, v, l = m.c[a - 2], m.c[a - 1], m.c[a]
			r, v, l = math.floor(r * 24 + 0.5) / 24, math.floor(v * 24 + 0.5) / 24, math.floor(l * 24 + 0.5) / 24
		else
			r = math.clamp(math.floor(m.c[k] * 12 + 0.5) / 12, 0, 1)
			v, l = r, r
		end
		local cle = r * 10000 + v * 100 + l
		palette[cle] = palette[cle] or e:AddColor(Color3.new(r, v, l), 1)
		teintes[k] = palette[cle]
		if k % 200 == 0 then
			souffler()
		end
	end
	for k = 1, #m.t, 3 do
		local a, b, c = m.t[k], m.t[k + 1], m.t[k + 2]
		local f = e:AddTriangle(sommets[a], sommets[b], sommets[c])
		e:SetFaceNormals(f, { normales[a], normales[b], normales[c] })
		if m.u then
			e:SetFaceUVs(f, { uvs[a], uvs[b], uvs[c] })
		end
		e:SetFaceColors(f, { teintes[a], teintes[b], teintes[c] })
		if k % 300 == 1 then
			souffler()
		end
	end
	-- Version figée : elle ne compte plus dans la mémoire limitée des maillages modifiables.
	local contenu, fige = Content.fromObject(e), false
	pcall(function()
		local resultat, c = AssetService:CreateDataModelContentAsync(contenu)
		if resultat == Enum.CreateContentResult.Success then
			contenu, fige = c, true
		end
	end)
	local p = AssetService:CreateMeshPartAsync(contenu, {
		CollisionFidelity = options.collision or Enum.CollisionFidelity.Box,
		RenderFidelity = options.finesse or Enum.RenderFidelity.Precise,
	})
	if fige then
		e:Destroy()
	end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Color = Color3.new(1, 1, 1)
	return p, Vector3.new(cx, cy, cz)
end

return Maille
