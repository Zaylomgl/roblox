-- Règles chiffrées du format « +1 / évolution » (ModuleScript ReplicatedStorage.Parcours_Regles).
-- Module PUR : le serveur, l'interface, la construction de la map et le simulateur
-- d'équilibrage (fabrique/lib/equilibrage.luau) utilisent tous CES formules. Changer un
-- nombre ici change donc le jeu ET la mesure de sa durée.
-- `REGLAGES` (nombre de zones, noms des formes) est écrit au-dessus par la Fabrique.

local R = {}

R.NB_ZONES = REGLAGES.zones
R.FORMES = REGLAGES.formes
R.PUISSANCE_MAX = 1e15 -- au-delà, un nombre Luau n'est plus exact à l'unité près

-- Une orbe rapporte trois fois plus d'une zone à la suivante, mais le passage coûte sept
-- fois plus : chaque zone dure plus longtemps que la précédente, et renaître devient
-- nécessaire. Valeurs choisies en comparant 48 réglages avec le simulateur.
local GAIN_PAR_ZONE = 3
local PREMIER_PASSAGE = 60
local COUT_PAR_ZONE = 7
R.VALEUR_GROSSE_ORBE = 5 -- une grosse orbe vaut cinq petites
R.PART_PASSIVE = 0.2 -- gain par seconde sans rien ramasser, en part d'une orbe

function R.valeurOrbe(zone)
	return GAIN_PAR_ZONE ^ (zone - 1)
end

-- Puissance à atteindre pour quitter `zone`. Celle de la dernière zone est le prix du trophée.
function R.coutPassage(zone)
	return math.floor(PREMIER_PASSAGE * COUT_PAR_ZONE ^ (zone - 1))
end

-- Formes : la 2e arrive au bout de quelques secondes, la dernière juste avant le trophée.
local SEUILS = { 0 }
do
	local premier, dernier = 10, R.coutPassage(R.NB_ZONES) * 0.5
	local nb = #R.FORMES
	for k = 2, nb do
		SEUILS[k] = math.floor(premier * (dernier / premier) ^ ((k - 2) / math.max(1, nb - 2)))
	end
end
R.SEUILS = SEUILS

function R.forme(puissance)
	local k = 1
	while SEUILS[k + 1] and puissance >= SEUILS[k + 1] do
		k += 1
	end
	return k
end

-- Taille du personnage (1 = normale).
function R.taille(forme)
	return 1 + 0.22 * (forme - 1)
end

-- Renaissance : on repart de zéro, avec un multiplicateur définitif (×2, ×3, ×4…).
function R.coutRenaissance(renaissances)
	return math.floor(3 * R.coutPassage(math.min(3, R.NB_ZONES)) * 3.2 ^ renaissances)
end

R.AMELIORATIONS = {
	puissance = { ordre = 1, icone = "⚡", max = 10, prix = 20, hausse = 1.5, pas = 0.25 },
	vitesse = { ordre = 2, icone = "👟", max = 8, prix = 15, hausse = 1.5, pas = 1.5 },
	aimant = { ordre = 3, icone = "🧲", max = 8, prix = 15, hausse = 1.5, pas = 1.25 },
}

-- Prix (en monnaie du noyau) pour passer du niveau `niveau` au suivant ; nil au maximum.
function R.prixAmelioration(cle, niveau)
	local a = R.AMELIORATIONS[cle]
	if not a or niveau >= a.max then
		return nil
	end
	return math.floor(a.prix * a.hausse ^ niveau)
end

function R.multiplicateur(renaissances, niveauPuissance)
	return (1 + renaissances) * (1 + R.AMELIORATIONS.puissance.pas * niveauPuissance)
end

function R.vitesse(forme, niveauVitesse)
	return 16 + 0.5 * (forme - 1) + R.AMELIORATIONS.vitesse.pas * niveauVitesse
end

-- Distance à laquelle les orbes sont attirées.
function R.rayon(forme, niveauAimant)
	return 4 + R.taille(forme) + R.AMELIORATIONS.aimant.pas * niveauAimant
end

-- Monnaie gagnée aux grands moments.
function R.gainForme(forme)
	return 4 * forme
end
function R.gainPassage(zone)
	return 8 * zone
end
R.GAIN_RENAISSANCE = 40
R.GAIN_TROPHEE = 150
R.GAIN_CRISTAL = 3

local SUFFIXES = { "K", "M", "B", "T", "Qa" }
function R.abreger(n)
	n = math.floor(n)
	if n < 1000 then
		return tostring(n)
	end
	local rang = 0
	while n >= 1000 and rang < #SUFFIXES do
		n /= 1000
		rang += 1
	end
	n = math.floor(n * 10) / 10 -- arrondi vers le bas : on n'affiche jamais plus que ce que le joueur a
	return (n % 1 == 0 and string.format("%d", n) or string.format("%.1f", n)) .. SUFFIXES[rang]
end

return R
