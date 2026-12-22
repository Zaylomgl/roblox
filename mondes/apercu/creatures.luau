--[[
	Une créature de chaque sorte, tous mondes confondus : lune run mondes/apercu/creatures
	→ build/creatures.json, dessiné par creatures.mjs.
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local assembler = require("../lib/assembler")
local peaux = require("../lib/peaux")

local liste, vues = {}, {}
for _, nom in { "dinos", "peche", "nuits", "mine", "ville", "fjord", "canyon", "jungle", "automne", "volcan" } do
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
assert(#liste > 25, "il manque des créatures")
fs.writeDir("build")
fs.writeFile("build/creatures.json", serde.encode("json", liste))
print(`{#liste} créatures`)
