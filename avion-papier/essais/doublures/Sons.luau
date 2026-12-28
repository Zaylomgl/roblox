-- Doublure de Client/Sons pour essais/client.luau : aucun son, la liste de ce qui aurait joué.
local Sons = { joues = {}, actifs = true }
function Sons.jouer(nom)
	table.insert(Sons.joues, nom)
end
return Sons
