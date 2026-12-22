--[[
	Écrit le code des deux fonctions d'une définition qui dépendent du paysage :
	  S.matiere(B, avant?)   quel matériau de Terrain à cet endroit
	  S.foret(B, avant?)     combien d'arbres, et de quelle espèce
	`avant` : lignes propres à un mode de jeu (cratère, île…), lues avant celles du paysage.
	Les nombres viennent de biomes/<paysage>.luau (champs `sol`, `densite`, `foret`).
]]

local S = {}

local function guillemets(s: string): string
	return `"{s}"`
end

function S.matiere(B, avant: string?): string
	local s = B.sol
	local l = {
		"function(x, z, h, pente, N)",
		"	local v = N.bruit(x, z, 32, 7) + 0.5 * N.bruit(x, z, 12, 8)",
	}
	if avant then
		table.insert(l, avant)
	end
	table.insert(l, `	if h < {s.haute or 3} + v * 2 then`)
	table.insert(
		l,
		if s.rive[1] == s.rive[2]
			then `		return {guillemets(s.rive[1])}`
			else `		return if v > 0 then {guillemets(s.rive[1])} else {guillemets(s.rive[2])}`
	)
	table.insert(l, "	end")
	if s.motif then
		table.insert(l, (string.gsub(s.motif, "^\n", "")))
	end
	if s.neige then
		table.insert(l, `	if h > {s.neige} + v * 40 and pente < 1.2 then`)
		table.insert(l, `		return "Snow"`)
		table.insert(l, "	end")
	end
	table.insert(l, "	if pente > 1.05 + v * 0.2 then")
	table.insert(l, `		return if v > 0.2 then {guillemets(s.falaise[1])} else {guillemets(s.falaise[2])}`)
	table.insert(l, "	elseif pente > 0.75 then")
	table.insert(l, `		return {guillemets(s.talus)}`)
	table.insert(l, "	end")
	local a, b, c = guillemets(s.herbe[1]), guillemets(s.herbe[2]), guillemets(s.herbe[3])
	table.insert(l, `	return if v > 0.42 then {b} elseif v < {s.terre or -0.7} then {c} else {a}`)
	table.insert(l, "end")
	return table.concat(l, "\n")
end

function S.foret(B, avant: string?): string
	local f, d = B.foret, B.densite
	local l = { "function(x, z, h, pente, N)" }
	if avant then
		table.insert(l, avant)
	end
	table.insert(l, `	if h < {if f.rive then 5 else 7} or pente > 0.95 or h > {f.limite or 330} then`)
	table.insert(l, "		return 0")
	table.insert(l, "	end")
	if f.rive then
		table.insert(l, `	if h < {f.rivage or 15} + 5 * N.bruit(x, z, 60, 15) then`)
		table.insert(l, `		return {if f.desert then 0.62 else 0.42}, {guillemets(f.rive)}`)
		table.insert(l, "	end")
	end
	if f.desert then -- presque rien loin de l'eau : quelques arbres isolés au creux des dunes
		table.insert(l, "	local isole = N.lisse(0.1, 0.4, N.collines(x, z, 300, 3, 13)) * 0.1")
		table.insert(l, `	return if h < 60 then isole else isole * 0.3, {guillemets(f.second)}`)
		table.insert(l, "end")
		return table.concat(l, "\n")
	end
	if f.champs then
		table.insert(l, "	local champ = N.collines(x, z, 330, 2, 21)")
		table.insert(l, "	if h < 150 and pente < 0.34 and (champ > 0.1 or champ < -0.32) then")
		table.insert(l, `		return 0.03, {guillemets(f.second)}`)
		table.insert(l, "	end")
	end
	table.insert(
		l,
		`	local bois = N.lisse({d.creux}, {d.plein}, N.collines(x, z, 300, 3, 13)) * {d.max} * (1 - N.lisse(250, 330, h))`
	)
	table.insert(l, "	local melange = N.collines(x, z, 170, 2, 14)")
	if f.haut then
		table.insert(l, "	if h > 170 + 40 * melange then")
		table.insert(l, `		return bois, {guillemets(f.haut)}`)
		table.insert(l, "	end")
	end
	table.insert(l, "	if melange < -0.42 or N.bruit(x, z, 46, 17) > 0.36 then")
	table.insert(l, `		return bois, {guillemets(f.rare)}`)
	table.insert(l, "	end")
	table.insert(l, `	return bois, if melange > 0.18 then {guillemets(f.second)} else {guillemets(f.base)}`)
	table.insert(l, "end")
	return table.concat(l, "\n")
end

return S
