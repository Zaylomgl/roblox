--[[
	Le terrain d'un joueur (enclos ou potager), commun aux modes où chacun a le sien : huit places
	par serveur, une enseigne à son nom, l'endroit où il apparaît.
]]

local M = {}

local ABSENCE_MAX, PART = 2 * 3600, 0.25 -- ce que rapportent les animaux sans leur maître : deux heures au plus, au quart

-- Les huit terrains du dossier, tous libres : { [numéro] = modèle }.
function M.libres(dossier, prefixe: string)
	local libres = {}
	for k = 1, 8 do
		libres[k] = dossier[prefixe .. k]
	end
	return libres
end

function M.nommer(terrain, nom: string)
	for _, t in terrain.Enseigne:GetDescendants() do
		if t.Name == "Nom" then
			t.Text = nom
		end
	end
end

-- Donne un terrain libre au joueur ; sans place, il est prévenu et renvoyé (nil).
function M.attribuer(s, libres)
	local k, terrain = next(libres)
	if not terrain then -- huit terrains : régler « Server Size » sur 8 dans le Creator Hub
		s.joueur:Kick("Serveur complet (8 joueurs) / Server full (8 players)")
		return nil
	end
	libres[k] = nil
	s.numero = k
	M.nommer(terrain, s.joueur.Name)
	return terrain
end

function M.rendre(s, libres, terrain)
	M.nommer(terrain, "Libre · Open")
	libres[s.numero] = terrain
end

-- Devant chez soi (calculé par lib/depart.luau), sinon à sa porte.
function M.arrivee(terrain): CFrame
	return terrain:GetAttribute("Arrivee")
		or CFrame.new(terrain:GetAttribute("Porte") + Vector3.new(0, 4, 0)) * terrain:GetPivot().Rotation
end

-- Gains pendant l'absence, d'après l'heure du départ (donnees.vu). `fr`, `en` : ce qui a travaillé.
function M.absence(ctx, s, revenu: number, fr: string, en: string)
	local absence = math.min(ABSENCE_MAX, os.time() - (s.donnees.vu or os.time()))
	local gain = math.floor(revenu * absence * PART)
	if absence > 60 and gain > 0 then
		ctx.gagner(s, gain, "absence")
		task.delay(
			3,
			ctx.noter,
			s,
			`💤 Tes {fr} ont gagné {gain} pendant ton absence`,
			`💤 Your {en} earned {gain} while you were away`,
			"rare"
		)
	end
end

return M
