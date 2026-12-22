--[[
	Événements partagés, toutes les sept minutes environ : pluie d'étoiles à ramasser, heure
	dorée (gains doublés), esprit lumineux à suivre. Tout le serveur joue ensemble.
	D'autres systèmes en ajoutent avec M.ajouter (voir Defis et Marchand).
]]

local M = { attente = 200, liste = { "etoiles", "doree", "esprit" } }

local PAUSE = 400
local actuel = nil
local tour = 0

local function boule(taille, couleur, p, parent)
	local o = Instance.new("Part")
	o.Name, o.Shape, o.Material, o.Color = "Evenement", Enum.PartType.Ball, Enum.Material.Neon, couleur
	o.Size, o.CFrame = Vector3.new(taille, taille, taille), CFrame.new(p)
	o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = couleur, 26, 2
	l.Parent = o
	o.Parent = parent
	return o
end

local function presents(ctx)
	local r = {}
	for _, s in ctx.sessions do
		if s.pret and ctx.vivant(s) then
			table.insert(r, s)
		end
	end
	return r
end

local function annoncer(ctx, fr, en, duree, point)
	for _, s in ctx.sessions do
		if s.pret then
			ctx.envoyer(s, { type = "bandeau", fr = fr, en = en, duree = duree })
			ctx.repere(s, "evenement", point, "Événement", "Event")
		end
	end
end

local function participer(ctx, s)
	if not actuel.venus[s] then
		actuel.venus[s] = true
		ctx.signaler(s, "evenement", 1)
	end
end

local GENRES = {}

function GENRES.etoiles(ctx, s)
	local racine = ctx.racine(s).CFrame.Position
	local lieu, mieux = nil, math.huge
	for _, l in ctx.def.lieux do
		local d = (l.x - racine.X) ^ 2 + (l.z - racine.Z) ^ 2
		if d < mieux and l.genre ~= "nid" then
			lieu, mieux = l, d
		end
	end
	local e = { duree = 90, etoiles = {} }
	for _ = 1, 16 do
		local a, d = ctx.hasard:NextNumber(0, math.pi * 2), lieu.r * ctx.hasard:NextNumber(0.5, 1.3)
		local x, z = lieu.x + math.cos(a) * d, lieu.z + math.sin(a) * d
		local eau = ctx.R.niveauEau(x, z)
		local y = math.max(ctx.R.hauteur(x, z), eau or -math.huge) + 3.4
		table.insert(e.etoiles, boule(2.2, Color3.fromRGB(255, 226, 130), Vector3.new(x, y, z), ctx.jeu))
	end
	annoncer(
		ctx,
		`🌠 Pluie d'étoiles : {lieu.nom} !`,
		`🌠 Star shower: {lieu.nomEn}!`,
		e.duree,
		Vector3.new(lieu.x, lieu.y + 30, lieu.z)
	)
	function e.pas()
		for k, o in e.etoiles do
			for _, j in presents(ctx) do
				if (ctx.racine(j).CFrame.Position - o.CFrame.Position).Magnitude < 9 then
					e.etoiles[k] = nil
					o:Destroy()
					local gain = ctx.gagner(j, ctx.echelle(j) * 0.12, "etoile")
					ctx.noter(j, `🌟 Étoile +{gain}`, `🌟 Star +{gain}`, "bien")
					participer(ctx, j)
					break
				end
			end
		end
		if next(e.etoiles) == nil then
			e.duree = 0
		end
	end
	function e.finir()
		for _, o in e.etoiles do
			o:Destroy()
		end
	end
	return e
end

function GENRES.doree(ctx)
	ctx.bonus.doree = 2
	annoncer(ctx, "✨ Heure dorée : tous les gains sont doublés !", "✨ Golden hour: all earnings doubled!", 60)
	local e = { duree = 60 }
	function e.pas()
		if e.duree < 30 then -- il suffit d'être là
			for _, s in presents(ctx) do
				participer(ctx, s)
			end
		end
	end
	function e.finir()
		ctx.bonus.doree = nil
	end
	return e
end

function GENRES.esprit(ctx, s)
	local p = ctx.racine(s).CFrame.Position
	local chemin, depart, mieux = nil, 1, math.huge
	for _, points in ctx.R.chemins do
		for i, q in ipairs(points) do
			local d = (q.x - p.X) ^ 2 + (q.z - p.Z) ^ 2
			if d < mieux then
				chemin, depart, mieux = points, i, d
			end
		end
	end
	if not chemin then
		return GENRES.doree(ctx)
	end
	local sens = if depart > #chemin / 2 then -1 else 1
	local e = { duree = 60, temps = {}, i = depart }
	local a = chemin[depart]
	local o = boule(3, Color3.fromRGB(140, 236, 255), Vector3.new(a.x, a.y + 7, a.z), ctx.jeu)
	annoncer(
		ctx,
		"🔮 Un esprit passe : reste près de lui !",
		"🔮 A spirit appears: stay close to it!",
		e.duree,
		o.CFrame.Position
	)
	function e.pas(dt)
		local but = chemin[e.i]
		local ici = o.CFrame.Position
		local vers = Vector3.new(but.x, but.y + 7, but.z) - ici
		if vers.Magnitude < 3 then
			e.i += sens
			if not chemin[e.i] then
				sens = -sens
				e.i += sens * 2
			end
		else
			o.CFrame = CFrame.new(ici + vers.Unit * math.min(vers.Magnitude, 17 * dt))
		end
		for _, j in presents(ctx) do
			if (ctx.racine(j).CFrame.Position - o.CFrame.Position).Magnitude < 32 then
				e.temps[j] = (e.temps[j] or 0) + dt
				participer(ctx, j)
			end
		end
		e.suivi = (e.suivi or 0) + dt
		if e.suivi >= 2 then -- le repère suit l'esprit, sans envoyer un message à chaque pas
			e.suivi = 0
			for _, j in presents(ctx) do
				ctx.repere(j, "evenement", o.CFrame.Position, "Événement", "Event")
			end
		end
	end
	function e.finir()
		o:Destroy()
		for j, t in e.temps do
			if ctx.sessions[j.joueur] == j then
				local gain = ctx.gagner(j, ctx.echelle(j) * math.min(1.2, t / 45), "esprit")
				ctx.noter(j, `🔮 L'esprit te remercie +{gain}`, `🔮 The spirit thanks you +{gain}`, "rare")
			end
		end
	end
	return e
end

M.boule, M.presents, M.annoncer, M.participer = boule, presents, annoncer, participer

-- `f(ctx, s)` prépare l'événement autour du joueur `s` : { duree, pas(dt), finir() }, ou nil.
function M.ajouter(genre, f)
	if not GENRES[genre] then
		table.insert(M.liste, genre)
	end
	GENRES[genre] = f
end

-- Un coin de vie (moteur/Places) occupe déjà cet endroit ?
local function occupe(ctx, x, z)
	local places = ctx.monde:FindFirstChild("Places")
	for _, o in places and places:GetChildren() or {} do
		local p = o:IsA("Model") and o.PrimaryPart and o.PrimaryPart.CFrame.Position
		if p and (p.X - x) ^ 2 + (p.Z - z) ^ 2 < 49 then
			return true
		end
	end
	return false
end

-- Endroit libre, sec et presque plat au bord du lieu le plus proche de `s` ; nil s'il n'y en a pas.
function M.place(ctx, s, pres, loin)
	local racine = ctx.racine(s).CFrame.Position
	local lieu, mieux = nil, math.huge
	for _, l in ctx.def.lieux do
		local d = (l.x - racine.X) ^ 2 + (l.z - racine.Z) ^ 2
		if d < mieux and l.genre ~= "nid" then
			lieu, mieux = l, d
		end
	end
	for essai = 1, 80 do -- les vingt derniers : mieux vaut un peu serré que pas d'événement
		local a, d = ctx.hasard:NextNumber(0, math.pi * 2), lieu.r * ctx.hasard:NextNumber(pres, loin)
		local x, z = lieu.x + math.cos(a) * d, lieu.z + math.sin(a) * d
		local eau = ctx.R.niveauEau(x, z)
		local h = ctx.R.hauteur(x, z)
		if
			(not eau or h > eau + 1.5)
			and ctx.R.pente(x, z) < 0.35
			and math.abs(h - lieu.y) < 24
			and (essai > 60 or not occupe(ctx, x, z))
		then
			return Vector3.new(x, h, z), lieu
		end
	end
	return nil, lieu
end

function M.lancer(ctx, genre)
	local la = presents(ctx)
	if actuel or #la == 0 then
		return false
	end
	local e = GENRES[genre](ctx, la[ctx.hasard:NextInteger(1, #la)])
	if not e then
		return false
	end
	e.genre = genre
	e.venus = {} -- joueurs déjà comptés comme participants
	actuel, M.actuel = e, e
	return true
end

function M.pas(ctx, dt)
	if actuel then
		local e = actuel
		e.duree -= dt
		e.pas(dt)
		if e.duree <= 0 then
			e.finir()
			actuel, M.actuel = nil, nil
			M.attente = PAUSE
			for _, s in ctx.sessions do
				ctx.repere(s, "evenement", nil)
				ctx.envoyer(s, { type = "bandeau" })
			end
		end
		return
	end
	M.attente -= dt
	if M.attente <= 0 then
		if ctx.Mode.sansEvenement and ctx.Mode.sansEvenement() then
			M.attente = 15
			return
		end
		tour += 1
		if not M.lancer(ctx, M.liste[(tour - 1) % #M.liste + 1]) then
			M.attente = 5
		end
	end
end

function M.sortir(_, s)
	if actuel then
		actuel.venus[s] = nil
	end
end

return M
