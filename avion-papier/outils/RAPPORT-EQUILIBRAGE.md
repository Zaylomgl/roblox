# Équilibrage de l’avion en papier

Depuis la racine du dépôt, avec Lune 0.11.1, régénérer les mesures du scénario retenu avec la commande suivante. La comparaison D95 en fin de rapport consigne aussi les deux scénarios de référence.

```sh
lune run avion-papier/outils/simulation
```

Le chronomètre part du profil neuf et s’arrête après trois heures. Le dernier cycle incomplet ne rapporte que son revenu de tirelire. Les heures sont au format hh:mm:ss. Le franchissement d’une zone compte même si l’atterrissage se fait plus loin. La renaissance devient possible dès que le portefeuille et la distance du cycle suffisent, avant de dépenser.

Les trois parties utilisent la graine 82 et un générateur de Park-Miller (48271). La qualité alterne de part et d’autre de la moyenne, à ±0,16 ou ±0,05 pour le rapide. Les fractions d’anneau sont reportées au vol suivant. Chaque cycle comprend cinq secondes de soufflerie puis le vol et le retour. Les événements durent une minute et sont tirés toutes les dix minutes. Leur générateur indépendant part de la graine augmentée de 1. Le vol prend l’événement au départ et la tirelire compte les secondes couvertes par chaque fenêtre. Aucun ami, code, gain hors ligne ou achat payant.

Le joueur réclame le quotidien à la connexion, puis les quêtes terminées et paliers au retour. On compare le solde au prix de la septième place avant les achats. Le premier remplissage compte dès qu’il y a autant de créatures que de places effectivement ouvertes, avant l’achat suivant. Il place les meilleurs animaux et vend le reste du sac. Il achète au départ et à chaque retour jusqu’à épuiser les offres abordables, en prenant le moins cher entre place, amélioration de soufflerie, avion plus performant et renaissance disponible. Un nouvel avion est immédiatement équipé. Les achats sont comptés même s’ils ont lieu à la même seconde.

| Joueur | Cycle | Qualité visée | Anneaux visés | Qualité observée | Anneaux observés |
|---|---:|---:|---:|---:|---:|
| Lent | 35 s | 0.60 | 10 % | 0.600 | 9.99 % |
| Moyen | 25 s | 0.80 | 30 % | 0.800 | 29.98 % |
| Rapide | 18 s | 0.95 | 60 % | 0.950 | 60.00 % |

## Jalons depuis la connexion

| Jalon | Cible du moyen | Lent | Moyen | Rapide | Moyen conforme |
|---|---|---:|---:|---:|---|
| Première créature | < 60 s | 00:00:35 | 00:00:25 | 00:00:18 | oui |
| Premier avion acheté | 2 à 4 min | 00:04:05 | 00:02:55 | 00:02:24 | oui |
| Zone 2 | 3 à 6 min | 00:05:50 | 00:04:35 | 00:03:54 | oui |
| Zone 3 | 12 à 20 min | 00:21:00 | 00:17:30 | 00:14:42 | oui |
| Zone 4 | 35 à 60 min | 01:15:50 | 00:44:10 | 00:38:24 | oui |
| Première renaissance possible | 90 à 150 min | 02:22:20 | 01:46:15 | 01:27:18 | oui |
| Zone 8 | ≥ 3 renaissances | 02:49:10 (3 renaissances) | 02:16:15 (3 renaissances) | 01:47:06 (3 renaissances) | oui |
| Premier enclos plein | 2 à 4 min | 00:05:15 | 00:03:45 | 00:02:42 | oui |
| Première place supplémentaire achetable | avant le premier remplissage | 00:00:00 | 00:00:00 | 00:00:00 | oui |

## Attente avant achat

| Joueur | Achats | Plus grand intervalle | Début et fin | Financement maximal | Achat et instant | Temps cumulé sans offre |
|---|---:|---:|---|---:|---|---:|
| Lent | 137 | 245 s | 02:07:10 – 02:11:15 | 226.7 s | stellaire à 02:07:10 | 175 s |
| Moyen | 257 | 200 s | 01:42:55 – 01:46:15 | 183.3 s | salle à 01:42:55 | 275 s |
| Rapide | 413 | 162 s | 02:03:54 – 02:06:36 | 153.2 s | renaissance à 02:03:54 | 432 s |

L’intervalle inclut le départ et le dernier trajet. Après chaque série d’achats, le financement mesure le solde manquant divisé par le revenu par seconde, sans anticiper de cadeau, vente ou amélioration. Ce délai décroît entre deux retours à revenu constant. Avant la première créature le revenu est nul et ce quotient est indéfini. Si le magasin est épuisé et la distance du cycle insuffisante, on chiffre la prochaine renaissance et on compte séparément le temps sans offre. Les attentes réelles incluent ces vols.

## Sensibilité du joueur moyen

Sur 1000 parties, **1000/1000** respectent simultanément les neuf jalons et les deux mesures sous cinq minutes. Graines i × 104729, i de 1 à 1000. Les quantiles prennent le rang supérieur des temps atteints, financement arrondi à la seconde supérieure.

| Mesure | Minimum | P10 | Médiane | P90 | Maximum | Dans la cible |
|---|---:|---:|---:|---:|---:|---:|
| Première créature | 00:00:25 | 00:00:25 | 00:00:25 | 00:00:25 | 00:00:25 | 1000/1000 |
| Premier avion acheté | 00:02:05 | 00:02:55 | 00:03:20 | 00:03:45 | 00:03:45 | 1000/1000 |
| Zone 2 | 00:03:20 | 00:04:35 | 00:05:00 | 00:05:00 | 00:05:25 | 1000/1000 |
| Zone 3 | 00:13:20 | 00:15:50 | 00:17:30 | 00:18:20 | 00:19:10 | 1000/1000 |
| Zone 4 | 00:40:00 | 00:45:50 | 00:50:00 | 00:53:20 | 00:57:30 | 1000/1000 |
| Première renaissance possible | 01:36:15 | 01:48:20 | 01:58:20 | 02:07:05 | 02:17:55 | 1000/1000 |
| Zone 8 | 01:58:20 | 02:12:55 | 02:24:35 | 02:35:00 | 02:46:40 | 1000/1000 |
| Premier enclos plein | 00:03:45 | 00:03:45 | 00:03:45 | 00:03:45 | 00:03:45 | 1000/1000 |
| Première place supplémentaire achetable | 00:00:00 | 00:00:00 | 00:00:00 | 00:00:00 | 00:00:00 | 1000/1000 |
| Intervalle maximal | 00:02:30 | 00:02:55 | 00:03:20 | 00:03:45 | 00:04:10 | 1000/1000 |
| Financement maximal | 00:02:24 | 00:02:49 | 00:03:10 | 00:03:32 | 00:04:07 | 1000/1000 |

Renaissances à trois heures : P10 9, médiane 12, P90 17.

Les tailles, mutations, espèces et quêtes font varier le revenu dès le premier vol. Un tirage exceptionnel peut avancer plusieurs achats, et le vent peut faire franchir une frontière avant l’achat prévu. Ces trajectoires déterministes ne mesurent ni la rétention ni la probabilité de réussite d’un nouveau joueur.

## Collection à trois heures

| Joueur | Espèces sur 53 | Espèces géantes sur 53 | Couples espèce et finition sur 371 | Zones complètes sur 8 |
|---|---:|---:|---:|---:|
| Lent | 36 | 3 | 94 | 1 |
| Moyen | 42 | 3 | 119 | 3 |
| Rapide | 45 | 4 | 136 | 5 |

Le comptage inclut les espèces vendues et la variante sans mutation. L’accès à la dernière zone et la complétion de l’index sont deux jalons distincts.

## Argent et revenu

Relevés au départ, au premier retour, au premier retour de chaque tranche de dix minutes, à chaque renaissance juste après la remise à zéro, et en fin de parcours. Le cumul conserve les gains déjà dépensés. La tirelire est encaissée à chaque retour. La colonne Revenu/s et le délai de financement utilisent le revenu durable, hors événements.

### Lent

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:35 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:30 | relevé | 2597 | 186 | 64883 | journal | 4 | 11 | 0 |
| 00:20:25 | relevé | 2371 | 287 | 202005 | origami | 8 | 14 | 0 |
| 00:30:20 | relevé | 33105 | 567 | 475894 | origami | 14 | 17 | 0 |
| 00:40:15 | relevé | 17987 | 709 | 852560 | balsa | 18 | 20 | 0 |
| 00:50:10 | relevé | 18860 | 797 | 1307279 | balsa | 21 | 23 | 0 |
| 01:00:05 | relevé | 27992 | 954 | 1830379 | cerf_volant | 24 | 24 | 0 |
| 01:10:00 | relevé | 125072 | 1155 | 2456910 | cerf_volant | 27 | 25 | 0 |
| 01:20:30 | relevé | 63107 | 1427 | 3238332 | alu | 29 | 27 | 0 |
| 01:30:25 | relevé | 141304 | 1747 | 4178593 | alu | 32 | 28 | 0 |
| 01:40:20 | relevé | 178993 | 1904 | 5277395 | carbone | 34 | 29 | 0 |
| 01:50:15 | relevé | 40864 | 2072 | 6486477 | carbone | 37 | 30 | 0 |
| 02:00:10 | relevé | 45668 | 2354 | 7775786 | reacteur | 39 | 30 | 0 |
| 02:10:05 | relevé | 452796 | 2630 | 9253164 | reacteur | 41 | 30 | 0 |
| 02:20:00 | relevé | 289932 | 3016 | 10965303 | stellaire | 43 | 30 | 0 |
| 02:22:20 | renaissance | 0 | 4850 | 11402718 | fleche | 43 | 30 | 1 |
| 02:30:30 | relevé | 20684 | 5057 | 13791270 | stellaire | 44 | 30 | 1 |
| 02:36:55 | renaissance | 0 | 8521 | 15879645 | fleche | 44 | 30 | 2 |
| 02:40:25 | relevé | 169012 | 8553 | 17670357 | stellaire | 44 | 30 | 2 |
| 02:45:05 | renaissance | 0 | 12242 | 20139477 | fleche | 44 | 30 | 3 |
| 02:50:20 | relevé | 1448153 | 13269 | 24059330 | legende | 44 | 30 | 3 |
| 02:51:30 | renaissance | 0 | 16737 | 25005686 | fleche | 44 | 30 | 4 |
| 02:57:20 | renaissance | 0 | 21732 | 30989825 | fleche | 44 | 30 | 5 |
| 03:00:00 | fin | 572092 | 21732 | 34033617 | legende | 44 | 30 | 5 |

### Moyen

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:25 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:00 | relevé | 7951 | 226 | 81934 | journal | 5 | 11 | 0 |
| 00:20:00 | relevé | 16928 | 638 | 280065 | origami | 10 | 15 | 0 |
| 00:30:00 | relevé | 24395 | 957 | 743291 | origami | 17 | 20 | 0 |
| 00:40:00 | relevé | 87651 | 1161 | 1376070 | balsa | 21 | 23 | 0 |
| 00:50:00 | relevé | 104194 | 1556 | 2154202 | cerf_volant | 25 | 25 | 0 |
| 01:00:00 | relevé | 148244 | 1774 | 3144842 | alu | 28 | 27 | 0 |
| 01:10:00 | relevé | 240671 | 1983 | 4277960 | alu | 32 | 28 | 0 |
| 01:20:00 | relevé | 159943 | 2328 | 5558113 | carbone | 34 | 30 | 0 |
| 01:30:00 | relevé | 236176 | 2719 | 7081789 | reacteur | 37 | 30 | 0 |
| 01:40:00 | relevé | 30436 | 3077 | 8830804 | reacteur | 41 | 30 | 0 |
| 01:49:10 | renaissance | 0 | 5150 | 10673646 | fleche | 42 | 30 | 1 |
| 01:50:00 | relevé | 51055 | 5150 | 10931401 | cerf_volant | 42 | 30 | 1 |
| 02:00:00 | relevé | 394985 | 5607 | 14114834 | stellaire | 44 | 30 | 1 |
| 02:04:35 | renaissance | 0 | 8674 | 15771634 | fleche | 44 | 30 | 2 |
| 02:10:00 | relevé | 373834 | 8952 | 18617168 | legende | 44 | 30 | 2 |
| 02:12:30 | renaissance | 0 | 12131 | 20000679 | fleche | 44 | 30 | 3 |
| 02:18:20 | renaissance | 0 | 18861 | 24832002 | fleche | 44 | 30 | 4 |
| 02:20:00 | relevé | 265500 | 18861 | 26719202 | stellaire | 44 | 30 | 4 |
| 02:23:20 | renaissance | 0 | 28021 | 30711559 | fleche | 44 | 30 | 5 |
| 02:27:30 | renaissance | 0 | 36080 | 37963441 | fleche | 44 | 30 | 6 |
| 02:30:00 | relevé | 2985926 | 37275 | 43421067 | legende | 44 | 30 | 6 |
| 02:31:15 | renaissance | 0 | 44518 | 46264220 | fleche | 44 | 30 | 7 |
| 02:35:00 | renaissance | 0 | 50460 | 56345080 | fleche | 44 | 30 | 8 |
| 02:38:45 | renaissance | 0 | 57488 | 67918874 | fleche | 44 | 30 | 9 |
| 02:40:00 | relevé | 1841279 | 57583 | 72231853 | legende | 44 | 30 | 9 |
| 02:42:30 | renaissance | 0 | 68142 | 81104040 | fleche | 44 | 30 | 10 |
| 02:45:50 | renaissance | 0 | 74164 | 94748574 | fleche | 44 | 30 | 11 |
| 02:49:10 | renaissance | 0 | 80754 | 109654124 | fleche | 44 | 30 | 12 |
| 02:50:00 | relevé | 1566683 | 80754 | 113692507 | legende | 44 | 30 | 12 |
| 02:52:30 | renaissance | 0 | 88894 | 126013997 | fleche | 44 | 30 | 13 |
| 02:55:50 | renaissance | 0 | 100934 | 144326575 | fleche | 44 | 30 | 14 |
| 02:59:10 | renaissance | 0 | 107249 | 164520265 | fleche | 44 | 30 | 15 |
| 03:00:00 | fin | 2891785 | 107249 | 169883750 | legende | 44 | 30 | 15 |

### Rapide

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:18 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:12 | relevé | 12783 | 261 | 99856 | journal | 5 | 12 | 0 |
| 00:20:06 | relevé | 12337 | 745 | 386349 | origami | 12 | 17 | 0 |
| 00:30:00 | relevé | 7277 | 1110 | 973360 | balsa | 19 | 21 | 0 |
| 00:40:12 | relevé | 101966 | 1515 | 1793440 | cerf_volant | 23 | 24 | 0 |
| 00:50:06 | relevé | 110858 | 2103 | 2929569 | alu | 28 | 26 | 0 |
| 01:00:00 | relevé | 251722 | 2446 | 4289011 | alu | 32 | 28 | 0 |
| 01:10:12 | relevé | 278941 | 3201 | 5993559 | carbone | 35 | 30 | 0 |
| 01:20:06 | relevé | 373686 | 4191 | 8103804 | reacteur | 39 | 30 | 0 |
| 01:29:24 | renaissance | 0 | 7547 | 10698934 | fleche | 42 | 30 | 1 |
| 01:30:00 | relevé | 65205 | 7547 | 10970839 | cerf_volant | 42 | 30 | 1 |
| 01:39:36 | renaissance | 0 | 12982 | 15779432 | fleche | 44 | 30 | 2 |
| 01:40:12 | relevé | 124859 | 12982 | 16285991 | alu | 44 | 30 | 2 |
| 01:44:24 | renaissance | 0 | 19147 | 19957306 | fleche | 44 | 30 | 3 |
| 01:48:18 | renaissance | 0 | 25273 | 24569470 | fleche | 44 | 30 | 4 |
| 01:50:06 | relevé | 260494 | 25273 | 27301664 | legende | 44 | 30 | 4 |
| 01:52:12 | renaissance | 0 | 31764 | 30595658 | fleche | 44 | 30 | 5 |
| 01:55:48 | renaissance | 0 | 37402 | 37518551 | fleche | 44 | 30 | 6 |
| 01:59:24 | renaissance | 0 | 43735 | 45726550 | fleche | 44 | 30 | 7 |
| 02:00:00 | relevé | 533215 | 43735 | 47301465 | reacteur | 44 | 30 | 7 |
| 02:03:00 | renaissance | 0 | 50523 | 55232282 | fleche | 44 | 30 | 8 |
| 02:06:36 | renaissance | 0 | 63015 | 66663749 | fleche | 44 | 30 | 9 |
| 02:09:54 | renaissance | 0 | 69731 | 79174494 | fleche | 44 | 30 | 10 |
| 02:10:12 | relevé | 213586 | 69731 | 80429780 | reacteur | 44 | 30 | 10 |
| 02:13:12 | renaissance | 0 | 77082 | 93111466 | fleche | 44 | 30 | 11 |
| 02:16:30 | renaissance | 0 | 86006 | 108542196 | fleche | 44 | 30 | 12 |
| 02:19:30 | renaissance | 0 | 94704 | 124265464 | fleche | 44 | 30 | 13 |
| 02:20:06 | relevé | 938279 | 94704 | 127675443 | legende | 44 | 30 | 13 |
| 02:22:30 | renaissance | 0 | 103154 | 141471993 | fleche | 44 | 30 | 14 |
| 02:25:30 | renaissance | 0 | 113813 | 160329285 | fleche | 44 | 30 | 15 |
| 02:28:30 | renaissance | 0 | 123295 | 180913627 | fleche | 44 | 30 | 16 |
| 02:30:00 | relevé | 8631074 | 123431 | 192016401 | legende | 44 | 30 | 16 |
| 02:31:12 | renaissance | 0 | 135112 | 201089828 | fleche | 44 | 30 | 17 |
| 02:33:54 | renaissance | 0 | 142225 | 222985412 | fleche | 44 | 30 | 18 |
| 02:36:36 | renaissance | 0 | 165679 | 246850270 | fleche | 44 | 30 | 19 |
| 02:39:00 | renaissance | 0 | 174098 | 270770980 | fleche | 44 | 30 | 20 |
| 02:40:12 | relevé | 10066151 | 174098 | 283308831 | legende | 44 | 30 | 20 |
| 02:41:24 | renaissance | 0 | 182014 | 295848162 | fleche | 44 | 30 | 21 |
| 02:43:48 | renaissance | 0 | 193487 | 322211332 | fleche | 44 | 30 | 22 |
| 02:46:12 | renaissance | 0 | 201555 | 350080800 | fleche | 44 | 30 | 23 |
| 02:48:36 | renaissance | 0 | 216913 | 379299449 | fleche | 44 | 30 | 24 |
| 02:50:06 | relevé | 17054599 | 216913 | 398825748 | legende | 44 | 30 | 24 |
| 02:51:00 | renaissance | 0 | 225260 | 410542110 | fleche | 44 | 30 | 25 |
| 02:53:24 | renaissance | 0 | 237150 | 443344290 | fleche | 44 | 30 | 26 |
| 02:55:48 | renaissance | 0 | 245858 | 477508669 | fleche | 44 | 30 | 27 |
| 02:58:12 | renaissance | 0 | 258890 | 513094868 | fleche | 44 | 30 | 28 |
| 03:00:00 | fin | 25698573 | 264560 | 541265141 | legende | 44 | 30 | 28 |

## Limites à vérifier en jeu

Le quotidien de 200 permet de payer la septième place dès la connexion. Les trois premières extensions portent la capacité à neuf avant le premier remplissage du joueur moyen. À 25 s par vol, cela donne 225 s contre 150 s sans extension. La dixième place coûte 8 100 et vient après deux avions et une amélioration de soufflerie. Le premier vol exclut le chargement, le tutoriel et les hésitations. La cadence suppose que les trajets, l’éclosion, la vente et la boutique tiennent dans le cycle même à longue distance. Les chronométrer dans Studio avant de conclure sur la première minute ou les temps réels.

## Comparaison D95

Le scénario **Avant** a été recalculé au commit `ec35ed55138ffc20aedcfcabd1593d541bde0d36` avec son simulateur et son alternance entre les deux événements d’origine. Les deux scénarios D95 utilisent les mêmes profils, graines et calendriers pondérés. Pour reproduire la troisième colonne de résultats, relancer le simulateur D95 dans une copie avec le poids des deux dragons à 100 et leurs revenus à 600 et 900 pièces/s.

| Mesure | Avant D95 | D95, paramètres Mythic actuels | D95, ajustements Mythic testés |
|---|---:|---:|---:|
| Joueur moyen, parties dans toutes les cibles | 1 000/1 000 | 1 000/1 000 | 1 000/1 000 |
| Premier avion, médiane | 00:03:20 | 00:03:20 | 00:03:20 |
| Zone 4, médiane | 00:50:50 | 00:50:00 | 00:50:00 |
| Première renaissance possible, médiane | 01:59:10 | 01:58:20 | 01:58:20 |
| Zone 8, médiane | 02:26:40 | 02:24:35 | 02:24:35 |
| Intervalle maximal sans achat, P90 | 00:03:45 | 00:03:45 | 00:03:45 |
| Délai de financement maximal, médiane | 00:03:09 | 00:03:10 | 00:03:11 |
| Délai de financement maximal, P90 | 00:03:31 | 00:03:32 | 00:03:32 |
| Renaissances à 3 h, joueur moyen, P10 / médiane / P90 | — | 9 / 12 / 17 | 8 / 12 / 16 |
| Zone 8, lent, graine 82 | 02:41:00 | 02:49:10 | 02:50:20 |
| Zone 8, rapide, graine 82 | 01:48:54 | 01:47:06 | 01:47:24 |
| Renaissances à 3 h, lent / moyen / rapide, graine 82 | 6 / 15 / 29 | 5 / 15 / 28 | 5 / 15 / 26 |
| Couples espèce et finition à 3 h, moyen, graine 82 | 59/200 | 119/371 | 119/371 |

**Décision Mythic.** Les ajustements repoussent l’accès à Starfall de 1 min 10 s dans le parcours lent et de 18 s dans le rapide. Le parcours rapide termine avec deux renaissances de moins. Sur les 1 000 parcours moyens, les P10 et P90 du nombre de renaissances reculent chacune d’une unité. Le poids reste à 500 pour les deux dragons, avec 360 pièces/s pour Storm Dragon et 540 pour Celestial Dragon.

**Finitions.** Hors événement, le multiplicateur moyen des finitions passe de 1,0405 à 1,0585, soit +1,73 %. Le multiplicateur moyen des tailles vaut toujours 1,0275 et le produit des deux moyennes passe de 1,0691 à 1,0876. Les événements de revenu représentent un bonus théorique moyen de 1,225 % à revenu constant et à présence continue, avant arrondi à la pièce.
