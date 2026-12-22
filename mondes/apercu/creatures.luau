--[[
	Une créature de chaque sorte, tous mondes confondus : lune run mondes/apercu/creatures
	→ build/creatures.json, dessiné par creatures.mjs.
	Seulement celles de la fabrique, monstres marins compris : lune run mondes/apercu/creatures bestiaire
]]

local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local assembler = require("../lib/assembler")
local batir = require("../lib/batir")
local creatures = require("../lib/creatures")
local monde = require("../lib/monde")
local monstres = require("../lib/monstres")
local peaux = require("../lib/peaux")

local liste, vues = {}, {}
local fabrique = process.args[1] == "bestiaire"
local function bestiaire()
	local reserve = roblox.Instance.new("Folder")
	batir.dans(reserve)
	local o = roblox.CFrame.new()
	for _, c in monde.module("mondes/fabrique/contenus/oeufs.luau") do
		if not vues[c.creature] then
			vues[c.creature] = true
			creatures.batir(c.creature, o, 1, c.gardiennes[1], c.oeufs[1][2], reserve)
		end
	end
	for _, nom in creatures.RODEURS do
		creatures.rodeur(nom, o, reserve)
	end
	for _, genre in monstres.GENRES do
		monstres.poser("monstre", o, { genre = genre })
	end
	for _, m in reserve:GetChildren() do
		table.insert(liste, peaux.liste(m))
	end
end

if fabrique then
	bestiaire()
else
	for _, nom in monde.noms() do
		local game = assembler.place(nom)
		for _, service in { "ServerStorage", "ReplicatedStorage" } do
			for _, m in game:GetService(service):GetDescendants() do
				local plan = m:IsA("Model") and m:GetAttribute("Chair")
				local sorte = string.gsub(m.Name, "%d+$", "")
				-- toutes les couleurs de dinosaures et de poissons, une seule fois le reste
				local cle = if sorte == "selle" or sorte == "poisson" or sorte == "passant" then m.Name else sorte
				if plan and sorte ~= "petit" and sorte ~= "campeur" and not vues[cle] then
					vues[cle] = true
					table.insert(liste, peaux.liste(m))
				end
			end
		end
	end
end
assert(#liste > if fabrique then 14 else 25, "il manque des créatures")
fs.writeDir("build")
fs.writeFile("build/creatures.json", serde.encode("json", liste))
print(`{#liste} créatures`)
