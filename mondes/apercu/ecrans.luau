--[[
	Calcule ce que montre l'écran d'un joueur, fenêtre par fenêtre, sans Roblox.
	lune run mondes/apercu/ecrans <monde> [fr-fr|en-us] [début du titre]  → build/ecrans/<monde>.json
	Le dessin se fait ensuite dans tableau.mjs. Tailles et textes sont une approximation.
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Moteur = require("../../pipeline/lib/moteur")
local assembler = require("../lib/assembler")
local miseEnPage = require("../../pipeline/lib/miseEnPage")
local visite = require("../../pipeline/lib/visite")

local nom, langue, choix = process.args[1], process.args[2] or "fr-fr", process.args[3]
local game, R = assembler.place(nom)
game:GetService("Workspace").Monde:SetAttribute("RayonRelief", 170)
local m = Moteur.nouveau(game)
m.sol = R.hauteur
m:demarrerServeur()
local joueur = m:ajouterJoueur("Lina", 1, langue)
m:avancer(12)

local function rvb(c)
	return { c.R * 255 // 1, c.G * 255 // 1, c.B * 255 // 1 }
end

local vues, defauts = {}, 0
visite(m, game, joueur, function(titre)
	if choix and string.sub(titre, 1, #choix) ~= choix then
		return
	end
	for _, a in miseEnPage.APPAREILS do
		m:ecran(a.l, a.h)
		m:avancer(0.2)
		local boites = miseEnPage.calculer(joueur.PlayerGui, a.l, a.h)
		for _, x in miseEnPage.problemes(boites, a.l, a.h, miseEnPage.zones(a)) do
			defauts += 1
			print(`{titre}, {a.nom} : {x}`)
		end
		local liste = {}
		for _, b in boites do
			local o = b.o
			local corps = miseEnPage.tailleTexte(b)
			local coin = o:FindFirstChildOfClass("UICorner")
			table.insert(liste, {
				x = b.x,
				y = b.y,
				l = b.l,
				h = b.h,
				coupe = b.coupe,
				voile = o.BackgroundTransparency,
				fond = rvb(o.BackgroundColor3),
				texte = if corps then o.Text else "",
				corps = corps or 0,
				encre = if corps then rvb(o.TextColor3) else { 0, 0, 0 },
				cote = if corps then o.TextXAlignment.Name else "Center",
				rayon = if coin then coin.CornerRadius.Offset else 0,
			})
		end
		table.insert(vues, { titre = titre, appareil = a.nom, l = a.l, h = a.h, boites = liste })
	end
end)
fs.writeDir("build/ecrans")
fs.writeFile(`build/ecrans/{nom}.json`, serde.encode("json", vues))
print(`✔ {nom} : {#vues} écrans, {defauts} défaut(s)`)
