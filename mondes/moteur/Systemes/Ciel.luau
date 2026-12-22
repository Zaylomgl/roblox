--[[
	Météo commune à tous les joueurs (attribut « Meteo » du monde) et lumières du soir : fenêtres
	et lanternes s'éclairent au crépuscule. Les effets visibles sont faits par Ambiance.client.
]]

local Lighting = game:GetService("Lighting")

local M = { temps = "clair" }

-- Poids de chaque temps par monde ; « clair » domine toujours : on vient pour le paysage.
M.CLIMATS = {
	fjord = { clair = 6, nuageux = 2, pluie = 2, neige = 2, brume = 2 },
	canyon = { clair = 7, sable = 2, orage = 1, nuageux = 1 },
	jungle = { clair = 5, pluie = 3, orage = 1, brume = 2 },
	automne = { clair = 6, feuilles = 3, pluie = 1, brume = 2 },
	volcan = { clair = 5, cendres = 3, neige = 1, nuageux = 2 },
	dinos = { clair = 7, pluie = 2, orage = 1 },
	mine = { clair = 6, neige = 1, brume = 1, pluie = 2 },
	peche = { clair = 6, pluie = 3, orage = 1 },
	nuits = { clair = 4, brume = 3, pluie = 2, orage = 1 },
	ville = { clair = 7, pluie = 2, nuageux = 2 },
}
M.NOMS = {
	clair = { "☀️ Le ciel se dégage", "☀️ The sky is clearing" },
	nuageux = { "☁️ Le ciel se couvre", "☁️ Clouds are gathering" },
	pluie = { "🌧️ Il commence à pleuvoir", "🌧️ It's starting to rain" },
	orage = { "⛈️ Un orage approche", "⛈️ A storm is coming" },
	neige = { "🌨️ Il neige !", "🌨️ It's snowing!" },
	brume = { "🌫️ La brume se lève", "🌫️ Fog is rolling in" },
	sable = { "🌪️ Le vent soulève le sable", "🌪️ Wind is lifting the sand" },
	cendres = { "🌋 Des cendres tombent du volcan", "🌋 Ash is falling from the volcano" },
	feuilles = { "🍁 Le vent emporte les feuilles", "🍁 The wind carries the leaves" },
}

local reste = 150
local allume = nil -- état des fenêtres ; nil : pas encore décidé
local vitres, lampes = nil, {}

function M.changer(ctx, temps)
	M.temps = temps
	ctx.meteo = temps
	ctx.monde:SetAttribute("Meteo", temps)
end

function M.preparer(ctx)
	M.changer(ctx, "clair")
end

-- Un monde fabriqué (mondes/fabrique/) porte ses temps dans sa définition.
function M.climat(def)
	return def.climat or M.CLIMATS[def.nom] or { clair = 1 }
end

local function tirer(ctx)
	local climat = M.climat(ctx.def)
	local noms, total = {}, 0
	for nom, poids in climat do
		if nom ~= M.temps then
			table.insert(noms, nom)
			total += poids
		end
	end
	table.sort(noms)
	local v = ctx.hasard:NextNumber() * total
	for _, nom in noms do
		v -= climat[nom]
		if v <= 0 then
			return nom
		end
	end
	return "clair"
end

local function eclairer(ctx, oui)
	allume = oui
	if not vitres then
		vitres = {}
		for _, o in ctx.monde:GetDescendants() do
			if o:IsA("BasePart") and o.Name == "Vitre" then
				table.insert(vitres, o)
			elseif o:IsA("BasePart") and o.Name == "Lampe" then
				table.insert(lampes, o)
			end
		end
		for k = #vitres, 2, -1 do -- mélangées : les maisons s'éclairent au hasard, une à une
			local j = math.random(k)
			vitres[k], vitres[j] = vitres[j], vitres[k]
		end
	end
	for _, o in lampes do
		o.Material = if oui then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local l = o:FindFirstChildOfClass("PointLight")
		if l then
			l.Enabled = oui
		end
	end
	task.spawn(function()
		for k, o in vitres do
			-- une fenêtre sur cinq reste éteinte : tout le monde n'est pas chez soi
			if k % 5 ~= 0 then
				o.Material = if oui then Enum.Material.Neon else Enum.Material.Glass
				o.Transparency = if oui then 0.08 else 0.35
			end
			if k % math.ceil(#vitres / 60) == 0 then -- toute la ville en une vingtaine de secondes
				task.wait(0.35)
				if allume ~= oui then
					return
				end
			end
		end
	end)
end

function M.pas(ctx, dt)
	reste -= dt
	if reste <= 0 then
		local suite = tirer(ctx)
		M.changer(ctx, suite)
		reste = if suite == "clair" then ctx.hasard:NextNumber(220, 320) else ctx.hasard:NextNumber(90, 160)
		for _, s in ctx.sessions do
			if s.pret then
				ctx.noter(s, M.NOMS[suite][1], M.NOMS[suite][2])
			end
		end
	end
	local h = Lighting.ClockTime
	local soir = h > 17.6 or h < 6.6
	if soir ~= allume then
		eclairer(ctx, soir)
	end
end

return M
