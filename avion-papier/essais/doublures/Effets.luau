-- Doublure de Client/Effets pour essais/client.luau : chaque effet est compté, rien ne
-- s'affiche. Effets.pannes[nom] = n fait échouer le n-ième appel de cet effet, une fois.
local Effets = { appels = {}, pannes = {}, derniereVitesse = nil, reduit = false }

local function noter(nom)
	local nombre = (Effets.appels[nom] or 0) + 1
	Effets.appels[nom] = nombre
	local panne = Effets.pannes[nom]
	if panne and nombre >= panne then
		Effets.pannes[nom] = nil
		error("panne simulée dans Effets." .. nom, 0)
	end
end

function Effets.camera()
	noter("camera")
	return CFrame.new(), 0
end
function Effets.vitesse(intensite)
	noter("vitesse")
	Effets.derniereVitesse = intensite
end
function Effets.rayons()
	noter("rayons")
	return { Position = nil }
end
for _, nom in
	{
		"secouer",
		"coupDeZoom",
		"eclat",
		"poussiere",
		"onde",
		"colonne",
		"confettis",
		"eclair",
		"texte",
		"pieces",
		"rebond",
	}
do
	Effets[nom] = function()
		noter(nom)
	end
end

return Effets
