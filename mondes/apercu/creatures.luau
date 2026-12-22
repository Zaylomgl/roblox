--[[
	Une créature de chaque sorte, tous mondes confondus : lune run mondes/apercu/creatures
	→ build/creatures.json et build/objets.json, dessinés par creatures.mjs.
]]

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local assembler = require("../lib/assembler")
local monde = require("../lib/monde")
local peaux = require("../lib/peaux")

local liste, vues = {}, {}
local objets, connus = {}, {}
for _, nom in { "dinos", "peche", "nuits", "mine", "ville", "fjord", "canyon", "jungle", "automne", "volcan" } do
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
assert(#liste > 25, "il manque des créatures")
fs.writeDir("build")
fs.writeFile("build/creatures.json", serde.encode("json", liste))
table.sort(objets, function(a, b)
	return a.cle < b.cle
end)
local planche = {}
for _, o in objets do
	table.insert(planche, o.peau)
end
assert(#planche > 40, `il manque des objets : {#planche}`)
fs.writeFile("build/objets.json", serde.encode("json", planche))
print(`{#liste} créatures, {#planche} objets`)
