-- Doublure du PlayerModule de Roblox pour essais/client.luau : note si les commandes du
-- personnage sont actives.
local journal = { actives = true, appels = {}, panne = false }
local controles = {}
function controles:Enable()
	if journal.panne then
		journal.panne = false
		error("panne simulée : commandes", 0)
	end
	journal.actives = true
	table.insert(journal.appels, "Enable")
end
function controles:Disable()
	journal.actives = false
	table.insert(journal.appels, "Disable")
end
return {
	journal = journal,
	GetControls = function()
		return controles
	end,
}
