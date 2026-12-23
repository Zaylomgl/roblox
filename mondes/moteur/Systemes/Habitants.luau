--[[
	Habitants : un par lieu. Ils racontent leur coin du monde et demandent parfois un service,
	soit porter un paquet à un autre habitant, soit accomplir quelque chose.
]]

local M = { liste = {} }

local function nomDe(h)
	return h.nom
end

function M.demarrer(ctx)
	local dossier = ctx.monde:FindFirstChild("Habitants")
	local Paroles = ctx.Paroles
	local prenoms = ctx.def.prenoms or Paroles.PRENOMS[ctx.def.nom]
	for k, l in ctx.def.lieux do
		local modele = dossier and dossier:FindFirstChild("Habitant_" .. l.cle)
		local genre = Paroles.GENRES[l.genre]
		if modele and genre then
			local tour = l.genre == "phare" and ctx.def.style and ctx.def.style.tour -- loin de la mer
			local h = {
				cle = l.cle,
				lieu = l,
				nom = prenoms[(k - 1) % #prenoms + 1],
				roleFr = if tour then "Gardienne de la tour" else genre[1],
				roleEn = if tour then "Tower Keeper" else genre[2],
				paroles = {},
				piece = modele.PrimaryPart,
			}
			for i = 3, #genre do
				table.insert(h.paroles, genre[i])
			end
			M.liste[l.cle] = h
			ctx.invite(modele.PrimaryPart, {
				fr = "Parler",
				en = "Talk",
				objetFr = `{h.nom}, {string.lower(h.roleFr)}`,
				objetEn = `{h.nom}, {h.roleEn}`,
				distance = 13,
			}, function(s)
				M.parler(ctx, s, h)
			end)
		end
	end
end

function M.entrer(ctx, s)
	s.parles = {}
	local v = s.donnees.service
	if v and type(v) == "table" and v.vers and not ctx.R.lieux[v.vers] then
		s.donnees.service = nil
	end
end

local function montrer(ctx, s)
	local v = s.donnees.service
	local but = v and v.vers and M.liste[v.vers]
	if but then
		ctx.repere(
			s,
			"service",
			but.piece.CFrame.Position + Vector3.new(0, 7, 0),
			`📦 Pour {nomDe(but)}`,
			`📦 For {nomDe(but)}`
		)
	else
		ctx.repere(s, "service", nil)
	end
end

function M.apparu(ctx, s)
	montrer(ctx, s)
end

local function payer(ctx, s, v)
	s.donnees.service = nil
	s.refus = os.clock() + 45 -- un peu de repos avant le service suivant
	montrer(ctx, s)
	local gain = ctx.gagner(s, ctx.echelle(s) * v.prix, "service")
	ctx.noter(s, `🤝 Service rendu, merci ! +{gain}`, `🤝 Favor done, thank you! +{gain}`, "rare")
	ctx.signaler(s, "service", 1)
	s.change = true
end

local function proposer(ctx, s, h)
	if s.donnees.service or os.clock() < (s.refus or 0) then
		return nil
	end
	local autres = {}
	for cle, a in M.liste do
		if cle ~= h.cle and s.donnees.lieux[cle] then
			table.insert(autres, a)
		end
	end
	table.sort(autres, function(a, b)
		return a.cle < b.cle
	end)
	if #autres > 0 and ctx.hasard:NextNumber() < 0.6 then
		local a = autres[ctx.hasard:NextInteger(1, #autres)]
		local d = (a.piece.CFrame.Position - h.piece.CFrame.Position).Magnitude
		return {
			vers = a.cle,
			prix = 0.4 + math.min(1, d / 2500),
			fr = `Porte ce paquet à {a.nom} ({a.lieu.nom}), s'il te plaît.`,
			en = `Please bring this parcel to {a.nom} ({a.lieu.nomEn}).`,
		}
	end
	local liste = ctx.Paroles.SERVICES[ctx.def.mode]
	local t = liste[ctx.hasard:NextInteger(1, #liste)]
	return { fait = t[1], n = t[2], fr = t[3], en = t[4], prix = 0.6 }
end

function M.parler(ctx, s, h)
	local maintenant = os.clock()
	if maintenant - (s.parles[h.cle] or -100) > 60 then
		s.parles[h.cle] = maintenant
		ctx.signaler(s, "habitant", 1)
	end
	local v = s.donnees.service
	if v and v.vers == h.cle then
		payer(ctx, s, v)
	end
	local parole = h.paroles[ctx.hasard:NextInteger(1, #h.paroles)]
	s.offre = proposer(ctx, s, h)
	ctx.envoyer(s, {
		type = "dialogue",
		nom = h.nom,
		roleFr = h.roleFr,
		roleEn = h.roleEn,
		fr = parole[1],
		en = parole[2],
		offreFr = s.offre and s.offre.fr,
		offreEn = s.offre and s.offre.en,
	})
end

function M.action(ctx, s, action)
	if action == "accepter" then
		if s.offre and not s.donnees.service then
			local o = s.offre
			s.donnees.service =
				{ vers = o.vers, fait = o.fait, n = o.n, reste = o.n, prix = o.prix, fr = o.fr, en = o.en }
			s.offre = nil
			montrer(ctx, s)
			ctx.noter(s, "🤝 Service accepté", "🤝 Favor accepted", "bien")
			s.change = true
		end
		return true
	elseif action == "abandonner" then
		s.donnees.service = nil
		montrer(ctx, s)
		s.change = true
		return true
	end
	return false
end

function M.evenement(ctx, s, fait, n)
	local v = s.donnees.service
	if v and v.fait == fait then
		v.reste -= n
		s.change = true
		if v.reste <= 0 then
			payer(ctx, s, v)
		end
	end
end

function M.etat(_, s, message)
	local v = s.donnees.service
	message.service = v and { fr = v.fr, en = v.en, reste = v.reste and math.max(0, math.ceil(v.reste)) }
end

return M
