--[[
	Une créature de chaque sorte, tous mondes confondus : lune run mondes/apercu/creatures
	→ build/creatures.json et build/objets.json, dessinés par creatures.mjs.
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
local objets, connus = {}, {}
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
		for _, m in game:GetDescendants() do -- objets (moteur/Objets) : un de chaque sorte
			local plan = m:IsA("Model") and m:GetAttribute("Chair") and monde.Chair.lire(m:GetAttribute("Chair"))
			if plan and monde.Chair.CHOSES[plan.g] then
				local cle = plan.g .. (if plan.toit then "+" else "") .. tostring(plan.sorte or "")
				if not connus[cle] then
					connus[cle] = true
					table.insert(objets, { cle = cle, peau = peaux.liste(m) })
				end
			end
		end
		for _, service in { "ServerStorage", "ReplicatedStorage" } do
			for _, m in game:GetService(service):GetDescendants() do
				local plan = m:IsA("Model") and m:GetAttribute("Chair")
				local sorte = string.gsub(m.Name, "%d+$", "")
				-- toutes les couleurs de dinosaures et de poissons, une seule fois le reste
				local cle = if sorte == "selle" or sorte == "poisson" or sorte == "passant" then m.Name else sorte
				local objet = plan and monde.Chair.CHOSES[monde.Chair.lire(plan).g]
				if plan and not objet and sorte ~= "petit" and sorte ~= "campeur" and not vues[cle] then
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
if not fabrique then
	table.sort(objets, function(a, b)
		return a.cle < b.cle
	end)
	local planche = {}
	for _, o in objets do
		table.insert(planche, o.peau)
	end
	assert(#planche > 40, `il manque des objets : {#planche}`)
	fs.writeFile("build/objets.json", serde.encode("json", planche))
	print(`{#planche} objets`)
end
