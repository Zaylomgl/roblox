-- Essai hors Roblox de la règle d'affichage du guide : lune run avion-papier/essais/guide
local Guide = require("../src/Partage/Guide")

local echecs = 0
local controles = 0
local function attendre(nom: string, obtenu: any, voulu: any)
	controles += 1
	if obtenu ~= voulu then
		echecs += 1
		print("ÉCHEC " .. nom .. " : obtenu " .. tostring(obtenu) .. ", voulu " .. tostring(voulu))
	end
end

-- Les deux cas vus sur les captures du 27/12 : consigne des étapes 1 et 2 pendant le vol
attendre("étape 1 en vol", Guide.visible(1, "vol", true, false), false)
attendre("étape 2 en vol", Guide.visible(2, "vol", true, false), false)
attendre("étape 1 pendant l'envoi", Guide.visible(1, "envoi", true, false), false)
attendre("étape 2 pendant la jauge", Guide.visible(2, "jauge", true, false), false)
-- Le premier lancer garde ses consignes
attendre("étape 0 en vol", Guide.visible(0, "vol", true, false), true)
attendre("étape 0 pendant la jauge", Guide.visible(0, "jauge", true, false), true)
-- À pied, tout s'affiche
for etape = 0, 2 do
	attendre("étape " .. etape .. " au repos", Guide.visible(etape, "repos", true, false), true)
end
-- Jamais pendant l'éclosion, ni avec un panneau ouvert, ni sans consigne
for etape = 0, 3 do
	attendre("éclosion étape " .. etape, Guide.visible(etape, "eclosion", true, false), false)
	attendre("panneau étape " .. etape, Guide.visible(etape, "repos", true, true), false)
	attendre("sans consigne étape " .. etape, Guide.visible(etape, "repos", false, false), false)
end
-- Position et flèche
attendre("en bas pendant le vol", Guide.enBas("vol"), true)
attendre("en bas pendant l'envoi", Guide.enBas("envoi"), true)
attendre("au centre au repos", Guide.enBas("repos"), false)
attendre("au centre pendant la jauge", Guide.enBas("jauge"), false)
attendre("flèche au repos", Guide.fleche("repos"), true)
attendre("pas de flèche en vol", Guide.fleche("vol"), false)
attendre("pas de flèche pendant la jauge", Guide.fleche("jauge"), false)

if echecs > 0 then
	print(echecs .. " échec(s)")
	require("@lune/process").exit(1)
end
print("guide : " .. controles .. " contrôles réussis")
