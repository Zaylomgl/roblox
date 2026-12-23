--[[ Classement mondial par expérience : panneau dans le monde et onglet du carnet. Lu et écrit toutes les deux minutes. ]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local M = { lignes = {} }
local CADENCE, LIGNES = 120, 10
local store = nil
local noms = {} -- [userId] = nom affiché

function M.preparer(ctx)
	pcall(function()
		store = DataStoreService:GetOrderedDataStore(`Classement_{ctx.def.nom}_v1`)
	end)
end

local function nom(id)
	if not noms[id] then
		local ok, n = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		noms[id] = if ok then n else "…"
	end
	return noms[id]
end

local function ecrire(s)
	local a = s.donnees and s.donnees.aventure
	if store and a and a.xp > 0 and s.xpPublie ~= a.xp then
		local ok = pcall(function()
			store:SetAsync(tostring(s.joueur.UserId), math.floor(a.xp))
		end)
		if ok then
			s.xpPublie = a.xp
		end
	end
end

local function lire(ctx)
	local lignes = {}
	pcall(function()
		for _, e in store:GetSortedAsync(false, LIGNES):GetCurrentPage() do
			table.insert(lignes, { nom = nom(tonumber(e.key)), xp = e.value, niveau = ctx.Contenu.niveau(e.value) })
		end
	end)
	if #lignes == 0 then -- pas encore de classement mondial : celui du serveur
		for _, s in ctx.sessions do
			if s.pret then
				table.insert(lignes, { nom = s.joueur.Name, xp = s.donnees.aventure.xp, niveau = s.niveau })
			end
		end
		table.sort(lignes, function(a, b)
			return a.xp > b.xp
		end)
	end
	M.lignes = lignes
	local panneau = ctx.monde:FindFirstChild("Classement")
	for _, t in panneau and panneau:GetDescendants() or {} do
		local k = t:IsA("TextLabel") and tonumber(string.match(t.Name, "^Ligne(%d+)$"))
		if k then
			local l = lignes[k]
			t.Text = if l
				then `{k}. {l.nom}  ⭐{l.niveau}`
				elseif k == #lignes + 1 then `{k}. Toi ? · You?` -- la place à prendre
				else `{k}.  · · ·`
		end
	end
	for _, s in ctx.sessions do
		if s.pret then
			ctx.envoyer(s, { type = "classement", lignes = lignes })
		end
	end
end

local reste = 6
function M.pas(ctx, dt)
	reste -= dt
	if reste <= 0 then
		reste = CADENCE
		task.spawn(function()
			for _, s in ctx.sessions do
				if s.pret then
					ecrire(s)
				end
			end
			lire(ctx)
		end)
	end
end

function M.sortir(_, s)
	task.spawn(ecrire, s)
end

return M
