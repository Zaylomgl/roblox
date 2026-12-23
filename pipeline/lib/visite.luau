--[[
	Visite de l'interface d'un monde dans le moteur simulé : ouvre chaque fenêtre l'une après
	l'autre et appelle `vue(titre)`. Sert au contrôle de mise en page et aux dessins d'écran.
]]

return function(m, game, joueur, vue)
	local gui = joueur.PlayerGui
	local O = m:requerir(game:GetService("ReplicatedStorage").MondeEcran.Outils, joueur).pour(joueur)
	local versJoueur
	for _, d in game:GetService("ReplicatedStorage"):GetDescendants() do
		if d.Name == "VersJoueur" then
			versJoueur = d
		end
	end
	local function recevoir(message)
		m:signal(versJoueur, "OnClientEvent"):FirePour(joueur, message)
		m:avancer(0.2)
	end
	local function ranger()
		O.fermerAutres(nil)
		for _, f in gui.FenetresNoyau:GetChildren() do
			if f:IsA("Frame") then
				f.Visible = false
			end
		end
		m:avancer(0.2)
	end

	vue("jeu")
	-- tout ce qui peut s'afficher en jouant, en même temps
	local boutons = gui.Monde
	for _, e in { gui.Bord.Haut.Bandeau, gui.Bord.Haut.Chrono, gui.Bord.Haut.Souffle, boutons.Action } do
		e.Visible = true
	end
	gui.Bord.Haut.Bandeau.Text = "  Pluie d'étoiles : ramasse les éclats tombés du ciel !  58 s  "
	gui.Bord.Haut.Chrono.Text = "12.4  🥇 45 s"
	boutons.Action.Text = "🎣 Lancer"
	local serrees = gui.Bord.Gauche
	serrees.EnCours.Visible, serrees.EnCours.Service.Visible = true, true
	serrees.EnCours.Service.Text = "🤝 Apporte le panier de champignons à la gardienne du phare"
	recevoir({ type = "note", fr = "✅ Étape 3/5 réussie +120", en = "✅ Step 3/5 done +120", genre = "bien" })
	recevoir({
		type = "note",
		fr = "📜 Mission finie : Découvre trois lieux. Ouvre ton carnet !",
		en = "📜 Mission done: Discover three places. Open your journal!",
		genre = "rare",
	})
	vue("jeu chargé")
	for _, e in { gui.Bord.Haut.Bandeau, gui.Bord.Haut.Chrono, gui.Bord.Haut.Souffle, boutons.Action } do
		e.Visible = false
	end
	boutons.Ferrage.Visible = true
	m:avancer(5)
	vue("ferrage")
	boutons.Ferrage.Visible = false

	recevoir({
		type = "dialogue",
		nom = "Capitaine Aldéric",
		roleFr = "gardien du phare",
		roleEn = "lighthouse keeper",
		fr = "Quand la brume tombe, on n'entend plus que les vagues. J'ai perdu ma lanterne près des ruines, l'autre soir.",
		en = "When the fog rolls in, all you hear is the waves. I lost my lantern near the ruins the other night.",
		offreFr = "Tu veux bien la rapporter ?",
		offreEn = "Would you bring it back?",
	})
	vue("dialogue")
	gui.Aventure.Dialogue.Visible = false

	for _, tuile in { "menu", "missions", "histoire", "jeu", "succes", "cuisine", "ensemble", "reglages", "aide" } do
		O.ouvrirCarnet(tuile)
		m:avancer(0.2)
		vue("carnet " .. tuile)
	end
	ranger()
	m:cliquer(gui.Monde.Boutons.Ameliorer)
	m:avancer(0.2)
	vue("améliorations")
	ranger()
	m:cliquer(gui.Monde.Boutons.Carte)
	m:avancer(1)
	vue("carte")
	ranger()
	gui.Ensemble.Code.Visible = true
	vue("code cadeau")
	ranger()
	gui.Merveilles.Chapitre.Titre.Text = "Chapitre 2 · Le chant des pierres"
	gui.Merveilles.Chapitre.Recit.Text = string.rep("Le vent porte encore leur voix jusqu'au village. ", 5)
	gui.Merveilles.Chapitre.Visible = true
	vue("chapitre")
	ranger()
	recevoir({
		type = "retour",
		nom = "Aventurier_du_38",
		lignes = {
			{
				fr = "😴 Bien reposé : gains doublés pendant 30 min",
				en = "😴 Well rested: double earnings for 30 min",
			},
			{
				fr = "✨ Week-end doré : gains +25 % pour tous",
				en = "✨ Golden weekend: +25% earnings for everyone",
			},
			{ fr = "🌟 5 nouveaux éclats du jour sont apparus", en = "🌟 5 new daily shards have appeared" },
			{
				fr = "📜 De nouvelles missions du jour t'attendent",
				en = "📜 New daily missions are waiting",
			},
			{
				fr = "👉 Suis le sentier : 3/10 lieux découverts",
				en = "👉 Follow the trail: 3/10 places found",
			},
		},
	})
	vue("bon retour")
	ranger()
	for _, b in gui.InterfaceNoyau.Barre:GetChildren() do
		if b:IsA("TextButton") then
			m:cliquer(b)
			vue("fenêtre " .. b.Text)
			ranger()
		end
	end
	m:cliquer(gui.Monde.Boutons.Photo)
	m:avancer(0.2)
	vue("photo")
	m:cliquer(gui.Photo.Barre.Quitter)
end
