--[[
	Merveilles à chercher : sommets où planter son drapeau, perles au fond de l'eau, esprits de la
	nuit, plantes à cueillir et cercle des pierres chantantes. Les places viennent de Parcours,
	les objets sont dessinés par l'écran de chacun (Merveilles.client) ; le serveur valide.
]]

local Lighting = game:GetService("Lighting")

local M = {}

local SOUFFLE = 32 -- secondes sous l'eau
local REPOUSSE = 260
local CACHE = 45 -- un esprit effrayé se cache
local GENRES = { "sommets", "perles", "esprits" }
local FAITS = { sommets = "sommet", perles = "perle", esprits = "feufollet" }

function M.nuit()
	local h = Lighting.ClockTime
	return h > 19 or h < 5.2
end

function M.preparer(ctx)
	M.places = ctx.Parcours.merveilles(ctx.R)
end

function M.entrer(_, s)
	local d = s.donnees
	for _, cle in { "sommets", "perles", "esprits", "plantes" } do
		d[cle] = if type(d[cle]) == "table" then d[cle] else {}
	end
	s.souffle = SOUFFLE
	s.cueilli = {}
	s.effraye = {}
end

function M.apparu(_, s)
	s.souffle = SOUFFLE
	s.immerge = false
end

local function pris(ctx, s, genre, k, oui)
	ctx.envoyer(s, { type = "merveille", genre = genre, k = k, pris = oui })
end

local TEXTES = {
	sommets = { "🚩 Sommet", "🚩 Summit", 1.4 },
	perles = { "🫧 Perle", "🫧 Pearl", 0.35 },
	esprits = { "✨ Esprit", "✨ Spirit", 0.8 },
}

local function trouver(ctx, s, genre, k)
	local d = s.donnees[genre]
	d[tostring(k)] = true
	s.change = true
	pris(ctx, s, genre, k, true)
	local n, total, t = ctx.compter(d), #M.places[genre], TEXTES[genre]
	local gain = ctx.gagner(s, ctx.echelle(s) * t[3], genre)
	ctx.noter(s, `{t[1]} {n}/{total} +{gain}`, `{t[2]} {n}/{total} +{gain}`, "rare")
	ctx.signaler(s, FAITS[genre], 1)
	if n == total and total > 1 then
		local bonus = ctx.gagner(s, ctx.echelle(s) * 3, genre)
		ctx.noter(s, `🏅 Tout trouvé ! Bonus +{bonus}`, `🏅 All found! Bonus +{bonus}`, "rare")
		ctx.noter(
			nil,
			`🏅 {s.joueur.Name} a tout trouvé : {t[1]} {n}/{n}`,
			`🏅 {s.joueur.Name} found them all: {t[2]} {n}/{n}`
		)
	end
end

local function respirer(ctx, s, p, dt)
	local eau = ctx.R.niveauEau(p.X, p.Z)
	local sous = eau ~= nil and p.Y + 1.6 < eau and p.Y > ctx.R.hauteur(p.X, p.Z) - 6
	s.immerge = sous
	s.souffle = math.clamp(s.souffle + (if sous then -dt else dt * 8), 0, SOUFFLE)
	local part = math.ceil(s.souffle / SOUFFLE * 20) / 20
	if part ~= (s.soufflePart or 1) then
		s.soufflePart = part
		ctx.envoyer(s, { type = "souffle", part = part })
	end
	if s.souffle <= 0 then -- jamais mortel : on remonte
		s.souffle = SOUFFLE
		ctx.systemes.Corps.secourir(ctx, s)
		ctx.noter(s, "🫧 Plus d'air ! Te voilà sur la berge", "🫧 Out of air! You're back on shore", "mal")
	end
end

function M.pas(ctx, dt)
	local nuit = M.nuit()
	local maintenant = os.clock()
	for _, s in ctx.sessions do
		if s.pret and s.ecranPret and not s.merveilles then
			s.merveilles = true
			local faits = {}
			for _, g in GENRES do
				faits[g] = s.donnees[g]
			end
			ctx.envoyer(s, { type = "merveilles", places = M.places, faits = faits, especes = M.especes })
		end
		local racine = s.pret and ctx.vivant(s) and ctx.racine(s)
		if racine then
			local p = racine.CFrame.Position
			respirer(ctx, s, p, dt)
			for k, o in M.places.sommets do
				if not s.donnees.sommets[tostring(k)] and (p - Vector3.new(o.x, o.y, o.z)).Magnitude < 13 then
					trouver(ctx, s, "sommets", k)
				end
			end
			for k, o in M.places.perles do
				if not s.donnees.perles[tostring(k)] and (p - Vector3.new(o.x, o.y, o.z)).Magnitude < 8 then
					trouver(ctx, s, "perles", k)
				end
			end
			if nuit then
				for k, o in M.places.esprits do
					local d = (p - Vector3.new(o.x, o.y, o.z)).Magnitude
					if not s.donnees.esprits[tostring(k)] and d < 30 and maintenant > (s.effraye[k] or 0) then
						local allure = racine.AssemblyLinearVelocity.Magnitude
						if d < 11 then
							trouver(ctx, s, "esprits", k)
						elseif s.monture or s.court or allure > 24 then
							s.effraye[k] = maintenant + CACHE
							pris(ctx, s, "esprits", k, false)
							ctx.noter(
								s,
								"✨ L'esprit a eu peur. Reviens en marchant.",
								"✨ The spirit got scared. Come back walking.",
								"mal"
							)
						end
					end
				end
			end
			for k, o in M.places.plantes do
				if (p - Vector3.new(o.x, o.y + 2, o.z)).Magnitude < 7 and maintenant > (s.cueilli[k] or 0) then
					s.cueilli[k] = maintenant + REPOUSSE
					local cle, e = tostring(o.espece), M.especes[o.espece]
					local n = (s.donnees.plantes[cle] or 0) + 1
					s.donnees.plantes[cle] = math.min(99, n)
					ctx.envoyer(s, { type = "merveille", genre = "plantes", k = k, pris = true, attente = REPOUSSE })
					ctx.noter(s, `🌿 {e[1]} ({n})`, `🌿 {e[2]} ({n})`, "bien")
					ctx.signaler(s, "plante", 1)
					s.change = true
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Pierres chantantes : écouter la mélodie, puis la refaire. Une note de plus à chaque réussite.
--------------------------------------------------------------------------------

local function ecouter(ctx, s)
	local niveau = math.min(5, s.donnees.compte.chant or 0)
	local suite = {}
	for k = 1, 3 + niveau do
		suite[k] = ctx.hasard:NextInteger(1, 5)
	end
	s.chant = { suite = suite, k = 1, debut = os.clock() + #suite * 0.75 }
	ctx.envoyer(s, { type = "chant", suite = suite })
end

local function chanter(ctx, s, n)
	local c = s.chant
	ctx.envoyer(s, { type = "note_pierre", k = n })
	if not c or os.clock() < c.debut then
		return
	end
	if c.suite[c.k] ~= n then
		s.chant = nil
		return ctx.noter(s, "🎵 Fausse note… Réécoute la mélodie", "🎵 Wrong note… Listen again", "mal")
	end
	c.k += 1
	if c.k > #c.suite then
		s.chant = nil
		local niveau = math.min(5, s.donnees.compte.chant or 0)
		local gain = ctx.gagner(s, ctx.echelle(s) * (0.7 + 0.25 * niveau), "chant")
		ctx.noter(s, `🎶 Les pierres te répondent ! +{gain}`, `🎶 The stones answer you! +{gain}`, "rare")
		ctx.signaler(s, "chant", 1)
	end
end

function M.demarrer(ctx)
	M.especes = require(script.Parent.Parent:WaitForChild("Histoires")).PLANTES[ctx.def.nom]
	local cercle = ctx.monde:FindFirstChild("Pierres")
	if not cercle then
		return
	end
	ctx.invite(cercle.Autel.PrimaryPart, {
		fr = "Écouter",
		en = "Listen",
		objetFr = "Pierres chantantes",
		objetEn = "Singing Stones",
		distance = 9,
	}, function(s)
		ecouter(ctx, s)
	end)
	for k = 1, 5 do
		ctx.invite(cercle["Pierre" .. k].PrimaryPart, {
			fr = "Faire chanter",
			en = "Ring",
			objetFr = "Pierre " .. k,
			objetEn = "Stone " .. k,
			distance = 8,
		}, function(s)
			chanter(ctx, s, k)
		end)
	end
end

--------------------------------------------------------------------------------
-- Sentier lumineux : les prochains points du chemin vers le repère du joueur
--------------------------------------------------------------------------------

local reseau = nil
local routes = {} -- [nœud d'arrivée] = nœud suivant de chaque nœud

function M.action(ctx, s, action, cle)
	if action ~= "sentier" then
		return false
	end
	local but = (cle == "service" or cle == "lieu") and s.reperes[cle]
	local racine = ctx.racine(s)
	if not but or not racine or os.clock() - (s.guide or -100) < 1 then
		return true
	end
	s.guide = os.clock()
	reseau = reseau or ctx.Parcours.reseau(ctx.R)
	local p = racine.CFrame.Position
	local fin = ctx.Parcours.proche(reseau, but.X, but.Z)
	local n, loin = ctx.Parcours.proche(reseau, p.X, p.Z)
	if not fin or not n or loin > 160 then
		ctx.envoyer(s, { type = "sentier" })
		return true
	end
	routes[fin] = routes[fin] or ctx.Parcours.vers(fin)
	local points = { p - Vector3.new(0, 3, 0) }
	local suite = routes[fin]
	if suite[n] and suite[n] ~= n and loin < 40 then
		n = suite[n] -- le nœud le plus proche est peut-être déjà derrière
	end
	while n and suite[n] and #points < 8 do
		table.insert(points, Vector3.new(n.x, n.y, n.z))
		if suite[n] == n then
			break
		end
		n = suite[n]
	end
	ctx.envoyer(s, { type = "sentier", points = if #points > 1 then points else nil })
	return true
end

function M.etat(ctx, s, message)
	local liste = {}
	for _, g in GENRES do
		if #M.places[g] > 0 then
			table.insert(liste, { cle = g, fait = ctx.compter(s.donnees[g]), n = #M.places[g] })
		end
	end
	local grottes = #ctx.monde.Grottes:GetChildren()
	if grottes > 0 then
		table.insert(liste, { cle = "grottes", fait = ctx.compter(s.donnees.grottes), n = grottes })
	end
	if ctx.monde:FindFirstChild("Pierres") then
		table.insert(liste, { cle = "chant", fait = math.min(5, s.donnees.compte.chant or 0), n = 5 })
	end
	message.merveilles = liste
end

return M
