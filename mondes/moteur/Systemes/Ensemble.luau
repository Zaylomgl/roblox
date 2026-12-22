--[[ Jouer ensemble : rejoindre un ami dans le monde, tirer un feu d'artifice pour tous. ]]

local M = {}

local ATTENTE_AMI, ATTENTE_FUSEE = 20, 4
local COULEURS = { { 255, 92, 92 }, { 255, 206, 96 }, { 120, 226, 140 }, { 110, 180, 255 }, { 206, 130, 255 } }

local function prixFusee(ctx, s)
	return math.max(5, math.floor(ctx.echelle(s) * 0.03))
end

local function rejoindre(ctx, s, id)
	local autre
	for _, a in ctx.sessions do
		if a.joueur.UserId == id and a ~= s and a.pret then
			autre = a
		end
	end
	if not autre or not s.amis[autre] then
		return ctx.noter(s, "Seulement pour tes amis Roblox", "Only for your Roblox friends", "mal")
	end
	local occupe = ctx.Mode.aPied and (ctx.Mode.aPied(s) or ctx.Mode.aPied(autre))
	if occupe or not ctx.vivant(s) or not ctx.vivant(autre) then
		return ctx.noter(s, "Impossible maintenant", "You can't do that now", "mal")
	elseif os.clock() - (s.rejoint or -100) < ATTENTE_AMI then
		return ctx.noter(s, "Patiente quelques secondes", "Wait a few seconds", "mal")
	end
	s.rejoint = os.clock()
	local but = ctx.racine(autre).CFrame
	pcall(function()
		s.joueur:RequestStreamAroundAsync(but.Position, 3)
	end)
	ctx.descendre(s)
	ctx.placer(s, but.Position + Vector3.new(0, 1.5, 0) - but.LookVector * 2.5, but.Position + Vector3.new(0, 1.5, 0))
	ctx.noter(autre, `👫 {s.joueur.DisplayName} t'a rejoint`, `👫 {s.joueur.DisplayName} joined you`, "bien")
end

local function fusee(ctx, s)
	if not ctx.vivant(s) or os.clock() - (s.fusee or -100) < ATTENTE_FUSEE then
		return
	end
	local prix = prixFusee(ctx, s)
	if (s.fusees or 0) > 0 then -- achetées au marchand ambulant
		s.fusees -= 1
		s.change = true
	elseif not ctx.API.depenserMonnaie(s.joueur, prix, "fusee") then
		return ctx.noter(s, `Il te faut {prix} pour ça`, `You need {prix} for that`, "mal")
	end
	s.fusee = os.clock()
	local r = ctx.racine(s).CFrame
	M.tirer(ctx, r.Position + r.LookVector * 5)
	ctx.signaler(s, "fusee", 1)
end

-- Aussi utilisé par les fêtes du serveur.
function M.tirer(ctx, point)
	local message = {
		type = "fusee",
		point = point,
		haut = ctx.hasard:NextInteger(55, 85),
		couleur = COULEURS[ctx.hasard:NextInteger(1, #COULEURS)],
	}
	for _, s in ctx.sessions do
		if s.pret and ctx.distance(s, point) < 700 then
			ctx.envoyer(s, message)
		end
	end
end

function M.action(ctx, s, action, argument)
	if action == "rejoindre" then
		rejoindre(ctx, s, argument)
	elseif action == "fusee" then
		fusee(ctx, s)
	else
		return false
	end
	return true
end

function M.etat(ctx, s, message)
	local joueurs = {}
	for _, a in ctx.sessions do
		if a ~= s and a.pret then
			table.insert(joueurs, {
				id = a.joueur.UserId,
				nom = a.joueur.DisplayName,
				niveau = a.niveau or 1,
				ami = s.amis ~= nil and s.amis[a] == true,
			})
		end
	end
	table.sort(joueurs, function(a, b)
		if a.ami ~= b.ami then
			return a.ami
		end
		return a.nom < b.nom
	end)
	message.ensemble = { joueurs = joueurs, fusee = prixFusee(ctx, s), fusees = s.fusees }
end

-- La liste des joueurs change pour tout le monde.
local function rafraichir(ctx)
	for _, s in ctx.sessions do
		s.change = true
	end
end
M.entrer = rafraichir
M.sortir = rafraichir

return M
