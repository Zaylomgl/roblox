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

-- `roche` = { masse, bancs sombres, veines }, `eboulis` : pierres tombées et cimes nues,
-- `neige` : altitude où elle commence, `raide` : pente où la roche apparaît (1 = 45°). Voir N.roche et N.neige dans moteur/Relief.luau.
function S.matiere(B, avant: string?): string
	local s = B.sol
	local l = {
		`function(x, z, h, pente, N{if s.neige then ", px, pz" else ""})`,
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
		table.insert(l, `	if h > {s.neige - 85} and N.neige(x, z, h, pente, px, pz, {s.neige}) then`)
		table.insert(l, `		return "Snow"`)
		table.insert(l, "	end")
	end
	local masse, banc, veine = guillemets(s.roche[1]), guillemets(s.roche[2]), guillemets(s.roche[3])
	local raide = s.raide or 1
	table.insert(l, `	if pente > {raide} + v * {raide * 0.2} then`)
	table.insert(l, `		return N.roche(x, z, h, {masse}, {banc}, {veine})`)
	table.insert(l, "	elseif pente > 0.72 + v * 0.12 then") -- éboulis sous les parois, terre plus bas
	table.insert(l, `		return if h > 130 then {guillemets(s.eboulis or s.roche[2])} else {guillemets(s.talus)}`)
	table.insert(l, "	elseif h > 270 + v * 40 then") -- au-dessus des derniers arbres, la pierre nue
	table.insert(l, `		return {guillemets(s.eboulis or s.roche[2])}`)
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
	-- la forêt monte plus haut dans les creux abrités, et s'arrête plus bas sur les arêtes
	table.insert(l, "	local lisiere = 262 + N.bruit(x, z, 210, 18) * 90")
	table.insert(l, `	if h < {if f.rive then 5 else 7} or pente > 0.95 or h > lisiere then`)
	table.insert(l, "		return 0")
	table.insert(l, "	end")
	if f.rive then
		table.insert(l, `	if h < {f.rivage or 15} + 5 * N.bruit(x, z, 60, 15) then`)
		table.insert(l, `		return {if f.desert then 0.62 else 0.42}, {guillemets(f.rive)}`)
		table.insert(l, "	end")
	end
	if f.bosquet then -- massifs serrés d'une seule espèce : bambous
		table.insert(l, "	if h < 150 and pente < 0.75 and N.bruit(x, z, 130, 31) > 0.26 then")
		table.insert(l, `		return 0.8, {guillemets(f.bosquet)}`)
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
		`	local bois = N.lisse({d.creux}, {d.plein}, N.collines(x, z, 300, 3, 13)) * {d.max} * (1 - N.lisse(lisiere - 95, lisiere, h) * 0.9)`
	)
	if f.mort then -- un arbre mort de temps en temps
		table.insert(l, `	if N.hasard(x, z, 9) < {f.mort} then`)
		table.insert(l, '		return bois, "mort"')
		table.insert(l, "	end")
	end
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
