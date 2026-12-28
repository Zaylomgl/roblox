-- Doublure de Partage/Bestiaire pour essais/client.luau : des maquettes en tables, qui
-- comptent leur destruction. Bestiaire.panne = "oeuf" ou "creer" fait échouer la fabrique.
local Bestiaire = { panne = nil, maquettes = {} }

local function maquette(nom)
	local m = { Nom = nom, Parent = nil, Detruit = false }
	function m:PivotTo() end
	function m:GetScale()
		return 1
	end
	function m:ScaleTo() end
	function m:GetBoundingBox()
		return CFrame.new(), Vector3.new(4, 4, 4)
	end
	function m:Destroy()
		m.Detruit = true
	end
	table.insert(Bestiaire.maquettes, m)
	return m
end

function Bestiaire.oeuf()
	if Bestiaire.panne == "oeuf" then
		error("panne simulée : œuf", 0)
	end
	return maquette("oeuf")
end
function Bestiaire.creer()
	if Bestiaire.panne == "creer" then
		error("panne simulée : créature", 0)
	end
	return maquette("creature")
end

return Bestiaire
