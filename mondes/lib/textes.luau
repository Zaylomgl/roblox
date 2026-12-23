--[[
	Taille des textes écrits sur les panneaux du monde. Tous s'ajustent à leur cadre (TextScaled), mais
	dans le vrai Roblox (essai du 23/12/2026) le nom sur l'enseigne d'un enclos est resté à la taille par
	défaut, minuscule. On écrit donc aussi une vraie taille, calculée d'après le cadre : elle ne sert que
	si l'ajustement ne se fait pas.
]]

local T = {}

local LARGEUR = 0.6 -- largeur moyenne d'une lettre, pour une taille de 1
local NOM = 14 -- longueur prévue pour un texte écrit plus tard par le jeu (nom d'un joueur)

local function longueur(texte: string): number
	local n = utf8.len(texte) or #texte
	return if texte == "Libre · Open" or n == 0 then NOM else n
end

-- Cadre d'un texte, en pixels de sa toile.
local function cadre(t, toile): (number, number)
	local l, h, o = 1, 1, t
	local dx, dy = 0, 0
	while o ~= toile do
		dx, dy = dx + o.Size.X.Offset * l, dy + o.Size.Y.Offset * h
		l, h = l * o.Size.X.Scale, h * o.Size.Y.Scale
		o = o.Parent
	end
	return l * toile.CanvasSize.X + dx, h * toile.CanvasSize.Y + dy
end

function T.taille(l: number, h: number, texte: string): number
	return math.clamp(math.floor(math.min(h * 0.8, l / (LARGEUR * longueur(texte)))), 8, 100)
end

function T.preparer(monde): number
	local nombre = 0
	for _, toile in monde:GetDescendants() do
		if toile:IsA("SurfaceGui") then
			for _, t in toile:GetDescendants() do
				if t:IsA("TextLabel") and t.TextScaled then
					local l, h = cadre(t, toile)
					local fr = t:GetAttribute("Fr") or ""
					t.TextSize = T.taille(l, h, if #fr > #t.Text then fr else t.Text)
					t.TextWrapped = true
					nombre += 1
				end
			end
		end
	end
	return nombre
end

return T
