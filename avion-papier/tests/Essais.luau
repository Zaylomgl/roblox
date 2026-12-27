-- Mini-lanceur sans dépendance. Chaque refus compare tous les champs, y compris les tables imbriquées.
local Essais = { total = 0, echecs = 0 }
function Essais.test(nom, essai)
	Essais.total += 1
	local ok, erreur = pcall(essai)
	if not ok then
		Essais.echecs += 1
	end
	print(if ok then "OK  " .. nom else "ÉCHEC  " .. nom .. " — " .. tostring(erreur))
end
function Essais.egal(a, b)
	assert(a == b, `reçu {a}, attendu {b}`)
end
function Essais.copie(a)
	if type(a) ~= "table" then
		return a
	end
	local copie = {}
	for k, v in pairs(a) do
		copie[k] = Essais.copie(v)
	end
	return copie
end
function Essais.identique(a, b)
	Essais.egal(type(a), type(b))
	if type(a) ~= "table" then
		Essais.egal(a, b)
		return
	end
	for k, v in pairs(a) do
		Essais.identique(v, b[k])
	end
	for k in pairs(b) do
		assert(a[k] ~= nil, "champ perdu " .. tostring(k))
	end
end
function Essais.refus(p, code, regle, ...)
	local avant = Essais.copie(p)
	local ok, erreur = regle(p, ...)
	Essais.egal(ok, false)
	Essais.egal(erreur, code)
	Essais.identique(p, avant)
end
function Essais.succes(ok, resultat)
	Essais.egal(ok, true)
	return resultat
end
function Essais.hasard()
	return 0.25
end
return Essais
