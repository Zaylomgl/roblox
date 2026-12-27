# D82 — Ce qu’il faut corriger avant d’assembler le jeu

Révision e0948cd. E désigne ETUDE-MARCHE.md, C désigne CONCEPTION.md. Les numéros renvoient aux lignes. Les propositions B1 à B5 fixent les conventions utilisées dans D83, en attente de la réponse de Fable.

## Bloquant pour le contrat

1. **B1. Le vol doit appartenir au serveur** (C 28–31, 166–168, 184–187). Deux vols de même portée peuvent avoir des qualités différentes. Les deux nombres annoncés ne permettent ni de retrouver la qualité ni de distinguer deux retours. Je garde les champs annoncés et fais de la table renvoyée un ticket à usage unique, à conserver telle quelle côté serveur. Un seul ticket en cours par profil, données de départ figées, annulation par `annulerLancer(profil)`, aucun ticket sauvegardé. Le serveur fixe le départ, la cadence, la fin, le contexte et le hasard. Il doit contrôler la présence sur le terrain, le temps de vol et les passages plausibles. Borner la jauge et les anneaux limite le gain, sans prouver le geste. Prévoir une jauge chronométrée côté serveur et des points de passage vérifiables. Ne jamais accepter du réseau un ticket, une durée, des amis, un profil ou un résultat.
2. **B2. Le temps a trois sens** (C 78–84, 138, 183, 189, 195–198, 209). Huit heures à chaque appel hors ligne multiplieraient le plafond. Avancer une fois jusqu’à l’heure réelle avant toute action avec `contexte.horsLigne = true` au retour, sans bonus d’amis, puis en ligne avant chaque changement de revenu. Les durées de séance et d’entraînement viennent du serveur. Paliers remis à zéro à la migration, quêtes conservées par jour UTC, renouvelées par `quetesDuJour` à la connexion et au changement de jour avant toute action. Ajouter un champ de chance temporaire en nombre de vols. Fable déclenche les événements avec les identifiants `tailwind` et `lucky_skies`.
3. **B3. Le sac plein a deux issues** (C 31, 80, 151, 187, 192). Un retour doit pouvoir conclure même avec 30 + 40 créatures. Vente automatique du surplus de vol, refus `sac_plein` pour rangement et cadeau sans place, droit au cadeau intact. Uid entier unique, vente groupée limitée au sac avec filtre de rareté ou tout. Index par espèce avec mutations et géant, zone complète dès les six espèces locales, secrètes hors dénominateur. Le §6 n’a ni schéma d’index ni règle pour une secrète multizone.
4. **B4. La limite de la zone 8 doit porter sur la distance finale** (C 49–51, 74, 83, 103, 167). À 3 000 studs, le vent suffit à atteindre 4 500. Plafond de 4 499 avant trois renaissances, puis 6 400. Début inclus, fin exclue, dernière zone prolongée. Garder le record à vie et ajouter un record du cycle pour le coût de renaissance, sinon le même vol justifie plusieurs renaissances. Conserver salle, places et collections suivant C 34.
5. **B5. Perte de verrou** (C 123 et fichier source de sauvegarde, méthode `sauvegarder`, condition `if verrou and ...`). Après reprise puis libération par un deuxième serveur, l’ancien pourrait réécrire en l’absence de verrou. Exiger une session propriétaire active même après libération, sérialiser les écritures, renouveler avant expiration, raccorder la fermeture et le départ du joueur. Sur erreur de chargement, interdire de jouer avec un profil vierge.

## Important pour le choix du jeu

### Recalcul de la photo

Depuis `avion-papier/recherche`, j’ai lancé les commandes suivantes sur `2026-12-27T1901Z-all.json.gz`.

```sh
python3 -B analyse.py genres l2
python3 -B analyse2.py ages
python3 -B analyse2.py l2jeunes
python3 -B analyse2.py earning
python3 -B analyse3.py
```

| Passage | Résultat et correction |
|---|---|
| E 8–17 | 130 relevés, 26 classements, 1 631 fiches, 16 178 400 CCU. Sous-genre inconnu pour **351/1 631 = 21,52 %** des jeux. Les 16 % correspondent aux **2 614 272 CCU** concernés. Le script exclut les votes totaux ≤ 200, donc 31 fiches sans like retenu, dont 6 Tycoon. Publier les effectifs utiles. |
| E 22–40 | Les 11 lignes concordent. « Le moins concentré » est faux selon le critère annoncé. Action 10 %, Party 9 %, Obby 7 % contre Simulation 11 %. Les deux premiers RPG font 2 380 202 / 2 715 664 = 87,65 %. Cela décrit leur poids et ne chiffre aucune barrière à l’entrée. |
| E 44–57 | Les 12 lignes concordent. Sélection incomplète, notamment Turn-based RPG, 9 jeux et 1 277 237 CCU, et Simulation sans sous-genre, 49 jeux et 609 956 CCU. Tycoon 94,853 % et Tower Defense 94,932 % deviennent tous deux 95 % après arrondi. |
| E 61–72 | Les six lignes concordent pour des intervalles ouverts à droite. 6 313 197 / 16 178 400 = 39,02 % tous genres. Pour Tycoon seul, 704 659 / 1 655 880 = 42,56 %. Le test des doublons compare des noms de créateurs, âge < 180 et CCU ≥ 10 000. Plusieurs noms peuvent correspondre à un même studio. |
| E 76–95 | 215 et 245 jeux, médianes 20 et 36, comptes 26/23 et 27/24 reproduits. Les douze lignes concordent à la précision publiée, mais occupent les rangs **1–5, 7–8, 10, 12–13, 15, 19** des 70 Tycoon de moins de 200 jours. Build Your WaterPark (17 474, 75 %), Tame A CatBoy (15 171, 82 %) et Barber Empire (13 631, 77 %) sont écartés. Définir le filtre avant de comparer les votes. La colonne serveur est la capacité maxPlayers, aucune occupation observée. |
| E 107–114 | Mots et tranches de votes reproduits, milliers tronqués. Dans Top Rated sur deux appareils, **67** Simulation dont **40** de moins de 365 jours. 60 et 37 additionnent seulement Incremental et Tycoon, oubliant Vehicle Sim 3, Sandbox 3 et Physics Sim 1. Les 3/167 et 17/157 utilisent ≥ 20 000 et la dernière tranche commence à ≥ 92 %. |
| E 118–122 | Earning 126 et ses effectifs concordent. Snipe/Chop sont 14/22 sur ordinateur, **10/19** sur téléphone haut de gamme. Le script garde le premier rang rencontré. Revisited 129 donne **2 Tycoon** sur ces deux appareils. Les **9** viennent des cinq appareils du §2, où Earning donne aussi 17 au lieu de 11. Médianes Tycoon 6 225 (25 jeux) et **1 520,5** (12 jeux, tronquée). |
| E 126–148 | Tableau GameAnalytics et sources externes **à vérifier**. La photo ne contient ni sessions, ni rétention, ni dépenses. Accès web aux pages GameAnalytics, Discovery, Paid random items et fiches Roblox refusé (403). Historique tiers, annonces, chiffres financiers et dates à vérifier. |

Pour reproduire les écarts de périmètre, lancer ce complément dans le même dossier.

```sh
python3 -B - verification <<'PY'
exec(open('analyse.py').read())
for pred in (lambda g:g['l2']=='?', lambda g:g['l2']=='Tycoon' and g['age']<90):
    lot=[g for g in L if pred(g)]
    print(len(lot),sum(g['ccu'] for g in lot))
for sid in ('top-rated','top-revisited','top-earning'):
    ids=set()
    for r in d['releves']:
        if r['sortId']!=sid or r['appareil'] not in ('computer','high_end_phone'): continue
        for i,x in enumerate(r['jeux'],1):
            k=str(x['universeId'])
            ids.add(k)
            if G[k]['ccu'] in (130396,213533): print(sid,r['appareil'],i)
    for cle,val in [('l1','Simulation'),('l2','Tycoon')]:
        lot=[G[k] for k in ids if G[k][cle]==val]
        print(sid,val,len(lot),sum(g['age']<365 for g in lot))
for g in L:
    if 'paper plane' in g['nom'].lower(): print(g['id'],g['nom'],g['ccu'],g['votes'])
PY
```

### Conclusions à retirer ou à tester

- **I1. Survivants et rétention** (E 15–18, 70–71, 120–122, C 13–19). Les 613 jeux de moins de 90 jours et les 348 de 90 à 365 jours sont des cohortes différentes, sélectionnées entre autres pour leur nouveauté. La date de création peut précéder la sortie. Impossible d’en déduire « la plupart retombent », une probabilité de percée, un délai pour gagner de l’argent ou un effet de la renaissance. Suivre une cohorte fixe dès publication, conserver les sorties de classement comme inconnues, mesurer séparément J1/J7/J28 avec les données du jeu. Sans inventaire des échecs, limiter la conclusion à la visibilité actuelle.
- **I2. Autre choix défendable** (E 46–50, 76, analyse3.py). À effectif récent égal, Incremental Simulator donne 33/67 à 5 000 contre 30/67, 16/119 revisités contre 9/110 sur cinq appareils, 60 contre 53 dans Trending in Simulation. Chez les seuls moins de 180 jours, le nombre de revisités s’inverse (2 contre 5, intersection de sorts avec age < 180). Si on privilégie progression et volume récent, tester un entraînement incrémental avec lancer direct d’œuf. Aucun de ces écarts ne mesure le taux de succès à la création.
- **I3. Geste non démontré** (E 99–107, 156–162, C 24–31). La photo ne conserve aucune description. Deux titres « Steal » et plusieurs « Throw » ne démontrent ni douze gestes distincts ni douze jauges. « egg » dépend à 73 % de Chop (213 533/292 863), « animals » à 74 % de Snipe (130 396/177 111). « million » affiche 97 % dans analyse3.py. Les mots se recoupent et ne mesurent pas la préférence. PAPER PLANES! (univers 10113294071, Vehicle Sim, 48 CCU et 235 280 votes) existe déjà dans la photo. Son geste exact reste à vérifier. recherche_noms.py limite à 40 résultats et imprime cinq noms, sans archives de requêtes.
- **I4. Coût du pilotage** (C 21, 28–31, 49, 93). À 6 000 studs et 25 s par boucle il faut déjà 240 studs/s sans compter jauge, retour, boutique ni entraînement. Le pilotage facultatif impose quand même de regarder le trajet et ajoute deux directions au pouce. Comparer à durée et butin égaux le vol droit et le vol guidé, puis mesurer abandon avant éclosion, deuxième lancer à 180 s et anneaux par appareil. Si la durée domine, tester un retour accéléré. L’absence de concurrent identifié peut aussi signaler une faible demande.
- **I5. Objectifs incompatibles sans conventions** (C 80, 93–106, 150). Six places se remplissent en 150 s au plus avec un premier retour à 25 s, avant les 240 s demandées. Il faut acheter au moins quatre places avant saturation. À revenu initial nul, le temps théorique pour acheter est infini. Mesurer dès le premier revenu, séparer délai constaté et coût restant divisé par revenu, préciser priorités, entraînement, cadeaux, événements et hasard. Une cadence et une moyenne ne définissent pas une distribution. Tester plusieurs graines et publier les écarts, y compris les murs. La zone 4 et la renaissance dépassent même les 30 min du dernier palier.
- **I6. Seuil de 19 min** (E 134–144, C 19). Les tranches laissent un trou de 4 à 6 min. J1 baisse de 11,5 à 10,8 % après 24 min tandis que J7 monte. Des moyennes par jeu ne permettent pas d’inférer qu’un cadeau à 20 min fera revenir un joueur. Comparer des cohortes avec et sans palier, en suivant aussi les départs juste après le cadeau. Le premier vol simulé ignore chargement et tutoriel, à chronométrer dans Studio.

## Mineur

- **M1** (E 8, collecte.py 54–78). 19 h 01 est le début du relevé. Les cinq appareils et les lots de 50 sont lus successivement. Ne pas prêter une simultanéité à la seconde aux rangs et aux CCU.
- **M2** (E 114, C 17). Les dix « steal » sont des Simulation de moins de 120 jours. Steal An Egg a déjà 155 jours. Le contraste entre deux géants et trois autres titres ne contrôle ni âge ni audience. Garder le choix sans vol comme décision de conception.
- **M3** (C 55–68, 145, 158, 199). La dernière colonne comporte deux mythiques. Utiliser le champ rarete, les zones par id, les listes dans l’ordre du catalogue et un résumé détaché du profil. Les noms anglais des données devront être raccordés à Textes pour la traduction (C 22).
