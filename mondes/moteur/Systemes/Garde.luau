--[[
	Garde-fou : répare les sauvegardes abîmées à l'arrivée et surveille les déplacements.
	Un joueur trop rapide est seulement ramené en arrière, jamais exclu : une mauvaise
	connexion ressemble parfois à de la triche.
]]

local M = {}

local MARGE = 1.3 -- tolérance sur la vitesse permise
local RESERVE = 1.6 -- secondes de déplacement tolérées d'un coup (réseau lent)
local AILE = 60 -- vitesse du vol plané, voir Ecran.client
local PROFOND = 90 -- sous le sol le plus bas : le joueur est sorti du monde

local libres = setmetatable({}, { __mode = "k" }) -- [Player] : prochain saut autorisé

-- Champs connus d'une sauvegarde de monde et leur type.
local TYPES = {}
for _, cle in
	string.split(
		"niveaux lieux eclats dinos index sac objets equipe commande panier casiers decors compagnons trainees chapeaux capes compte aventure reglages records especes service codes histoire grottes sommets perles esprits plantes plats photos aquarium couleurs roles apprentis retour semis recoltes graines betes badges",
		" "
	)
do
	TYPES[cle] = "table"
end
TYPES.tresors, TYPES.renaissances, TYPES.choix = "number", "number", "number"
TYPES.elan, TYPES.fetes = "number", "number" -- achats à consommer, voir Achats

-- Listes d'objets : tout ce qui n'en est pas un est retiré.
local LISTES =
	{ dinos = "table", betes = "table", objets = "table", casiers = "table", panier = "number", recoltes = "table" }

-- Copie sans valeur impossible : infini, texte immense, tables imbriquées sans fin.
local function propre(v, profondeur)
	local genre = type(v)
	if genre == "number" then
		return if v == v and math.abs(v) < 1e15 then v else nil
	elseif genre == "string" then
		return if #v <= 200 then v else nil
	elseif genre == "boolean" then
		return v
	elseif genre ~= "table" or profondeur > 8 then
		return nil
	end
	local r = {}
	local n = #v
	for k = 1, n do -- les listes restent sans trou
		local w = propre(v[k], profondeur + 1)
		if w ~= nil then
			table.insert(r, w)
		end
	end
	for k, w in v do
		if not (type(k) == "number" and k >= 1 and k <= n and k % 1 == 0) then
			r[k] = propre(w, profondeur + 1)
		end
	end
	return r
end

-- Répare `d` sur place. `maximums[amélioration]` borne les niveaux.
function M.nettoyer(d, maximums)
	for cle, valeur in table.clone(d) do
		local v = propre(valeur, 1)
		if TYPES[cle] and v ~= nil and type(v) ~= TYPES[cle] then
			v = nil
		end
		d[cle] = v
	end
	for cle, genre in LISTES do
		local liste = {}
		for _, o in d[cle] or {} do
			if type(o) == genre then
				table.insert(liste, o)
			end
		end
		d[cle] = d[cle] and liste
	end
	for cle, n in d.niveaux or {} do
		local max = maximums[cle]
		if type(n) ~= "number" then
			d.niveaux[cle] = nil
		elseif max then
			d.niveaux[cle] = math.clamp(math.floor(n), 0, max)
		end
	end
	return d
end

-- Prochain déplacement décidé par le jeu : pas une triche.
function M.autoriser(joueur)
	libres[joueur] = true
end

-- Le jeu lance le joueur plus vite que ses jambes (tyrolienne, trampoline…) pendant `duree`.
function M.elan(s, vitesse, duree)
	s.lance = { v = vitesse, fin = os.clock() + duree }
end

function M.apparu(_, s)
	s.garde = nil
	s.lance = nil
end

function M.demarrer(ctx)
	local bas = math.huge
	local R = ctx.R
	for x = -R.demi, R.demi, 128 do
		for z = -R.demi, R.demi, 128 do
			bas = math.min(bas, R.hauteur(x, z))
		end
	end
	M.fond = bas - PROFOND
end

local function surveiller(ctx, s, racine, dt)
	local p = racine.CFrame.Position
	local humanoide = s.joueur.Character:FindFirstChildOfClass("Humanoid")
	local v = humanoide.WalkSpeed
	if s.aile then
		v = math.max(v, AILE)
	end
	if s.lance then
		if os.clock() < s.lance.fin then
			v = math.max(v, s.lance.v)
		else
			s.lance = nil
		end
	end
	local g = s.garde
	if not g or libres[s.joueur] then
		libres[s.joueur] = nil
		s.garde = { p = p, sur = p, v = v, plat = v * RESERVE + 30, haut = 60 }
		return
	end
	v = math.max(v, g.v - 40 * dt) -- on ne s'arrête pas net en descendant de voiture
	g.v = v
	g.plat = math.min(v * RESERVE + 30, g.plat + v * MARGE * dt)
	g.haut = math.min(v + 60, g.haut + (v + 30) * dt)
	local plat = Vector3.new(p.X - g.p.X, 0, p.Z - g.p.Z).Magnitude
	g.plat -= plat
	g.haut -= math.max(0, p.Y - g.p.Y)
	g.p = p
	if g.plat < 0 or g.haut < 0 then
		s.joueur.Character:PivotTo(CFrame.new(g.sur) * racine.CFrame.Rotation)
		racine.AssemblyLinearVelocity = Vector3.new()
		g.p, g.plat, g.haut = g.sur, v * RESERVE + 30, 60
		s.fautes = (s.fautes or 0) + 1
		if s.fautes == 5 then -- une fois par partie : de quoi repérer un vrai problème
			ctx.mesurer("compte", s, "DeplacementRefuse", 1)
		end
	elseif g.plat > v * 0.8 then
		g.sur = p
	end
end

function M.pas(ctx, dt)
	for _, s in ctx.sessions do
		local racine = s.pret and ctx.vivant(s) and ctx.racine(s)
		if racine then
			surveiller(ctx, s, racine, dt)
			if racine.CFrame.Position.Y < M.fond then
				ctx.systemes.Corps.secourir(ctx, s)
				ctx.noter(
					s,
					"🆘 Tu étais tombé hors du monde : te revoilà",
					"🆘 You fell out of the world: welcome back",
					"bien"
				)
			end
		end
	end
end

return M
