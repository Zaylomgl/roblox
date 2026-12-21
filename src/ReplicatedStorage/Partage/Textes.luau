--[[
	Textes de l'interface du noyau, en français et en anglais.

	`Textes.pour(joueur)` renvoie les textes dans la langue du compte Roblox
	(Player.LocaleId) : français pour un compte en français, anglais sinon — les titres des
	jeux sont en anglais, la plupart des joueurs ne liront pas le français.
	Les %d / %s sont remplis avec string.format.
]]

local Textes = {}

Textes.LANGUES = {
	fr = {
		langue = "fr",
		cadeauTitre = "🎁 Récompense du jour",
		jour = "J%d",
		reclamer = "Réclamer",
		serieDisponible = "Série : jour %d — reviens chaque jour pour gagner plus !",
		serieEnCours = "Série : %d jour(s) d'affilée 🔥",
		prochaine = "Prochaine dans %s",
		recu = "+%d %s ! Série : %d 🔥",
		boutiqueTitre = "🛒 Boutique",
		voir = "Voir",
		possede = "Possédé ✓",
		boutiqueVide = "La boutique ouvre bientôt !",
	},
	en = {
		langue = "en",
		cadeauTitre = "🎁 Daily reward",
		jour = "D%d",
		reclamer = "Claim",
		serieDisponible = "Streak: day %d — come back every day to earn more!",
		serieEnCours = "Streak: %d day(s) in a row 🔥",
		prochaine = "Next in %s",
		recu = "+%d %s! Streak: %d 🔥",
		boutiqueTitre = "🛒 Shop",
		voir = "View",
		possede = "Owned ✓",
		boutiqueVide = "The shop opens soon!",
	},
}

function Textes.langue(joueur: Player): string
	local ok, code = pcall(function()
		return joueur.LocaleId
	end)
	return if ok and type(code) == "string" and string.sub(string.lower(code), 1, 2) == "fr" then "fr" else "en"
end

function Textes.pour(joueur: Player)
	return Textes.LANGUES[Textes.langue(joueur)]
end

-- Champ d'un objet de Configuration dans la langue voulue : `nomEn` à la place de `nom`
-- en anglais, s'il existe.
function Textes.champ(objet: { [string]: any }, cle: string, langue: string): string
	return if langue == "en" and objet[cle .. "En"] then objet[cle .. "En"] else objet[cle]
end

return Textes
