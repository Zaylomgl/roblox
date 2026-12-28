-- Doublure de Client/UI pour essais/client.luau : des objets d'interface en tables simples,
-- avec les signaux dont VolClient et Eclosion se servent. Rien ne s'affiche.
local UI = { objets = {}, messages = {} }

local function signal()
	local s = { connexions = {} }
	function s:Connect(fonction)
		local connexion = { Connected = true, _f = fonction }
		function connexion:Disconnect()
			connexion.Connected = false
		end
		table.insert(s.connexions, connexion)
		return connexion
	end
	function s:Fire(...)
		for _, connexion in table.clone(s.connexions) do
			if connexion.Connected then
				connexion._f(...)
			end
		end
	end
	return s
end

local function objet(classe, proprietes)
	local o = {
		ClassName = classe,
		Visible = true,
		Detruit = false,
		MouseButton1Down = signal(),
		MouseButton1Up = signal(),
		MouseLeave = signal(),
		Activated = signal(),
	}
	for cle, valeur in proprietes or {} do
		o[cle] = valeur
	end
	function o:Destroy()
		o.Detruit = true
	end
	table.insert(UI.objets, o)
	return o
end

UI.C = setmetatable({}, {
	__index = function()
		return Color3.new(1, 1, 1)
	end,
})

function UI.creer(classe, proprietes)
	return objet(classe, proprietes)
end
function UI.cadre(proprietes)
	return objet("Frame", proprietes)
end
function UI.texte(proprietes)
	return objet("TextLabel", proprietes)
end
function UI.bouton(proprietes)
	return objet("TextButton", proprietes)
end
function UI.coin() end
function UI.trait() end
function UI.ancrerHaut() end
function UI.racine()
	UI._racine = UI._racine or objet("Frame", { Name = "Racine" })
	return UI._racine
end
function UI.message(texte)
	table.insert(UI.messages, texte)
end
function UI.panneauOuvert()
	return nil
end

-- Pour l'essai : le dernier objet créé qui porte ce nom.
function UI.trouver(nom)
	for rang = #UI.objets, 1, -1 do
		if UI.objets[rang].Name == nom then
			return UI.objets[rang]
		end
	end
	return nil
end

return UI
