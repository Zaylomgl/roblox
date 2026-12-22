--[[ Jouer ensemble : +10 % de gains par ami présent sur le serveur, jusqu'à +30 %. ]]

local M = {}

local function amis(a, b)
	local ok, oui = pcall(function()
		return a.joueur:IsFriendsWithAsync(b.joueur.UserId)
	end)
	return ok and oui == true
end

local function calculer(ctx, s)
	local n = 0
	for autre in s.amis do
		if ctx.sessions[autre.joueur] == autre then
			n += 1
		else
			s.amis[autre] = nil
		end
	end
	s.bonus.amis = if n > 0 then 1 + 0.1 * math.min(3, n) else nil
end

function M.entrer(ctx, s)
	s.amis = {}
	task.spawn(function() -- la question peut prendre un moment : le joueur n'attend pas
		for _, autre in ctx.sessions do
			if autre ~= s and autre.amis and amis(s, autre) then
				s.amis[autre], autre.amis[s] = true, true
				for _, j in { s, autre } do
					calculer(ctx, j)
					local avec = if j == s then autre else s
					ctx.noter(
						j,
						`👫 Avec ton ami {avec.joueur.Name} : gains +10 %`,
						`👫 Playing with your friend {avec.joueur.Name}: earnings +10%`,
						"bien"
					)
				end
			end
		end
	end)
end

function M.sortir(ctx, s)
	for autre in s.amis or {} do
		if autre.amis then
			autre.amis[s] = nil
			calculer(ctx, autre)
		end
	end
end

return M
