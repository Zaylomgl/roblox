--[[
	L'interface hors vol : compteurs, prochain objectif, menu, et les panneaux
	(avions, animaux, index, renaissance, récompenses, quêtes, réglages).
	Tout est reconstruit à partir de Etat.profil à chaque message du serveur.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Ambiances = require(Partage.Ambiances)
local Bestiaire = require(Partage.Bestiaire)
local Bandeau = require(Partage.Bandeau)
local Catalogue = require(Partage.Catalogue)
local Formules = require(Partage.Formules)
local Hangar = require(Partage.Hangar)
local Textes = require(Partage.Textes)
local Effets = require(script.Parent.Effets)
local Etat = require(script.Parent.Etat)
local Sons = require(script.Parent.Sons)
local UI = require(script.Parent.UI)

local Interface = {}

local t = Textes.t
local C = UI.C
local abreger = Formules.abreger

local texteArgent: TextLabel
local texteRevenu: TextLabel
local textePuissance: TextLabel
local texteRecord: TextLabel
local cadreObjectif: Frame
local texteObjectif: TextLabel
local barreObjectif: Frame
local bandeauEvenement: TextLabel
local pastilles = {} -- nom du menu → Frame
local dernierePuissance: number? = nil
local selection: number? = nil -- uid de la créature choisie dans le panneau des animaux
local PANNEAUX = {}
-- Boutons « dans 4:12 » du panneau des cadeaux : leur texte est mis à jour sur place.
local rebours: { { bouton: TextButton, secondes: number } } = {}
local derniereSignature: string? = nil

local function rgbVert(): Color3
	return Color3.fromRGB(150, 255, 170)
end

local function demander(nom: string, ...): (boolean, any)
	local ok, resultat = Etat.action(nom, ...)
	if ok then
		Sons.jouer("achat")
		if string.sub(nom, 1, 7) == "acheter" or nom == "ameliorerSalle" then
			Effets.eclair(C.vert, 0.22, 0.35)
			Effets.rebond(texteArgent)
		elseif string.sub(nom, 1, 8) == "reclamer" then
			Effets.eclair(C.jaune, 0.25, 0.4)
		end
	else
		Sons.jouer("erreur")
		UI.message(if resultat == "argent_insuffisant" then t("erreur_argent") else t("erreur_generique"), C.rouge, 2)
	end
	return ok, resultat
end

local function rareteDe(especeId: string)
	local espece = Catalogue.ESPECES[especeId]
	for _, rarete in Catalogue.RARETES do
		if espece and rarete.id == espece.rarete then
			return rarete
		end
	end
	return Catalogue.RARETES[1]
end

local function jourServeur(): number
	return math.floor(Etat.heureServeur() / 86400)
end

local function nomAchat(achat): string
	if achat.type == "avion" then
		local fiche = Catalogue.AVION_PAR_ID[achat.id]
		return if fiche then fiche.nom else "Plane"
	elseif achat.type == "salle" then
		return "Wind Tunnel upgrade"
	elseif achat.type == "emplacement" then
		return "Pen slot"
	end
	return "Rebirth"
end

-- Compteurs et menu -----------------------------------------------------------------

local function pastille(parent: Instance): Frame
	local p = UI.cadre({
		BackgroundColor3 = C.rouge,
		Size = UDim2.fromOffset(22, 22),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 6, 0, -6),
		Rayon = 11,
		Visible = false,
		ZIndex = 6,
		Parent = parent,
	})
	UI.texte({ Text = "!", TextSize = 18, Size = UDim2.fromScale(1, 1), Contour = false, ZIndex = 7, Parent = p })
	return p
end

local function construireHUD(racine: Frame)
	local colonne = UI.creer("Frame", {
		Name = "Compteurs",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 66),
		Size = UDim2.fromOffset(250, 150),
		Parent = racine,
	})
	UI.ancrerHaut(colonne, 0)
	local function pilule(y: number, couleur: Color3, symbole: string): TextLabel
		local cadre = UI.cadre({
			BackgroundColor3 = C.fond,
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(236, 44),
			Rayon = 22,
			Parent = colonne,
		})
		local rond = UI.cadre({
			BackgroundColor3 = couleur,
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.fromOffset(36, 36),
			Rayon = 18,
			Trait = false,
			Parent = cadre,
		})
		UI.texte({ Text = symbole, TextSize = 24, Size = UDim2.fromScale(1, 1), Parent = rond })
		return UI.texte({
			Text = "",
			TextSize = 26,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(50, 0),
			Size = UDim2.new(1, -58, 1, 0),
			Ajuste = true,
			Parent = cadre,
		})
	end
	texteArgent = pilule(0, C.vert, "$")
	texteRevenu = UI.texte({
		Text = "",
		TextSize = 20,
		TextColor3 = rgbVert(),
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(244, 8),
		Size = UDim2.fromOffset(150, 28),
		Parent = colonne,
	})
	textePuissance = pilule(50, C.bleu, "P")
	texteRecord = pilule(100, C.violet, "B")

	-- Menu : deux colonnes de boutons de 76 px
	local menu = UI.creer("Frame", {
		Name = "Menu",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 222),
		Size = UDim2.fromOffset(170, 340),
		Parent = racine,
	})
	UI.ancrerHaut(menu, 156)
	UI.creer("UIGridLayout", {
		CellSize = UDim2.fromOffset(76, 76),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = menu,
	})
	local entrees = {
		{ "avions", "✈️", t("menu_avions"), C.bleu },
		{ "animaux", "🐾", t("menu_animaux"), C.vert },
		{ "index", "📖", t("menu_index"), C.violet },
		{ "renaissance", "⭐", t("menu_renaissance"), C.rose },
		{ "cadeaux", "🎁", t("menu_cadeaux"), C.jaune },
		{ "quetes", "📜", t("menu_quetes"), C.rouge },
		{ "reglages", "⚙️", t("menu_reglages"), C.carte },
	}
	for ordre, entree in entrees do
		local bouton = UI.bouton({
			Name = entree[1],
			Text = "",
			BackgroundColor3 = entree[4],
			LayoutOrder = ordre,
			Parent = menu,
			Action = function()
				Sons.jouer("clic")
				if UI.panneauOuvert() == entree[1] then
					UI.fermer()
				else
					Interface.ouvrir(entree[1])
				end
			end,
		})
		UI.texte({
			Text = entree[2],
			TextSize = 34,
			Size = UDim2.new(1, 0, 0, 44),
			Position = UDim2.fromOffset(0, 0),
			Contour = false,
			Parent = bouton,
		})
		UI.texte({
			Text = entree[3],
			TextSize = 15,
			Size = UDim2.new(1, 8, 0, 20),
			Position = UDim2.new(0, -4, 1, -22),
			Ajuste = true,
			Parent = bouton,
		})
		pastilles[entree[1]] = pastille(bouton)
	end

	-- Prochain objectif
	cadreObjectif = UI.cadre({
		Name = "Objectif",
		BackgroundColor3 = C.fond,
		-- En haut au centre : le coin droit appartient au tableau des joueurs de Roblox
		-- (constaté dans Studio le 27/12/2026, les deux se recouvraient).
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 66),
		Size = UDim2.fromOffset(300, 62),
		Parent = racine,
	})
	UI.ancrerHaut(cadreObjectif, 0)
	texteObjectif = UI.texte({
		Text = "",
		TextSize = 20,
		Ajuste = true,
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 30),
		Parent = cadreObjectif,
	})
	local fond = UI.cadre({
		BackgroundColor3 = C.sombre,
		Position = UDim2.fromOffset(10, 38),
		Size = UDim2.new(1, -20, 0, 14),
		Rayon = 7,
		Trait = false,
		Parent = cadreObjectif,
	})
	barreObjectif =
		UI.cadre({ BackgroundColor3 = C.vert, Size = UDim2.fromScale(0, 1), Rayon = 7, Trait = false, Parent = fond })

	bandeauEvenement = UI.texte({
		Name = "Evenement",
		Text = "",
		TextSize = 28,
		TextColor3 = C.jaune,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(520, 40),
		Visible = false,
		Parent = racine,
	})
end

local function majHUD()
	local p = Etat.profil
	if not p then
		return
	end
	Effets.compter(texteArgent, p.argent or 0, abreger)
	if dernierePuissance and (p.puissance or 0) > dernierePuissance and not Etat.enVol and not UI.panneauOuvert() then
		Effets.texte(
			"+" .. abreger(p.puissance - dernierePuissance) .. " " .. t("puissance"),
			C.bleu,
			Vector2.new(0.5, 0.56),
			32,
			0.7
		)
		Effets.rebond(textePuissance, 0.1)
	end
	dernierePuissance = p.puissance or 0
	texteRevenu.Text = "+" .. t("par_seconde", "$" .. abreger(p.revenu or 0))
	textePuissance.Text = t("puissance") .. " " .. abreger(p.puissance or 0)
	texteRecord.Text = t("meilleure") .. " " .. t("distance", abreger(p.meilleureDistance or 0))
	local achat = p.prochainAchat
	-- Tant que l'enclos a des places libres, une place de plus n'est pas un objectif :
	-- on montre à la place le prochain avion ou la prochaine soufflerie (constat de
	-- l'essai Studio du 27/12/2026 : « Next: Pen slot » s'affichait avec 5 places vides).
	if type(achat) == "table" and achat.type == "emplacement" and #(p.enclos or {}) < (p.emplacements or 0) then
		local mieux = nil
		local actuel = Catalogue.AVION_PAR_ID[p.avion]
		for _, avion in ipairs(Catalogue.AVIONS) do
			if
				not (p.avions or {})[avion.id]
				and (avion.renaissancesRequises or 0) <= (p.renaissances or 0)
				and (not actuel or avion.portee > actuel.portee)
				and (not mieux or avion.prix < mieux.prix)
			then
				mieux = { type = "avion", prix = avion.prix, id = avion.id }
			end
		end
		local salle = Catalogue.SALLE[(p.niveauSalle or 0) + 1]
		if salle and (not mieux or salle.prix < mieux.prix) then
			mieux = { type = "salle", prix = salle.prix }
		end
		achat = mieux or achat
	end
	if type(achat) == "table" and achat.prix then
		cadreObjectif.Visible = not Etat.enVol
		texteObjectif.Text = "Next: " .. nomAchat(achat) .. "  $" .. abreger(achat.prix)
		local part = math.clamp((p.argent or 0) / math.max(1, achat.prix), 0, 1)
		barreObjectif.Size = UDim2.fromScale(part, 1)
		barreObjectif.BackgroundColor3 = if part >= 1 then C.jaune else C.vert
	else
		cadreObjectif.Visible = false
	end
	-- Pastilles : quelque chose à réclamer ou à acheter
	local peutAcheter = type(achat) == "table"
		and (achat.type == "avion" or achat.type == "salle")
		and (p.argent or 0) >= achat.prix
	pastilles.avions.Visible = peutAcheter == true
	local quotidien = (p.quotidien and p.quotidien.jour or -1) < jourServeur()
	local palier = false
	for indice, lot in Catalogue.PALIERS_TEMPS do
		if Etat.secondes() >= lot.secondes and not (p.paliers and p.paliers[tostring(indice)]) then
			palier = true
		end
	end
	pastilles.cadeaux.Visible = quotidien or palier
	local quete = false
	for _, q in (p.quetes and p.quetes.liste) or {} do
		local modele = Catalogue.QUETE_PAR_ID[q.id]
		if modele and q.progres >= modele.cible and not q.reclamee then
			quete = true
		end
	end
	pastilles.quetes.Visible = quete
	local cout = Formules.coutRenaissance(p.renaissances or 0)
	pastilles.renaissance.Visible = (p.argent or 0) >= cout.argent and (p.distanceCycle or 0) >= cout.distance
	pastilles.animaux.Visible = #(p.sac or {}) > 0 and #(p.enclos or {}) < (p.emplacements or 0)

	-- Événement en cours, sinon annonce du prochain, sinon bonus d'amis. Le choix est fait par
	-- Partage/Bandeau : identifiant inconnu ignoré, bandeau masqué dès l'heure atteinte.
	local choix = Bandeau.choisir(Etat.session, Etat.heureServeur())
	if choix.genre == "evenement" then
		bandeauEvenement.Visible = true
		bandeauEvenement.Text = t("evenement_" .. choix.id) .. "  " .. choix.reste .. "s"
	elseif choix.genre == "annonce" then
		bandeauEvenement.Visible = true
		bandeauEvenement.Text = t("evenement_annonce", Catalogue.EVENEMENTS.parId[choix.id].nom, choix.reste)
	elseif choix.genre == "amis" then
		bandeauEvenement.Visible = true
		bandeauEvenement.Text = t("amis", math.min(5, Etat.session.amis) * 10)
	else
		bandeauEvenement.Visible = false
		bandeauEvenement.Text = ""
	end
end

-- Le bandeau d'un événement ou d'une annonce se met à jour de lui-même à son échéance, sans
-- attendre un message du serveur (les mises à jour ordinaires arrivent une fois par seconde).
local function rafraichirBandeauA(secondes: number?)
	if type(secondes) == "number" and secondes > 0 then
		task.delay(secondes + 0.1, majHUD)
	end
end

-- Panneaux ------------------------------------------------------------------------------

local function ligne(parent: Instance, hauteur: number, ordre: number): Frame
	return UI.cadre({
		BackgroundColor3 = C.carte,
		Size = UDim2.new(1, -4, 0, hauteur),
		LayoutOrder = ordre,
		ZIndex = 22,
		Parent = parent,
	})
end

local function vignette(parent: Instance, taille: UDim2, position: UDim2): ViewportFrame
	local v = UI.creer("ViewportFrame", {
		BackgroundColor3 = C.sombre,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Size = taille,
		Position = position,
		ZIndex = 23,
		Parent = parent,
	})
	UI.coin(v, 10)
	return v
end

function PANNEAUX.avions()
	local p = Etat.profil
	local _, contenu = UI.panneau("avions", t("menu_avions"), C.bleu)
	local liste = UI.liste(contenu)
	-- Améliorations du terrain
	local haut = ligne(liste, 84, 0)
	local salle = Catalogue.SALLE[(p.niveauSalle or 1) + 1]
	local boutonSalle = UI.bouton({
		Text = if salle then t("salle", abreger(salle.prix)) else "TUNNEL MAX",
		BackgroundColor3 = C.bleu,
		Position = UDim2.fromOffset(8, 6),
		Size = UDim2.new(0.5, -12, 1, -12),
		ZIndex = 23,
		Parent = haut,
		Action = function()
			demander("ameliorerSalle")
		end,
	})
	UI.activer(boutonSalle, salle ~= nil and p.argent >= salle.prix, C.bleu)
	local prixPlace = Catalogue.EMPLACEMENTS.prix((p.emplacements or 0) + 1)
	local boutonPlace = UI.bouton({
		Text = if prixPlace then t("emplacement", abreger(prixPlace)) else "PEN MAX",
		BackgroundColor3 = C.vert,
		Position = UDim2.new(0.5, 4, 0, 6),
		Size = UDim2.new(0.5, -12, 1, -12),
		ZIndex = 23,
		Parent = haut,
		Action = function()
			demander("acheterEmplacement")
		end,
	})
	UI.activer(boutonPlace, prixPlace ~= nil and p.argent >= prixPlace, C.vert)

	for ordre, fiche in Catalogue.AVIONS do
		local carte = ligne(liste, 104, ordre)
		Hangar.vignette(vignette(carte, UDim2.fromOffset(130, 88), UDim2.fromOffset(8, 8)), fiche.id)
		UI.texte({
			Text = fiche.nom,
			TextSize = 26,
			TextXAlignment = Enum.TextXAlignment.Left,
			Ajuste = true,
			Position = UDim2.fromOffset(150, 8),
			Size = UDim2.new(1, -350, 0, 34),
			ZIndex = 23,
			Parent = carte,
		})
		UI.texte({
			Text = "Range " .. abreger(fiche.portee) .. "   " .. t("chance", tostring(fiche.chance)),
			TextSize = 20,
			TextColor3 = C.gris,
			TextXAlignment = Enum.TextXAlignment.Left,
			Ajuste = true,
			Position = UDim2.fromOffset(150, 48),
			Size = UDim2.new(1, -350, 0, 28),
			ZIndex = 23,
			Parent = carte,
		})
		local possede = p.avions and p.avions[fiche.id]
		local verrou = (fiche.renaissancesRequises or 0) > (p.renaissances or 0)
		local texte, couleur, actif = "", C.vert, true
		if p.avion == fiche.id then
			texte, couleur, actif = t("equipe"), C.carte, false
		elseif possede then
			texte, couleur = t("equiper"), C.bleu
		elseif verrou then
			texte, couleur, actif = t("renaissance_requise", fiche.renaissancesRequises), C.rouge, false
		elseif p.argent >= fiche.prix then
			texte = t("acheter") .. "  $" .. abreger(fiche.prix)
		else
			texte, actif = "$" .. abreger(fiche.prix), false
		end
		local bouton = UI.bouton({
			Text = texte,
			BackgroundColor3 = couleur,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(176, 76),
			ZIndex = 23,
			Parent = carte,
			Action = function()
				if possede then
					demander("equiperAvion", fiche.id)
				else
					local ok = demander("acheterAvion", fiche.id)
					if ok then
						Etat.action("equiperAvion", fiche.id)
					end
				end
			end,
		})
		UI.activer(bouton, actif, couleur)
	end
end

function PANNEAUX.animaux()
	local p = Etat.profil
	local _, contenu = UI.panneau("animaux", t("menu_animaux"), C.vert, 700, 540)
	UI.texte({
		Text = t("enclos", #p.enclos, p.emplacements) .. "     " .. t("sac", #p.sac, Catalogue.SAC_MAX),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(0.5, 0, 0, 30),
		ZIndex = 23,
		Parent = contenu,
	})
	UI.bouton({
		Text = t("meilleur_enclos"),
		BackgroundColor3 = C.bleu,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -150, 0, -4),
		Size = UDim2.fromOffset(160, 44),
		TextSize = 18,
		ZIndex = 23,
		Parent = contenu,
		Action = function()
			demander("meilleurEnclos")
		end,
	})
	UI.bouton({
		Text = t("vendre_communs"),
		BackgroundColor3 = C.rouge,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, -4),
		Size = UDim2.fromOffset(142, 44),
		TextSize = 18,
		ZIndex = 23,
		Parent = contenu,
		Action = function()
			demander("vendreTout", "commun")
		end,
	})
	local zone = UI.creer("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 46),
		Size = UDim2.new(1, 0, 1, -136),
		ZIndex = 22,
		Parent = contenu,
	})
	local grille = UI.liste(zone, Vector2.new(150, 176), 8)
	local barre = UI.creer("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 80),
		ZIndex = 22,
		Parent = contenu,
	})

	local choisie, dansEnclos = nil, false
	local ordre = 0
	local function carte(creature, enclos: boolean)
		ordre += 1
		local rarete = rareteDe(creature.espece)
		local teinte = Ambiances.couleur(rarete.couleur)
		local bouton = UI.creer("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = if enclos then C.carte else C.panneau,
			BorderSizePixel = 0,
			LayoutOrder = ordre,
			ZIndex = 22,
			Parent = grille,
		})
		UI.coin(bouton, 12)
		local trait = UI.trait(
			bouton,
			if selection == creature.uid then 5 else 3,
			if selection == creature.uid then C.jaune else teinte
		)
		Bestiaire.vignette(
			vignette(bouton, UDim2.new(1, -12, 0, 96), UDim2.fromOffset(6, 6)),
			creature.espece,
			creature.taille,
			creature.mutation
		)
		UI.texte({
			Text = Catalogue.ESPECES[creature.espece].nom,
			TextColor3 = teinte,
			TextSize = 18,
			Ajuste = true,
			Position = UDim2.fromOffset(4, 104),
			Size = UDim2.new(1, -8, 0, 24),
			ZIndex = 23,
			Parent = bouton,
		})
		local details = {}
		if creature.taille ~= "normal" then
			table.insert(details, Catalogue.TAILLES[creature.taille].nom)
		end
		if creature.mutation ~= "aucune" then
			table.insert(details, Catalogue.MUTATIONS[creature.mutation].nom)
		end
		UI.texte({
			Text = table.concat(details, " "),
			TextColor3 = C.jaune,
			TextSize = 15,
			Ajuste = true,
			Position = UDim2.fromOffset(4, 127),
			Size = UDim2.new(1, -8, 0, 20),
			ZIndex = 23,
			Parent = bouton,
		})
		UI.texte({
			Text = (if enclos then "" else "(bag) ")
				.. t("par_seconde", "$" .. abreger(Formules.revenuCreature(creature, p))),
			TextColor3 = rgbVert(),
			TextSize = 16,
			Ajuste = true,
			Position = UDim2.fromOffset(4, 148),
			Size = UDim2.new(1, -8, 0, 22),
			ZIndex = 23,
			Parent = bouton,
		})
		if selection == creature.uid then
			choisie, dansEnclos = creature, enclos
		end
		bouton.Activated:Connect(function()
			selection = creature.uid
			trait.Color = C.jaune
			PANNEAUX.animaux()
		end)
	end
	for _, creature in p.enclos do
		carte(creature, true)
	end
	for _, creature in p.sac do
		carte(creature, false)
	end

	if choisie then
		local uid = choisie.uid
		UI.bouton({
			Text = if dansEnclos then t("ranger") else t("placer"),
			BackgroundColor3 = C.bleu,
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.new(0.5, -6, 1, -8),
			TextSize = 28,
			ZIndex = 23,
			Parent = barre,
			Action = function()
				selection = nil
				demander(if dansEnclos then "ranger" else "placer", uid)
			end,
		})
		UI.bouton({
			Text = t("vendre", abreger(Formules.prixVente(choisie))),
			BackgroundColor3 = C.rouge,
			Position = UDim2.new(0.5, 6, 0, 4),
			Size = UDim2.new(0.5, -6, 1, -8),
			TextSize = 28,
			ZIndex = 23,
			Parent = barre,
			Action = function()
				selection = nil
				demander("vendre", uid)
			end,
		})
	else
		local prixPlace = Catalogue.EMPLACEMENTS.prix((p.emplacements or 0) + 1)
		local bouton = UI.bouton({
			Text = if prixPlace then t("emplacement", abreger(prixPlace)) else "PEN MAX",
			BackgroundColor3 = C.vert,
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.new(1, 0, 1, -8),
			TextSize = 28,
			ZIndex = 23,
			Parent = barre,
			Action = function()
				demander("acheterEmplacement")
			end,
		})
		UI.activer(bouton, prixPlace ~= nil and p.argent >= prixPlace, C.vert)
	end
end

function PANNEAUX.index()
	local p = Etat.profil
	local total, trouvees = 0, 0
	for id in Catalogue.ESPECES do
		total += 1
		if p.index[id] then
			trouvees += 1
		end
	end
	local _, contenu = UI.panneau("index", t("index_titre", trouvees, total), C.violet, 700, 540)
	local liste = UI.liste(contenu)
	UI.texte({
		Text = t("index_bonus", 10),
		TextSize = 20,
		TextColor3 = C.jaune,
		Size = UDim2.new(1, 0, 0, 28),
		LayoutOrder = 0,
		ZIndex = 23,
		Parent = liste,
	})
	local function carteIndex(bloc: Frame, espece, i: number)
		local entree = p.index[espece.id]
		local case = vignette(bloc, UDim2.fromOffset(76, 92), UDim2.fromOffset(10 + (i - 1) * 82, 38))
		Bestiaire.vignette(case, espece.id, "normal", "aucune", entree == nil)
		UI.texte({
			Text = if entree then espece.nom else t("inconnu"),
			TextColor3 = if entree then Ambiances.couleur(rareteDe(espece.id).couleur) else C.gris,
			TextSize = 14,
			Ajuste = true,
			Position = UDim2.fromOffset(6 + (i - 1) * 82, 132),
			Size = UDim2.fromOffset(84, 30),
			ZIndex = 23,
			Parent = bloc,
		})
	end
	-- Les lignes viennent de Bestiaire.lignesIndex : les six espèces qui complètent chaque zone,
	-- puis une ligne pour tout le reste (créatures en plus et secrètes). L'essai « bestiaire »
	-- vérifie que chaque espèce y figure une fois (relecture D86, important 8).
	local lignes = Bestiaire.lignesIndex()
	for ordre, entree in lignes.zones do
		local vues = 0
		for _, espece in entree.especes do
			if p.index[espece.id] then
				vues += 1
			end
		end
		local complet = #entree.especes
		local bloc = ligne(liste, 168, ordre)
		UI.texte({
			Text = t("index_zone", entree.zone.nom, vues, complet) .. (if vues == complet then "  ✔" else ""),
			TextColor3 = Ambiances.de(entree.zone.id).accent,
			TextSize = 24,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(12, 4),
			Size = UDim2.new(1, -24, 0, 30),
			ZIndex = 23,
			Parent = bloc,
		})
		for i, espece in entree.especes do
			carteIndex(bloc, espece, i)
		end
	end
	local secrets = ligne(liste, 168, #lignes.zones + 1)
	UI.texte({
		Text = t("index_secrets"),
		TextColor3 = C.jaune,
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(12, 4),
		Size = UDim2.new(1, -24, 0, 30),
		ZIndex = 23,
		Parent = secrets,
	})
	for rang, espece in lignes.aPart do
		carteIndex(secrets, espece, rang)
	end
end

function PANNEAUX.renaissance()
	local p = Etat.profil
	local _, contenu = UI.panneau("renaissance", t("renaissance_titre"), C.rose, 600, 430)
	local r = p.renaissances or 0
	local cout = Formules.coutRenaissance(r)
	UI.texte({
		Text = t("renaissance_texte"),
		TextSize = 24,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 70),
		ZIndex = 23,
		Parent = contenu,
	})
	UI.texte({
		Text = t(
			"renaissance_gain",
			tostring(Formules.multiplicateurRenaissance(r + 1)),
			string.format("%.2f", 1 + 0.18 * math.min(3, r + 1))
		),
		TextColor3 = C.jaune,
		TextSize = 28,
		Ajuste = true,
		Position = UDim2.fromOffset(0, 80),
		Size = UDim2.new(1, 0, 0, 36),
		ZIndex = 23,
		Parent = contenu,
	})
	local function jauge(y: number, texte: string, part: number)
		local fond = UI.cadre({
			BackgroundColor3 = C.sombre,
			Position = UDim2.fromOffset(20, y),
			Size = UDim2.new(1, -40, 0, 40),
			Rayon = 12,
			ZIndex = 23,
			Parent = contenu,
		})
		UI.cadre({
			BackgroundColor3 = if part >= 1 then C.vert else C.bleu,
			Size = UDim2.fromScale(math.clamp(part, 0.02, 1), 1),
			Rayon = 12,
			Trait = false,
			ZIndex = 23,
			Parent = fond,
		})
		UI.texte({
			Text = texte,
			TextSize = 20,
			Ajuste = true,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 24,
			Parent = fond,
		})
	end
	jauge(134, "$" .. abreger(p.argent) .. " / $" .. abreger(cout.argent), p.argent / cout.argent)
	jauge(
		184,
		t("distance", abreger(p.distanceCycle or 0)) .. " / " .. t("distance", abreger(cout.distance)),
		(p.distanceCycle or 0) / cout.distance
	)
	local pret = p.argent >= cout.argent and (p.distanceCycle or 0) >= cout.distance
	local bouton = UI.bouton({
		Text = if pret then t("renaissance_bouton") else t("renaissance_non"),
		BackgroundColor3 = C.rose,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.fromOffset(340, 84),
		TextSize = 32,
		ZIndex = 23,
		Parent = contenu,
		Action = function()
			if demander("renaitre") then
				UI.fermer()
				-- La renaissance est le plus grand moment du jeu : éclair blanc, onde, colonne, confettis.
				Effets.eclair(Color3.new(1, 1, 1), 0.95, 1.4)
				Effets.texte(t("renaissance_titre") .. "!", C.rose, Vector2.new(0.5, 0.38), 96, 2.2)
				Effets.secouer(3, 0.9)
				local personnage = game:GetService("Players").LocalPlayer.Character
				if personnage and personnage.PrimaryPart then
					local ici = personnage.PrimaryPart.Position - Vector3.new(0, 2.5, 0)
					Effets.onde(ici, C.rose, 60, 1)
					Effets.colonne(ici, C.rose, 14, 2.4)
					Effets.confettis(ici, 140)
					Effets.eclat(ici + Vector3.new(0, 4, 0), C.jaune, 80, 46, 1.8)
				end
			end
		end,
	})
	UI.activer(bouton, pret, C.rose)
end

local function nomLot(lot): string
	if lot.type == "argent" then
		return "$" .. abreger(lot.montant)
	elseif lot.type == "chance" then
		return "x2 Luck\n" .. lot.vols .. " throws"
	end
	return (if lot.taille then Catalogue.TAILLES[lot.taille].nom else Catalogue.MUTATIONS[lot.mutation or "aucune"].nom)
		.. "\nanimal"
end

function PANNEAUX.cadeaux()
	table.clear(rebours)
	local p = Etat.profil
	local _, contenu = UI.panneau("cadeaux", t("menu_cadeaux"), C.jaune, 700, 520)
	local jour = jourServeur()
	local reclamable = (p.quotidien.jour or -1) < jour
	-- Série en cours : elle repart de zéro si un jour a été manqué, et après le septième jour.
	local serie = if p.quotidien.jour == jour - 1 or p.quotidien.jour == jour then p.quotidien.serie else 0
	local faits = if reclamable then serie % 7 else serie
	local prochain = faits + 1
	UI.texte({
		Text = t("quotidien_titre"),
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, 0, 0, 32),
		ZIndex = 23,
		Parent = contenu,
	})
	for i, lot in Catalogue.QUOTIDIEN do
		local fait = i <= faits
		local case = UI.cadre({
			BackgroundColor3 = if i == prochain and reclamable then C.jaune elseif fait then C.vert else C.carte,
			Position = UDim2.fromOffset((i - 1) * 96, 38),
			Size = UDim2.fromOffset(90, 104),
			ZIndex = 23,
			Parent = contenu,
		})
		UI.texte({
			Text = t("quotidien_jour", i),
			TextSize = 16,
			Size = UDim2.new(1, 0, 0, 24),
			ZIndex = 24,
			Parent = case,
		})
		UI.texte({
			Text = nomLot(lot),
			TextSize = 17,
			TextWrapped = true,
			Position = UDim2.fromOffset(2, 26),
			Size = UDim2.new(1, -4, 1, -30),
			ZIndex = 24,
			Parent = case,
		})
	end
	local boutonJour = UI.bouton({
		Text = if reclamable then t("quotidien_reclamer") else t("quotidien_demain"),
		BackgroundColor3 = C.vert,
		Position = UDim2.fromOffset(0, 150),
		Size = UDim2.new(1, 0, 0, 72),
		TextSize = 28,
		ZIndex = 23,
		Parent = contenu,
		Action = function()
			demander("reclamerQuotidien")
		end,
	})
	UI.activer(boutonJour, reclamable, C.vert)

	UI.texte({
		Text = t("paliers_titre"),
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, 236),
		Size = UDim2.new(1, 0, 0, 32),
		ZIndex = 23,
		Parent = contenu,
	})
	local secondes = Etat.secondes()
	for i, lot in Catalogue.PALIERS_TEMPS do
		local pris = p.paliers and p.paliers[tostring(i)]
		local atteint = secondes >= lot.secondes
		local case = UI.cadre({
			BackgroundColor3 = C.carte,
			Position = UDim2.fromOffset((i - 1) * 168, 274),
			Size = UDim2.fromOffset(160, 150),
			ZIndex = 23,
			Parent = contenu,
		})
		UI.texte({
			Text = math.floor(lot.secondes / 60) .. " min",
			TextSize = 22,
			TextColor3 = C.jaune,
			Size = UDim2.new(1, 0, 0, 28),
			ZIndex = 24,
			Parent = case,
		})
		UI.texte({
			Text = nomLot(lot),
			TextSize = 18,
			TextWrapped = true,
			Position = UDim2.fromOffset(4, 28),
			Size = UDim2.new(1, -8, 0, 44),
			ZIndex = 24,
			Parent = case,
		})
		local reste = math.max(0, math.floor(lot.secondes - secondes))
		local bouton = UI.bouton({
			Text = if pris
				then t("reclame")
				elseif atteint then t("reclamer")
				else t("palier_dans", string.format("%d:%02d", math.floor(reste / 60), reste % 60)),
			BackgroundColor3 = C.vert,
			Position = UDim2.fromOffset(8, 76),
			Size = UDim2.new(1, -16, 0, 66),
			TextSize = 20,
			ZIndex = 24,
			Parent = case,
			Action = function()
				demander("reclamerPalier", i)
			end,
		})
		UI.activer(bouton, atteint and not pris, C.vert)
		if not pris and not atteint then
			table.insert(rebours, { bouton = bouton, secondes = lot.secondes })
		end
	end
end

function PANNEAUX.quetes()
	local p = Etat.profil
	local _, contenu = UI.panneau("quetes", t("quetes_titre"), C.rouge, 620, 400)
	local liste = UI.liste(contenu)
	for ordre, q in (p.quetes and p.quetes.liste) or {} do
		local modele = Catalogue.QUETE_PAR_ID[q.id]
		if modele then
			local carte = ligne(liste, 92, ordre)
			UI.texte({
				Text = modele.texte,
				TextSize = 22,
				TextXAlignment = Enum.TextXAlignment.Left,
				Ajuste = true,
				Position = UDim2.fromOffset(12, 6),
				Size = UDim2.new(1, -200, 0, 30),
				ZIndex = 23,
				Parent = carte,
			})
			local fond = UI.cadre({
				BackgroundColor3 = C.sombre,
				Position = UDim2.fromOffset(12, 46),
				Size = UDim2.new(1, -200, 0, 30),
				Rayon = 10,
				Trait = false,
				ZIndex = 23,
				Parent = carte,
			})
			UI.cadre({
				BackgroundColor3 = C.vert,
				Size = UDim2.fromScale(math.clamp(q.progres / modele.cible, 0.02, 1), 1),
				Rayon = 10,
				Trait = false,
				ZIndex = 23,
				Parent = fond,
			})
			UI.texte({
				Text = abreger(q.progres) .. " / " .. abreger(modele.cible),
				TextSize = 18,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 24,
				Parent = fond,
			})
			local fini = q.progres >= modele.cible
			local bouton = UI.bouton({
				Text = if q.reclamee then t("reclame") else "$" .. abreger(modele.recompense),
				BackgroundColor3 = C.vert,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.fromOffset(170, 76),
				TextSize = 24,
				ZIndex = 23,
				Parent = carte,
				Action = function()
					demander("reclamerQuete", q.id)
				end,
			})
			UI.activer(bouton, fini and not q.reclamee, C.vert)
		end
	end
end

function PANNEAUX.reglages()
	local p = Etat.profil
	local _, contenu = UI.panneau("reglages", t("reglages_titre"), C.carte, 560, 470)
	local function bascule(y: number, nom: string, cle: string)
		local actif = not p.reglages or p.reglages[cle] ~= false
		UI.texte({
			Text = nom,
			TextSize = 26,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(10, y),
			Size = UDim2.new(1, -200, 0, 72),
			ZIndex = 23,
			Parent = contenu,
		})
		UI.bouton({
			Text = if actif then "ON" else "OFF",
			BackgroundColor3 = if actif then C.vert else C.rouge,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, y),
			Size = UDim2.fromOffset(150, 72),
			TextSize = 28,
			ZIndex = 23,
			Parent = contenu,
			Action = function()
				demander("reglage", cle, not actif)
			end,
		})
	end
	bascule(0, t("reglage_musique"), "musique")
	bascule(82, t("reglage_sons"), "sons")
	-- Réglage gardé sur l'appareil seulement : moitié moins de particules.
	UI.bouton({
		Text = t("reglage_qualite") .. (if Effets.reduit then " : ON" else " : OFF"),
		BackgroundColor3 = if Effets.reduit then C.vert else C.carte,
		Position = UDim2.fromOffset(10, 292),
		Size = UDim2.new(1, -20, 0, 72),
		TextSize = 22,
		ZIndex = 23,
		Parent = contenu,
		Action = function()
			Effets.reduit = not Effets.reduit
			PANNEAUX.reglages()
		end,
	})
	UI.texte({
		Text = t("code_titre"),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(10, 172),
		Size = UDim2.new(1, 0, 0, 30),
		ZIndex = 23,
		Parent = contenu,
	})
	local saisie = UI.creer("TextBox", {
		Text = "",
		PlaceholderText = "CODE",
		Font = UI.POLICE,
		TextSize = 26,
		TextColor3 = C.blanc,
		BackgroundColor3 = C.sombre,
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Position = UDim2.fromOffset(10, 208),
		Size = UDim2.new(1, -190, 0, 72),
		ZIndex = 23,
		Parent = contenu,
	})
	UI.coin(saisie, 12)
	UI.bouton({
		Text = "OK",
		BackgroundColor3 = C.bleu,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 208),
		Size = UDim2.fromOffset(150, 72),
		TextSize = 28,
		ZIndex = 23,
		Parent = contenu,
		Action = function()
			local ok = Etat.action("utiliserCode", string.upper(string.gsub(saisie.Text, "%s", "")))
			UI.message(if ok then t("code_ok") else t("code_non"), if ok then C.vert else C.rouge, 2)
		end,
	})
end

-- Ce que montre un panneau, résumé en une chaîne. Un panneau ouvert n'est redessiné que
-- si elle change : sinon la liste perdait sa position de défilement et un clic pouvait
-- se perdre à chaque seconde d'entraînement (constat de l'essai Studio du 27/12/2026).
local function signature(nom: string): string
	local p = Etat.profil
	local argent = p.argent or 0
	local m = { nom }
	local function ajout(v: any)
		table.insert(m, tostring(v))
	end
	local function json(v: any)
		local ok, texte = pcall(HttpService.JSONEncode, HttpService, v or {})
		table.insert(m, if ok then texte else "?")
	end
	local placeSuivante = Catalogue.EMPLACEMENTS.prix((p.emplacements or 0) + 1)
	if nom == "avions" then
		ajout(p.avion)
		ajout(p.niveauSalle)
		ajout(p.emplacements)
		ajout(p.renaissances)
		for _, avion in ipairs(Catalogue.AVIONS) do
			ajout((if (p.avions or {})[avion.id] then "1" else "0") .. (if argent >= avion.prix then "a" else "n"))
		end
		local salle = Catalogue.SALLE[(p.niveauSalle or 0) + 1]
		ajout(salle ~= nil and argent >= salle.prix)
		ajout(placeSuivante ~= nil and argent >= placeSuivante)
	elseif nom == "animaux" then
		json(p.enclos)
		json(p.sac)
		ajout(p.emplacements)
		ajout(placeSuivante ~= nil and argent >= placeSuivante)
	elseif nom == "index" then
		json(p.index)
	elseif nom == "renaissance" then
		ajout(p.renaissances)
		ajout(math.floor(argent))
		ajout(math.floor(p.distanceCycle or 0))
	elseif nom == "cadeaux" then
		json(p.quotidien)
		json(p.paliers)
		ajout(jourServeur())
		for _, lot in Catalogue.PALIERS_TEMPS do
			ajout(Etat.secondes() >= lot.secondes)
		end
	elseif nom == "quetes" then
		json(p.quetes)
	elseif nom == "reglages" then
		json(p.reglages)
		json(p.codes)
		ajout(Effets.reduit)
	end
	return table.concat(m, "|")
end

local function rafraichirPanneau()
	local ouvert = UI.panneauOuvert()
	if not ouvert then
		derniereSignature = nil
		return
	end
	if not PANNEAUX[ouvert] or Etat.enVol then
		return
	end
	local s = signature(ouvert)
	if s ~= derniereSignature then
		derniereSignature = s
		PANNEAUX[ouvert]()
	end
	if ouvert == "cadeaux" then
		local secondes = Etat.secondes()
		for _, entree in rebours do
			if entree.bouton.Parent then
				local reste = math.max(0, math.floor(entree.secondes - secondes))
				entree.bouton.Text = t("palier_dans", string.format("%d:%02d", math.floor(reste / 60), reste % 60))
			end
		end
	end
end

function Interface.ouvrir(nom: string)
	if not Etat.profil or Etat.enVol then
		return
	end
	local panneau = PANNEAUX[nom]
	if panneau then
		if nom ~= "animaux" then
			selection = nil
		end
		panneau()
		derniereSignature = signature(nom)
	end
end

function Interface.demarrer()
	construireHUD(UI.racine())
	Etat.ecouter(function(genre, nom, a, b, c)
		if genre == "etat" then
			Sons.actifs = not Etat.profil.reglages or Etat.profil.reglages.sons ~= false
			Sons.musique(not Etat.profil.reglages or Etat.profil.reglages.musique ~= false)
			majHUD()
			rafraichirPanneau()
		elseif genre == "maj" then
			majHUD()
			rafraichirPanneau()
		elseif genre == "annonce" then
			if nom == "hors_ligne" then
				UI.message(t("hors_ligne", abreger(a)), C.vert, 6)
			elseif nom == "encaisse" then
				Sons.jouer("encaisse")
				Effets.texte("+$" .. abreger(a), C.vert, Vector2.new(0.5, 0.46), 50, 1)
				local camera = workspace.CurrentCamera
				Effets.pieces(Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y * 0.6), texteArgent, 12)
			elseif nom == "rare" then
				local espece = Catalogue.ESPECES[b]
				local mutation = Catalogue.MUTATIONS[c or "aucune"]
				if espece then
					UI.message(
						t(
							"annonce_rare",
							tostring(a),
							if mutation and c ~= "aucune" then mutation.nom else rareteDe(b).nom,
							espece.nom
						),
						Ambiances.couleur(rareteDe(b).couleur):Lerp(C.sombre, 0.45),
						5
					)
				end
			elseif nom == "evenement" or nom == "evenement_annonce" then
				-- Début, fin ou annonce d'un événement : Partage/Bandeau met la session à jour
				-- (identifiant inconnu ignoré, annonce du suivant préservée) et dit s'il y a du
				-- nouveau à signaler. Le bandeau est redessiné tout de suite, puis à l'échéance.
				local choix, nouveau = Bandeau.recevoir(Etat.session, nom, a, b, Etat.heureServeur())
				if nouveau and choix.genre == "evenement" then
					Sons.jouer("evenement")
					Effets.eclair(C.jaune, 0.3, 0.6)
					Effets.texte(t("evenement_" .. choix.id), C.jaune, Vector2.new(0.5, 0.3), 56, 2.4)
				elseif nouveau and choix.genre == "annonce" then
					Effets.texte(
						t("evenement_annonce", Catalogue.EVENEMENTS.parId[choix.id].nom, choix.reste),
						C.jaune,
						Vector2.new(0.5, 0.22),
						40,
						2.4
					)
				end
				rafraichirBandeauA(choix.reste)
				majHUD()
			end
		end
	end)
end

return Interface
