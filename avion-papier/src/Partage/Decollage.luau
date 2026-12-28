--[[
	Décollage : l'animation du lancer, avant que l'avion suive sa trajectoire.

	Demande de Théo du 27/12/2026 : « il faudrait une animation lors du lancement ».
	Le lancer se joue en deux temps, comme un élastique :
	  1. l'armement  : l'avion recule sur le pas de tir, se cabre, tremble de plus en plus ;
	  2. la détente  : il repart d'un coup vers l'avant et rejoint le début de sa trajectoire.

	Ce module ne donne que des courbes sans unité, entre 0 et 1, en fonction du temps écoulé
	depuis le lancer. VolClient les traduit en position, en angle, en champ de vision et en
	effets. Module pur : contrôlé hors Roblox par essais/decollage.luau (continuité, bornes,
	retour exact au point de départ). Le rendu dans le moteur n'est pas vérifié.
]]

local Decollage = {}

Decollage.ARMEMENT = 0.42 -- secondes de recul
Decollage.DETENTE = 0.2 -- secondes de détente
Decollage.DUREE = Decollage.ARMEMENT + Decollage.DETENTE
Decollage.RECUL = 5 -- studs de recul au plus, pour un lancer parfait
Decollage.CABRE = math.rad(13) -- nez levé pendant l'armement, pour un lancer parfait

export type Pose = {
	recul: number, -- 0 = sur le point de départ, 1 = recul complet
	cabre: number, -- 0 = à plat, 1 = cabré au plus (armement)
	tremblement: number, -- 0 = immobile, 1 = tremblement le plus fort
	serrage: number, -- 0 = cadrage normal, 1 = caméra au plus près (fin de l'armement)
	detente: number, -- 0 = pas encore parti, 1 = l'avion a rejoint sa trajectoire
	finie: boolean,
}

-- La force du lancer suit la jauge : un lancer raté recule peu, un lancer parfait à fond.
function Decollage.force(qualite: number): number
	local q = if qualite == qualite then math.clamp(qualite, 0, 1) else 0
	return 0.55 + 0.45 * q
end

-- Courbes à l'instant t (secondes depuis le lancer). Hors de [0, DUREE] : poses de repos.
function Decollage.pose(t: number): Pose
	if t ~= t or t <= 0 then
		return { recul = 0, cabre = 0, tremblement = 0, serrage = 0, detente = 0, finie = false }
	end
	if t >= Decollage.DUREE then
		return { recul = 0, cabre = 0, tremblement = 0, serrage = 0, detente = 1, finie = true }
	end
	if t < Decollage.ARMEMENT then
		-- armement : on tire vite puis on retient (sortie douce), le tremblement monte
		local k = t / Decollage.ARMEMENT
		local doux = 1 - (1 - k) ^ 3
		return { recul = doux, cabre = doux, tremblement = k * k, serrage = doux, detente = 0, finie = false }
	end
	-- détente : départ lent puis accélération (entrée cubique), tout revient à zéro
	local k = (t - Decollage.ARMEMENT) / Decollage.DETENTE
	local parti = k * k * k
	return {
		recul = 1 - parti,
		cabre = 1 - parti,
		tremblement = (1 - k) ^ 2,
		serrage = 1 - parti,
		detente = parti,
		finie = false,
	}
end

return Decollage
