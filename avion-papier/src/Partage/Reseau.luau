--[[
	Noms des canaux entre le serveur et les clients, et accès à ces canaux.

	Le serveur les crée une fois (Reseau.creer) ; le client les attend
	(Reseau.attendre). Un seul RemoteFunction « Action » porte toutes les
	demandes du joueur : le serveur n'accepte que les noms de sa liste.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reseau = {}

Reseau.DOSSIER = "Reseau"
Reseau.ACTION = "Action" -- RemoteFunction : client → serveur, rend (ok, resultat)
Reseau.ETAT = "Etat" -- RemoteEvent : serveur → client, profil complet après chaque changement
Reseau.MAJ = "Maj" -- RemoteEvent : serveur → client, petits nombres qui bougent chaque seconde
Reseau.ANNONCE = "Annonce" -- RemoteEvent : serveur → tous, événements du serveur et éclosions rares

function Reseau.creer()
	local dossier = Instance.new("Folder")
	dossier.Name = Reseau.DOSSIER
	local action = Instance.new("RemoteFunction")
	action.Name = Reseau.ACTION
	action.Parent = dossier
	for _, nom in { Reseau.ETAT, Reseau.MAJ, Reseau.ANNONCE } do
		local evenement = Instance.new("RemoteEvent")
		evenement.Name = nom
		evenement.Parent = dossier
	end
	dossier.Parent = ReplicatedStorage
	return dossier
end

function Reseau.attendre()
	local dossier = ReplicatedStorage:WaitForChild(Reseau.DOSSIER)
	return {
		action = dossier:WaitForChild(Reseau.ACTION) :: RemoteFunction,
		etat = dossier:WaitForChild(Reseau.ETAT) :: RemoteEvent,
		maj = dossier:WaitForChild(Reseau.MAJ) :: RemoteEvent,
		annonce = dossier:WaitForChild(Reseau.ANNONCE) :: RemoteEvent,
	}
end

return Reseau
