--[[ Tirages au sort de la fabrique : toujours les mêmes pour une graine donnée. ]]

return function(graine: number)
	-- deux suites combinées (L'Ecuyer, 1988) : deux graines voisines ne se ressemblent pas
	local s1, s2 = (graine * 7919 + 1009) % 2147483561 + 1, (graine * 104729 + 9176) % 2147483397 + 1
	local T = {}

	function T.hasard(): number -- entre 0 et 1
		s1, s2 = s1 * 40014 % 2147483563, s2 * 40692 % 2147483399
		return (s1 - s2) % 2147483562 / 2147483562
	end
	for _ = 1, 8 do
		T.hasard()
	end

	function T.entre(a: number, b: number): number
		return a + (b - a) * T.hasard()
	end

	-- Nombre entier, ou multiple de `pas` : les fichiers écrits restent lisibles.
	function T.entier(a: number, b: number, pas: number?): number
		local p = pas or 1
		return math.round(T.entre(a, b) / p) * p
	end

	function T.signe(): number
		return if T.hasard() < 0.5 then -1 else 1
	end

	function T.choix(liste)
		return liste[math.floor(T.hasard() * #liste) + 1]
	end

	function T.melange(liste)
		local r = table.clone(liste)
		for i = #r, 2, -1 do
			local j = math.floor(T.hasard() * i) + 1
			r[i], r[j] = r[j], r[i]
		end
		return r
	end

	return T
end
