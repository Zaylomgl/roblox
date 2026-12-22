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
	if not autre or not (s.amis[autre] or (s.groupe and s.groupe == autre.groupe)) then
		return ctx.noter(s, "Seulement pour tes amis et ton équipe", "Only for your friends and team", "mal")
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

-- Pluie de confettis autour d'un joueur, visible de ses voisins.
function M.confettis(ctx, s)
	local racine = ctx.racine(s)
	if not racine then
		return
	end
	local point = racine.CFrame.Position
	for _, a in ctx.sessions do
		if a.pret and ctx.distance(a, point) < 220 then
			ctx.envoyer(a, { type = "confettis", point = point, moi = a == s })
		end
	end
end

local function trouver(ctx, s, id)
	for _, a in ctx.sessions do
		if a.joueur.UserId == id and a ~= s and a.pret then
			return a
		end
	end
	return nil
end

-- Dire merci : les deux y gagnent un peu, une fois toutes les dix minutes par personne.
M.MERCI = 600
local function remercier(ctx, s, id)
	local a = trouver(ctx, s, id)
	if not a then
		return
	end
	s.mercis = s.mercis or {}
	if os.clock() - (s.mercis[id] or -M.MERCI) < M.MERCI then
		return ctx.noter(s, "Tu l'as déjà remercié il y a peu", "You already thanked them recently", "mal")
	end
	s.mercis[id] = os.clock()
	local recu = ctx.gagner(a, ctx.echelle(a) * 0.1, "merci")
	ctx.gagner(s, ctx.echelle(s) * 0.05, "merci")
	ctx.signaler(s, "merci", 1)
	ctx.signaler(a, "merci", 1)
	ctx.noter(
		a,
		`🙏 {s.joueur.DisplayName} te dit merci +{recu}`,
		`🙏 {s.joueur.DisplayName} thanks you +{recu}`,
		"rare"
	)
	ctx.noter(s, `🙏 Merci envoyé à {a.joueur.DisplayName}`, `🙏 Thanks sent to {a.joueur.DisplayName}`, "bien")
	M.confettis(ctx, a)
end

--------------------------------------------------------------------------------
-- Équipes de quatre : +10 % de gains côte à côte, visibles sur la boussole, rejoindre d'un geste
--------------------------------------------------------------------------------

M.TAILLE, M.PRES, M.INVITATION = 4, 140, 60

local function toutRafraichir(ctx)
	for _, a in ctx.sessions do
		a.change = true
	end
end

local function quitter(ctx, s)
	local g = s.groupe
	if not g then
		return
	end
	table.remove(g, table.find(g, s))
	s.groupe, s.bonus.equipe = nil, nil
	for _, a in g do
		ctx.noter(a, `💙 {s.joueur.DisplayName} a quitté l'équipe`, `💙 {s.joueur.DisplayName} left the team`)
	end
	if #g == 1 then -- seul, ce n'est plus une équipe
		g[1].groupe, g[1].bonus.equipe = nil, nil
		table.clear(g)
	end
	toutRafraichir(ctx)
end

local function inviter(ctx, s, id)
	local a = trouver(ctx, s, id)
	if not a or (s.groupe and s.groupe == a.groupe) then
		return
	elseif s.groupe and #s.groupe >= M.TAILLE then
		return ctx.noter(s, "Ton équipe est complète (4)", "Your team is full (4)", "mal")
	elseif a.groupe then
		return ctx.noter(s, "Ce joueur a déjà une équipe", "This player already has a team", "mal")
	elseif os.clock() - (s.invite or -100) < 3 then
		return -- pas de rafale d'invitations
	end
	s.invite = os.clock()
	a.invitation = { de = s, quand = os.clock() }
	a.change = true
	ctx.noter(
		a,
		`💙 {s.joueur.DisplayName} t'invite dans son équipe : carnet, onglet Amis`,
		`💙 {s.joueur.DisplayName} invites you to their team: journal, Friends tab`,
		"rare"
	)
	ctx.noter(s, "💙 Invitation envoyée", "💙 Invitation sent", "bien")
end

local function invitation(ctx, s) -- celui qui m'invite, si c'est encore valable
	local i = s.invitation
	local valable = i
		and os.clock() - i.quand < M.INVITATION
		and ctx.sessions[i.de.joueur] == i.de
		and not (i.de.groupe and #i.de.groupe >= M.TAILLE)
	return if valable then i.de else nil
end

local function accepter(ctx, s)
	local de = invitation(ctx, s)
	s.invitation = nil
	s.change = true
	if not de then
		return ctx.noter(s, "Cette invitation n'est plus valable", "This invitation has expired", "mal")
	end
	quitter(ctx, s)
	de.groupe = de.groupe or { de }
	table.insert(de.groupe, s)
	s.groupe = de.groupe
	for _, a in s.groupe do
		ctx.noter(
			a,
			`💙 Équipe de {#s.groupe} : côte à côte, gains +10 %`,
			`💙 Team of {#s.groupe}: side by side, earnings +10%`,
			"rare"
		)
	end
	toutRafraichir(ctx)
end

-- Coup de pouce : un débutant près d'un joueur avancé gagne plus, et l'avancé aussi.
M.DEBUTANT, M.AVANCE = 5, 10
function M.pas(ctx, dt)
	M.temps = (M.temps or 0) + dt
	if M.temps < 1 then
		return
	end
	M.temps = 0
	local presents = {}
	for _, s in ctx.sessions do
		if s.pret and ctx.racine(s) then
			table.insert(presents, { s = s, p = ctx.racine(s).CFrame.Position, n = s.niveau or 1 })
		end
		if s.invitation and not invitation(ctx, s) then
			s.invitation, s.change = nil, true
		end
	end
	for _, a in presents do
		local cote, guide = false, false
		for _, b in presents do
			if a ~= b and (a.p - b.p).Magnitude < M.PRES then
				cote = cote or (a.s.groupe ~= nil and a.s.groupe == b.s.groupe)
				local petit, grand = math.min(a.n, b.n), math.max(a.n, b.n)
				guide = guide or (petit < M.DEBUTANT and grand >= M.AVANCE)
			end
		end
		a.s.bonus.equipe = if cote then 1.1 else nil
		if guide ~= (a.s.bonus.guide ~= nil) then
			local debute = a.n < M.DEBUTANT
			a.s.bonus.guide = if guide then (if debute then 1.25 else 1.1) else nil
			if guide and not a.s.guideVu then
				a.s.guideVu = true
				if debute then
					ctx.noter(
						a.s,
						"🧭 Près d'un joueur avancé : gains +25 %",
						"🧭 Near an advanced player: earnings +25%",
						"bien"
					)
				else
					ctx.noter(
						a.s,
						"🧭 Tu guides un débutant : gains +10 %",
						"🧭 You're guiding a newcomer: earnings +10%",
						"bien"
					)
				end
			end
		end
	end
end

function M.action(ctx, s, action, argument)
	if action == "merci" then
		remercier(ctx, s, argument)
	elseif action == "equipe_inviter" then
		inviter(ctx, s, argument)
	elseif action == "equipe_accepter" then
		accepter(ctx, s)
	elseif action == "equipe_quitter" then
		quitter(ctx, s)
	elseif action == "rejoindre" then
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
				equipe = (s.groupe ~= nil and s.groupe == a.groupe) or nil,
				libre = (a.groupe == nil and (s.groupe == nil or #s.groupe < M.TAILLE)) or nil,
			})
		end
	end
	table.sort(joueurs, function(a, b)
		if a.equipe ~= b.equipe then
			return a.equipe == true
		elseif a.ami ~= b.ami then
			return a.ami
		end
		return a.nom < b.nom
	end)
	local de = invitation(ctx, s)
	message.ensemble = {
		joueurs = joueurs,
		fusee = prixFusee(ctx, s),
		fusees = s.fusees,
		equipe = s.groupe and #s.groupe,
		invitation = de and de.joueur.DisplayName,
	}
end

-- La liste des joueurs change pour tout le monde.
local function rafraichir(ctx)
	for _, s in ctx.sessions do
		s.change = true
	end
end
M.entrer = rafraichir
function M.sortir(ctx, s)
	quitter(ctx, s)
	rafraichir(ctx)
end

return M
