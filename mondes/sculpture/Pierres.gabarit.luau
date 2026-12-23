--!native
--!optimize 2
--[[
	Pierres sculptées dans Blender : rochers, menhirs gravés, blocs et poutres taillés. Fichier FABRIQUÉ
	par mondes/sculpture/tailler.py : ne pas le modifier à la main ; changer la forme dans
	mondes/sculpture/pierres.py, puis relancer le script.

	Module PUR. `lire(forme, detail)` rend { p, n, o, m, t } en tableaux plats : positions, normales,
	ombre (0 creux, 1 plein jour), matière (0 pierre, 1 fond de gravure), triangles (indices, base 1).

	`s` : les sommets, 10 signes chacun (x, y, z sur deux signes ; normale ; matière ; ombre) ;
	`t` : les triangles, deux signes par indice. Même écriture que Sculptures.luau.
]]

local Pierres = {}

Pierres.FORMES = {
	--@FORMES@
}

local BASE = 91
local abs, sqrt, byte = math.abs, math.sqrt, string.byte

local function valeur(code: number): number -- espace, « ! », puis de « # » à « ~ » sans - : ni \
	return code
		- (if code > 92 then 36 elseif code > 58 then 35 elseif code > 45 then 34 elseif code > 34 then 33 else 32)
end

function Pierres.lire(forme, detail: number)
	local f = forme.niveaux[math.min(detail, #forme.niveaux)]
	local pas = forme.etendue / (BASE * BASE - 1)
	local bas = forme.bas
	local r = { p = {}, n = {}, o = {}, m = {}, t = {} }
	local s, i = f.s, 0
	for k = 1, #s, 10 do
		local a, b, c, d, e, g, h, j, l, q = byte(s, k, k + 9)
		r.p[i * 3 + 1] = bas + (valeur(a) * BASE + valeur(b)) * pas
		r.p[i * 3 + 2] = bas + (valeur(c) * BASE + valeur(d)) * pas
		r.p[i * 3 + 3] = bas + (valeur(e) * BASE + valeur(g)) * pas
		local nx, ny = valeur(h) / (BASE - 1) * 2 - 1, valeur(j) / (BASE - 1) * 2 - 1
		local nz = 1 - abs(nx) - abs(ny)
		if nz < 0 then
			nx, ny = (1 - abs(ny)) * (if nx < 0 then -1 else 1), (1 - abs(nx)) * (if ny < 0 then -1 else 1)
		end
		local long = sqrt(nx * nx + ny * ny + nz * nz)
		r.n[i * 3 + 1], r.n[i * 3 + 2], r.n[i * 3 + 3] = nx / long, ny / long, nz / long
		i += 1
		r.m[i], r.o[i] = valeur(l), valeur(q) / (BASE - 1)
	end
	local t = f.t
	for k = 1, #t, 2 do
		local a, b = byte(t, k, k + 1)
		table.insert(r.t, valeur(a) * BASE + valeur(b) + 1)
	end
	return r
end

return Pierres
