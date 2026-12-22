--[[
	Mise en page de l'interface, hors de Roblox : calcule où tombe chaque bouton et chaque texte
	pour une taille d'écran donnée, puis cherche ce qui se chevauche, déborde ou devient illisible.

	Reproduit les règles courantes : UDim2, AnchorPoint, UIListLayout, UIGridLayout, UIPadding,
	UISizeConstraint, UIAspectRatioConstraint, listes défilantes. La largeur des textes est estimée :
	seul Roblox donne la vraie.
]]

local M = {}

-- Barre du haut de Roblox : l'interface commence en dessous (58 pixels, à revérifier dans Studio).
M.BARRE = 58
M.APPAREILS = {
	{ nom = "petit téléphone", l = 667, h = 375, tactile = true },
	{ nom = "téléphone", l = 844, h = 390, tactile = true },
	{ nom = "tablette", l = 1024, h = 768, tactile = true },
	{ nom = "ordinateur", l = 1920, h = 1080 },
}

-- Hors de Roblox, une propriété jamais écrite peut ne pas avoir de valeur par défaut connue.
local function lire(o, cle, defaut)
	local ok, v = pcall(function()
		return o[cle]
	end)
	return if ok and v ~= nil then v else defaut
end

local function udim(u, taille)
	return u.Scale * taille + u.Offset
end

local function enfants(o, classe)
	return o:FindFirstChildOfClass(classe)
end

local function trier(o, disposition)
	local liste = {}
	for k, e in o:GetChildren() do
		if e:IsA("GuiObject") and e.Visible then
			table.insert(liste, { e = e, k = k })
		end
	end
	local parNom = disposition.SortOrder.Name == "Name"
	table.sort(liste, function(a, b)
		if parNom and a.e.Name ~= b.e.Name then
			return a.e.Name < b.e.Name
		elseif not parNom and a.e.LayoutOrder ~= b.e.LayoutOrder then
			return a.e.LayoutOrder < b.e.LayoutOrder
		end
		return a.k < b.k
	end)
	return liste
end

local function dimensions(o, l, h)
	local x, y = udim(o.Size.X, l), udim(o.Size.Y, h)
	local c = enfants(o, "UISizeConstraint")
	if c then
		x, y = math.clamp(x, c.MinSize.X, c.MaxSize.X), math.clamp(y, c.MinSize.Y, c.MaxSize.Y)
	end
	local r = enfants(o, "UIAspectRatioConstraint")
	if r then
		if x / math.max(1, y) > r.AspectRatio then
			x = y * r.AspectRatio
		else
			y = x / r.AspectRatio
		end
	end
	return x, y
end

local ALIGNE = { Left = 0, Top = 0, Center = 0.5, Right = 1, Bottom = 1 }

--[[
	Renvoie la liste des objets visibles, de l'arrière vers l'avant :
	{ o, x, y, l, h, z, racine (enfant direct du ScreenGui), coupe = { x1, y1, x2, y2 } }.
]]
function M.calculer(playerGui, large, haut)
	local boites = {}
	local function poser(o, x, y, l, h, z, racine, coupe, parent)
		local b = { o = o, x = x, y = y, l = l, h = h, z = z, racine = racine, coupe = coupe, parent = parent }
		table.insert(boites, b)
		local defile = o.ClassName == "ScrollingFrame"
		if defile or o.ClipsDescendants then
			coupe = {
				math.max(coupe[1], x),
				math.max(coupe[2], y),
				math.min(coupe[3], x + l),
				math.min(coupe[4], y + h),
			}
		end
		M.contenu(o, x, y, l, h, z, racine, coupe, b, poser)
	end
	local ecrans = {}
	for _, g in playerGui:GetChildren() do
		if g.ClassName == "ScreenGui" and g.Enabled then
			table.insert(ecrans, g)
		end
	end
	table.sort(ecrans, function(a, b)
		return a.DisplayOrder < b.DisplayOrder
	end)
	for n, g in ecrans do
		local debut = if lire(g, "IgnoreGuiInset", false) then 0 else M.BARRE
		M.contenu(g, 0, debut, large, haut - debut, n * 1000, nil, { 0, 0, large, haut }, nil, poser)
	end
	table.sort(boites, function(a, b)
		return a.z < b.z
	end)
	return boites
end

local compteur = 0
function M.contenu(o, x, y, l, h, z, racine, coupe, parent, poser)
	local p = enfants(o, "UIPadding")
	if p then
		local g, t = udim(p.PaddingLeft, l), udim(p.PaddingTop, h)
		l, h = l - g - udim(p.PaddingRight, l), h - t - udim(p.PaddingBottom, h)
		x, y = x + g, y + t
	end
	local function rang(e)
		compteur += 1
		return z + e.ZIndex * 0.01 + (compteur % 1e6) * 1e-9
	end
	local liste, grille = enfants(o, "UIListLayout"), enfants(o, "UIGridLayout")
	if liste then
		local horizontal = liste.FillDirection.Name == "Horizontal"
		local tries, total = trier(o, liste), 0
		local ecart = udim(liste.Padding, if horizontal then l else h)
		for k, t in tries do
			t.l, t.h = dimensions(t.e, l, h)
			total += (if horizontal then t.l else t.h) + (if k > 1 then ecart else 0)
		end
		local ax, ay = ALIGNE[liste.HorizontalAlignment.Name], ALIGNE[liste.VerticalAlignment.Name]
		local cx = if horizontal then x + (l - total) * ax else x
		local cy = if horizontal then y else y + (h - total) * ay
		for _, t in tries do
			local ex = if horizontal then cx else x + (l - t.l) * ax
			local ey = if horizontal then y + (h - t.h) * ay else cy
			poser(t.e, ex, ey, t.l, t.h, rang(t.e), racine or t.e, coupe, parent)
			if horizontal then
				cx += t.l + ecart
			else
				cy += t.h + ecart
			end
		end
	elseif grille then
		local cl, ch = udim(grille.CellSize.X, l), udim(grille.CellSize.Y, h)
		local px, py = udim(grille.CellPadding.X, l), udim(grille.CellPadding.Y, h)
		local vertical = grille.FillDirection.Name == "Vertical"
		local tries = trier(o, grille)
		local parLigne =
			math.max(1, math.floor((if vertical then h + py else l + px) / (if vertical then ch + py else cl + px)))
		if grille.FillDirectionMaxCells > 0 then
			parLigne = math.min(parLigne, grille.FillDirectionMaxCells)
		end
		local lignes = math.ceil(#tries / parLigne)
		local largeur = if vertical then lignes * (cl + px) - px else math.min(#tries, parLigne) * (cl + px) - px
		local coin = grille.StartCorner.Name
		local ox = x + (l - largeur) * ALIGNE[grille.HorizontalAlignment.Name]
		for k, t in tries do
			local a, b = (k - 1) // parLigne, (k - 1) % parLigne
			local i, j = if vertical then a else b, if vertical then b else a
			if string.find(coin, "Right") then
				i = (if vertical then lignes else parLigne) - 1 - i
			end
			poser(t.e, ox + i * (cl + px), y + j * (ch + py), cl, ch, rang(t.e), racine or t.e, coupe, parent)
		end
	else
		for _, e in o:GetChildren() do
			if e:IsA("GuiObject") and e.Visible then
				local el, eh = dimensions(e, l, h)
				local ex = x + udim(e.Position.X, l) - e.AnchorPoint.X * el
				local ey = y + udim(e.Position.Y, h) - e.AnchorPoint.Y * eh
				poser(e, ex, ey, el, eh, rang(e), racine or e, coupe, parent)
			end
		end
	end
end

-- Largeur d'un caractère, en part de la taille du texte (Gotham gras, estimation).
local function largeurTexte(texte)
	local n = 0
	for _, c in utf8.codes(texte) do
		n += if c > 0x2000
			then 1.1
			elseif c == 32 then 0.3
			elseif c == 105 or c == 108 or c == 39 or c == 46 then 0.32
			elseif c >= 65 and c <= 90 then 0.72
			else 0.6
	end
	return n
end

-- Taille à laquelle un texte s'affiche, ou nil s'il n'y a pas de texte.
function M.tailleTexte(b)
	local o = b.o
	if not (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) or o.Text == "" then
		return nil
	elseif not o.TextScaled then
		return o.TextSize
	end
	local l, h = b.l, b.h
	local p = enfants(o, "UIPadding")
	if p then
		l -= udim(p.PaddingLeft, l) + udim(p.PaddingRight, l)
		h -= udim(p.PaddingTop, h) + udim(p.PaddingBottom, h)
	end
	local c = enfants(o, "UITextSizeConstraint")
	local n = largeurTexte(o.Text)
	for taille = math.min(100, if c then c.MaxTextSize else 100), 1, -1 do
		-- TextScaled revient à la ligne tout seul ; un peu de perte à chaque fin de ligne
		local lignes = math.ceil(n * taille / math.max(1, l) * (if n * taille > l then 1.08 else 1))
		if lignes * taille * 1.12 <= h + 1 then
			return taille
		end
	end
	return 1
end

local function dessine(b) -- a-t-on quelque chose à voir ici ?
	local o = b.o
	return o.BackgroundTransparency < 0.95 or M.tailleTexte(b) ~= nil
end

local function descend(b, a)
	while b do
		if b == a then
			return true
		end
		b = b.parent
	end
	return false
end

-- Panneau ouvert exprès, qui passe devant le reste : chevaucher le jeu est normal.
local function devant(b)
	return b.racine.ZIndex >= 10
end

-- Fenêtres de deux scripts différents : une seule doit être ouverte à la fois.
local function fenetre(b)
	return b.racine.ZIndex >= 10 and b.o == b.racine
end

--[[
	Problèmes d'un écran : liste de textes. `zones` : rectangles réservés { nom, x, y, l, h }
	(bouton de saut de Roblox…).
]]
function M.problemes(boites, large, haut, zones, minimum: number?)
	local r, vus = {}, {}
	local function dire(cle, s)
		if not vus[cle] then
			vus[cle] = true
			table.insert(r, s)
		end
	end
	local utiles = {}
	for _, b in boites do
		if dessine(b) then
			local x1, y1 = math.max(b.x, b.coupe[1]), math.max(b.y, b.coupe[2])
			local x2, y2 = math.min(b.x + b.l, b.coupe[3]), math.min(b.y + b.h, b.coupe[4])
			if x2 > x1 and y2 > y1 then
				b.v = { x1, y1, x2, y2 }
				table.insert(utiles, b)
			end
			local dansListe = b.coupe[1] > 0 or b.coupe[3] < large or b.coupe[4] < haut
			if not dansListe and (b.x < -1 or b.y < -1 or b.x + b.l > large + 1 or b.y + b.h > haut + 1) then
				dire(b.o, `{b.o:GetFullName()} sort de l'écran`)
			end
			local taille = M.tailleTexte(b)
			if taille and taille < (minimum or 10) and x2 > x1 and y2 > y1 then
				dire(
					`{b.racine.Name}/{b.o.Name}/taille`,
					`{b.racine.Name}/{b.o.Name} : texte de {taille} px, « {string.sub(b.o.Text, 1, 40)} »`
				)
			end
		end
	end
	local function commun(a, b)
		return math.min(a[3], b[3]) - math.max(a[1], b[1]), math.min(a[4], b[4]) - math.max(a[2], b[2])
	end
	for i, a in utiles do
		for j = i + 1, #utiles do
			local b = utiles[j]
			if a.racine ~= b.racine and not devant(a) and not devant(b) then
				local cx, cy = commun(a.v, b.v)
				if cx > 3 and cy > 3 then
					local n1, n2 = a.racine.Name, b.racine.Name
					dire(
						if n1 < n2 then n1 .. n2 else n2 .. n1,
						`{n1} et {n2} se chevauchent de {math.floor(cx)} × {math.floor(cy)} px`
					)
				end
			elseif a.racine ~= b.racine and devant(a) ~= devant(b) then
				if devant(a) then -- b est dessiné après a
					local cx, cy = commun(a.v, b.v)
					if cx > 3 and cy > 3 then
						dire(
							`{a.racine.Name}<{b.racine.Name}`,
							`{b.racine.Name} passe devant la fenêtre {a.racine.Name}`
						)
					end
				end
			elseif a.racine ~= b.racine and fenetre(a) and fenetre(b) then
				dire(`{a.racine.Name}+{b.racine.Name}`, `deux fenêtres ouvertes : {a.racine.Name} et {b.racine.Name}`)
			elseif
				a.racine == b.racine
				and not descend(b, a)
				and not descend(a, b)
				and a.o:IsA("TextButton")
				and b.o:IsA("TextButton")
			then
				local cx, cy = commun(a.v, b.v)
				if cx > 3 and cy > 3 then
					dire(`{a.o.Name}{b.o.Name}`, `boutons {a.o.Name} et {b.o.Name} l'un sur l'autre ({a.racine.Name})`)
				end
			end
		end
		for _, z in zones or {} do
			local cx, cy = commun(a.v, { z[2], z[3], z[2] + z[4], z[3] + z[5] })
			if cx > 3 and cy > 3 and not devant(a) then
				dire(z[1] .. a.racine.Name, `{a.racine.Name} couvre {z[1]}`)
			end
		end
	end
	return r
end

-- Commandes tactiles de Roblox : bouton de saut, en bas à droite (taille selon l'écran).
function M.zones(appareil)
	if not appareil.tactile then
		return {}
	end
	local t = if math.min(appareil.l, appareil.h) <= 500 then 70 else 120
	return { { "le bouton de saut", appareil.l - t * 1.5 + 10, appareil.h - t - 20, t, t } }
end

return M
