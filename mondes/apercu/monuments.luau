--[[
	Grands monuments, chacun bâti seul dans le style d'un monde qui l'utilise :
	  lune run mondes/apercu/monuments [genre …]   → build/monuments.json, dessiné par creatures.mjs
	Les pièces simples deviennent des triangles ; les beaux objets sont ceux du jeu (lib/peaux).
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local decor = require("../lib/decor")
local monde = require("../lib/monde")
local peaux = require("../lib/peaux")

-- genre → monde dont il prend les couleurs
local LISTE = {
	{ "pagode", "automne" },
	{ "sanctuaire", "automne" },
	{ "temple", "jungle" },
	{ "ruines", "jungle" },
	{ "pierres", "nuits" },
	{ "eglise", "fjord" },
	{ "phare", "peche" },
	{ "phare", "nuits" },
	{ "phare", "lavande-jardin" },
	{ "belvedere", "automne" },
	{ "belvedere", "canyon" },
	{ "belvedere", "jungle" },
	{ "belvedere", "lavande-jardin" },
	{ "station", "volcan" },
	{ "source", "volcan" },
	{ "epave", "fjord" },
	{ "avion", "volcan" },
	{ "camp", "savane-nuits" },
	{ "cabane", "fjord" },
	{ "eglise", "landes-nuits" },
	{ "cabane", "automne", "maisons" },
	{ "cabane", "boreal-oeufs", "maisons" },
	{ "cabane", "jungle", "maisons" },
	{ "cabane", "landes-nuits", "maisons" },
}

local COINS = {}
for _, x in { -0.5, 0.5 } do
	for _, y in { -0.5, 0.5 } do
		for _, z in { -0.5, 0.5 } do
			table.insert(COINS, { x, y, z })
		end
	end
end
-- faces à plat, sommets tournés vers l'extérieur ; numéros dans COINS
local FACES = {
	Block = { { 1, 2, 4, 3 }, { 5, 7, 8, 6 }, { 1, 5, 6, 2 }, { 3, 4, 8, 7 }, { 1, 3, 7, 5 }, { 2, 6, 8, 4 } },
	-- WedgePart : haut plein à l'arrière (+Z), pente qui descend vers l'avant
	Wedge = { { 1, 2, 4 }, { 5, 8, 6 }, { 1, 5, 6, 2 }, { 1, 4, 8, 5 }, { 2, 6, 8, 4 } },
	-- CornerWedgePart : une seule arête haute, à droite et devant
	CornerWedge = { { 1, 5, 6, 2 }, { 1, 7, 5 }, { 5, 7, 6 }, { 1, 2, 7 }, { 2, 6, 7 } },
}

local function rond(boule: boolean)
	local p, t, n = {}, {}, 20
	local m = if boule then 10 else 1
	for i = 0, m do
		for k = 0, n do
			local a = k / n * math.pi * 2
			if boule then
				local b = i / m * math.pi
				table.insert(p, { -math.cos(b) / 2, math.sin(b) * math.cos(a) / 2, math.sin(b) * math.sin(a) / 2 })
			else
				table.insert(p, { i - 0.5, math.cos(a) / 2, math.sin(a) / 2 })
			end
		end
	end
	for i = 0, m - 1 do
		for k = 1, n do
			local a = i * (n + 1) + k
			table.insert(t, { a, a + 1, a + n + 2, a + n + 1 })
		end
	end
	if not boule then
		for i = 0, 1 do
			local f = {}
			for k = 1, n do
				table.insert(f, i * (n + 1) + (if i == 0 then n + 1 - k else k))
			end
			table.insert(t, f)
		end
	end
	return p, t
end

local function triangles(piece)
	local forme = if piece.ClassName == "WedgePart"
		then "Wedge"
		elseif piece.ClassName == "CornerWedgePart" then "CornerWedge"
		else piece.Shape.Name
	local coins, faces = COINS, FACES[forme]
	if not faces then
		coins, faces = rond(forme == "Ball")
	end
	local s, c = piece.Size, piece.Color
	local g = { f = "Peau", p = {}, n = {}, k = {}, t = {}, m = piece.Material.Name, a = piece.Transparency }
	for _, f in faces do
		local v = {}
		for i, k in f do
			v[i] = piece.CFrame * roblox.Vector3.new(coins[k][1] * s.X, coins[k][2] * s.Y, coins[k][3] * s.Z)
		end
		local plat = (v[2] - v[1]):Cross(v[3] - v[1])
		if plat.Magnitude < 1e-6 then
			plat = (v[3] - v[1]):Cross(v[#v] - v[1])
		end
		local milieu = roblox.Vector3.new()
		for _, q in v do
			milieu += q / #v
		end
		local dehors = plat:Dot(milieu - piece.CFrame.Position) >= 0
		plat = plat.Unit * (if dehors then 1 else -1)
		local base = #g.p / 3
		for _, q in v do
			local d = if forme == "Ball" then (q - piece.CFrame.Position).Unit else plat
			for _, x in { q.X, q.Y, q.Z } do
				table.insert(g.p, x)
			end
			for _, x in { d.X, d.Y, d.Z } do
				table.insert(g.n, x)
			end
			for _, x in { c.R, c.G, c.B } do
				table.insert(g.k, x)
			end
		end
		for k = 3, #v do
			for _, x in { 1, if dehors then k - 1 else k, if dehors then k else k - 1 } do
				table.insert(g.t, base + x)
			end
		end
	end
	return g
end

local voulus = {}
for _, a in process.args do
	voulus[a] = true
end
local planche = {}
for _, l in LISTE do
	if next(voulus) == nil or voulus[l[3] or l[1]] then
		local d = decor.seul(l[1], monde.relief(l[2]).def.style)
		local liste = peaux.liste(d)
		for _, p in d:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.97 and not p:GetAttribute("Chair") then
				table.insert(liste, triangles(p))
			end
		end
		table.insert(planche, liste)
	end
end
fs.writeDir("build")
fs.writeFile("build/monuments.json", serde.encode("json", planche))
print(`{#planche} monuments`)
