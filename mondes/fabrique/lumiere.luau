-- Lumière complète à partir de ce qui change d'une ambiance à l'autre.
return function(l)
	return {
		heure = l.heure,
		belle = l.belle or l.heure,
		latitude = l.latitude or 30,
		luminosite = l.luminosite or 2.8,
		ambiance = l.ambiance or { 66, 66, 68 },
		exterieur = l.exterieur or { 130, 130, 130 },
		atmosphere = {
			densite = l.densite or 0.32,
			decalage = 0.08,
			couleur = l.air,
			declin = l.declin,
			eblouissement = l.eblouissement or 0.4,
			brume = l.brume or 1.6,
		},
		nuages = { couverture = l.nuages or 0.45, densite = 0.45, couleur = l.nuage or { 255, 250, 244 } },
		etalonnage = {
			contraste = l.contraste or 0.09,
			saturation = l.saturation or 0.08,
			teinte = l.teinte or { 255, 252, 246 },
		},
	}
end
