# Équilibrage de l’avion en papier

Depuis la racine du dépôt, avec Lune 0.11.1, régénérer ce fichier par la commande suivante.

```sh
lune run avion-papier/outils/simulation > avion-papier/outils/RAPPORT-EQUILIBRAGE.md
```

Le chronomètre part du profil neuf et s’arrête après trois heures. Le dernier cycle incomplet ne rapporte que son revenu de tirelire. Les heures sont au format hh:mm:ss. Le franchissement d’une zone compte même si l’atterrissage se fait plus loin. La renaissance devient possible dès que le portefeuille et la distance du cycle suffisent, avant de dépenser.

Les trois parties utilisent la graine 82 et un générateur de Park-Miller (48271). La qualité alterne de part et d’autre de la moyenne, à ±0,16 ou ±0,05 pour le rapide. Les fractions d’anneau sont reportées au vol suivant. Chaque cycle comprend cinq secondes de soufflerie puis le vol et le retour. Les événements durent une minute toutes les dix minutes, en alternant chance puis vent. Aucun ami, code, gain hors ligne ou achat payant.

Le joueur réclame le quotidien à la connexion, puis les quêtes terminées et paliers au retour. Il place les meilleurs animaux et vend le reste du sac. Il achète au départ et à chaque retour jusqu’à épuiser les offres abordables, en prenant le moins cher entre place, amélioration de soufflerie, avion plus performant et renaissance disponible. Un nouvel avion est immédiatement équipé. Les achats sont comptés même s’ils ont lieu à la même seconde.

| Joueur | Cycle | Qualité visée | Anneaux visés | Qualité observée | Anneaux observés |
|---|---:|---:|---:|---:|---:|
| Lent | 35 s | 0.60 | 10 % | 0.600 | 9.99 % |
| Moyen | 25 s | 0.80 | 30 % | 0.800 | 29.98 % |
| Rapide | 18 s | 0.95 | 60 % | 0.950 | 59.99 % |

## Jalons depuis la connexion

| Jalon | Cible du moyen | Lent | Moyen | Rapide | Moyen conforme |
|---|---|---:|---:|---:|---|
| Première créature | < 60 s | 00:00:35 | 00:00:25 | 00:00:18 | oui |
| Premier avion acheté | 2 à 4 min | 00:04:05 | 00:02:55 | 00:02:24 | oui |
| Zone 2 | 3 à 6 min | 00:05:50 | 00:04:35 | 00:03:36 | oui |
| Zone 3 | 12 à 20 min | 00:21:00 | 00:16:40 | 00:14:06 | oui |
| Zone 4 | 35 à 60 min | 01:00:40 | 00:43:20 | 00:38:24 | oui |
| Première renaissance possible | 90 à 150 min | 02:11:15 | 01:48:45 | 01:29:06 | oui |
| Zone 8 | ≥ 3 renaissances | 02:49:10 (3 renaissances) | 02:14:35 (3 renaissances) | 01:48:36 (3 renaissances) | oui |
| Premier enclos plein | 4 à 8 min | 00:05:50 | 00:04:10 | 00:03:00 | oui |

## Attente avant achat

| Joueur | Achats | Plus grand intervalle | Début et fin | Financement maximal | Achat et instant | Temps cumulé sans offre |
|---|---:|---:|---|---:|---|---:|
| Lent | 137 | 245 s | 02:07:10 – 02:11:15 | 217.1 s | stellaire à 02:07:10 | 175 s |
| Moyen | 245 | 200 s | 01:39:10 – 01:42:30 | 189.3 s | stellaire à 01:39:10 | 275 s |
| Rapide | 437 | 144 s | 01:26:42 – 01:29:06 | 134.6 s | salle à 01:26:42 | 468 s |

L’intervalle inclut le départ et le dernier trajet. Après chaque série d’achats, le financement mesure le solde manquant divisé par le revenu par seconde, sans anticiper de cadeau, vente ou amélioration. Ce délai décroît entre deux retours à revenu constant. Avant la première créature le revenu est nul et ce quotient est indéfini. Si le magasin est épuisé et la distance du cycle insuffisante, on chiffre la prochaine renaissance et on compte séparément le temps sans offre. Les attentes réelles incluent ces vols.

## Sensibilité du joueur moyen

Sur 1000 parties, **1000/1000** respectent simultanément les huit jalons et les deux mesures sous cinq minutes. Graines i × 104729, i de 1 à 1000. Les parties paires commencent les événements par le vent. Les quantiles prennent le rang supérieur des temps atteints, financement arrondi à la seconde supérieure.

| Mesure | Minimum | P10 | Médiane | P90 | Maximum | Dans la cible |
|---|---:|---:|---:|---:|---:|---:|
| Première créature | 00:00:25 | 00:00:25 | 00:00:25 | 00:00:25 | 00:00:25 | 1000/1000 |
| Premier avion acheté | 00:02:05 | 00:02:55 | 00:03:20 | 00:03:20 | 00:03:45 | 1000/1000 |
| Zone 2 | 00:03:20 | 00:04:35 | 00:05:00 | 00:05:00 | 00:05:25 | 1000/1000 |
| Zone 3 | 00:13:20 | 00:15:50 | 00:16:40 | 00:17:30 | 00:19:10 | 1000/1000 |
| Zone 4 | 00:40:00 | 00:45:50 | 00:50:00 | 00:53:20 | 00:58:20 | 1000/1000 |
| Première renaissance possible | 01:34:35 | 01:49:10 | 01:59:10 | 02:07:30 | 02:19:10 | 1000/1000 |
| Zone 8 | 01:58:45 | 02:14:35 | 02:26:15 | 02:35:50 | 02:48:20 | 1000/1000 |
| Premier enclos plein | 00:04:10 | 00:04:10 | 00:04:10 | 00:04:10 | 00:04:10 | 1000/1000 |
| Intervalle maximal | 00:02:30 | 00:02:55 | 00:03:20 | 00:03:45 | 00:04:10 | 1000/1000 |
| Financement maximal | 00:02:20 | 00:02:49 | 00:03:09 | 00:03:31 | 00:03:56 | 1000/1000 |

Les tailles, mutations, espèces et quêtes font varier le revenu dès le premier vol. Un tirage exceptionnel peut avancer plusieurs achats, et le vent peut faire franchir une frontière avant l’achat prévu. Ces trajectoires déterministes ne mesurent ni la rétention ni la probabilité de réussite d’un nouveau joueur.

## Collection à trois heures

| Joueur | Espèces sur 50 | Espèces géantes sur 50 | Couples espèce et mutation sur 200 | Zones complètes sur 8 |
|---|---:|---:|---:|---:|
| Lent | 37 | 4 | 55 | 1 |
| Moyen | 40 | 3 | 57 | 2 |
| Rapide | 45 | 3 | 65 | 6 |

Le comptage inclut les espèces vendues et la variante sans mutation. L’accès à la dernière zone et la complétion de l’index sont deux jalons distincts.

## Argent et revenu

Relevés au départ, au premier retour, au premier retour de chaque tranche de dix minutes, à chaque renaissance juste après la remise à zéro, et en fin de parcours. Le cumul conserve les gains déjà dépensés. La tirelire est encaissée à chaque retour.

### Lent

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:35 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:30 | relevé | 1307 | 202 | 66240 | journal | 5 | 11 | 0 |
| 00:20:25 | relevé | 13713 | 304 | 204297 | origami | 8 | 14 | 0 |
| 00:30:20 | relevé | 7477 | 564 | 478388 | origami | 14 | 18 | 0 |
| 00:40:15 | relevé | 29996 | 705 | 855519 | balsa | 18 | 20 | 0 |
| 00:50:10 | relevé | 30122 | 814 | 1309491 | balsa | 21 | 23 | 0 |
| 01:00:05 | relevé | 31234 | 939 | 1824571 | cerf_volant | 24 | 24 | 0 |
| 01:10:00 | relevé | 132735 | 1159 | 2455523 | cerf_volant | 27 | 25 | 0 |
| 01:20:30 | relevé | 82794 | 1556 | 3248969 | alu | 29 | 27 | 0 |
| 01:30:25 | relevé | 193856 | 1745 | 4222095 | alu | 32 | 28 | 0 |
| 01:40:20 | relevé | 218213 | 1887 | 5307565 | carbone | 34 | 29 | 0 |
| 01:50:15 | relevé | 57862 | 2064 | 6494425 | carbone | 37 | 30 | 0 |
| 02:00:10 | relevé | 51176 | 2314 | 7772244 | reacteur | 39 | 30 | 0 |
| 02:10:05 | relevé | 475762 | 2676 | 9267080 | reacteur | 41 | 30 | 0 |
| 02:18:15 | renaissance | 0 | 4551 | 10692882 | fleche | 42 | 30 | 1 |
| 02:20:00 | relevé | 96480 | 4551 | 11171062 | alu | 42 | 30 | 1 |
| 02:30:30 | relevé | 389278 | 4981 | 14128363 | stellaire | 44 | 30 | 1 |
| 02:35:45 | renaissance | 0 | 8051 | 15779129 | fleche | 44 | 30 | 2 |
| 02:40:25 | relevé | 634711 | 8172 | 18035540 | stellaire | 44 | 30 | 2 |
| 02:43:55 | renaissance | 0 | 11005 | 19807422 | fleche | 44 | 30 | 3 |
| 02:50:20 | relevé | 1833071 | 12048 | 24112193 | legende | 44 | 30 | 3 |
| 02:50:55 | renaissance | 0 | 15177 | 24534393 | fleche | 44 | 30 | 4 |
| 02:57:20 | renaissance | 0 | 19647 | 30480824 | fleche | 44 | 30 | 5 |
| 03:00:00 | fin | 280172 | 19647 | 33232696 | legende | 44 | 30 | 5 |

### Moyen

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:25 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:00 | relevé | 5361 | 222 | 83384 | journal | 5 | 12 | 0 |
| 00:20:00 | relevé | 12839 | 668 | 291932 | origami | 11 | 15 | 0 |
| 00:30:00 | relevé | 11622 | 984 | 776468 | balsa | 17 | 20 | 0 |
| 00:40:00 | relevé | 39289 | 1153 | 1410322 | balsa | 22 | 23 | 0 |
| 00:50:00 | relevé | 8628 | 1540 | 2183791 | cerf_volant | 26 | 25 | 0 |
| 01:00:00 | relevé | 174386 | 1743 | 3161934 | alu | 28 | 27 | 0 |
| 01:10:00 | relevé | 40735 | 2017 | 4320880 | alu | 32 | 29 | 0 |
| 01:20:00 | relevé | 251708 | 2385 | 5640828 | carbone | 34 | 30 | 0 |
| 01:30:00 | relevé | 349033 | 2744 | 7185596 | reacteur | 37 | 30 | 0 |
| 01:40:00 | relevé | 155554 | 3089 | 8946872 | reacteur | 41 | 30 | 0 |
| 01:48:45 | renaissance | 0 | 5306 | 10726353 | fleche | 42 | 30 | 1 |
| 01:50:00 | relevé | 16745 | 5306 | 11124798 | alu | 42 | 30 | 1 |
| 02:00:00 | relevé | 689460 | 5864 | 14462016 | stellaire | 44 | 30 | 1 |
| 02:03:20 | renaissance | 0 | 9024 | 15731364 | fleche | 44 | 30 | 2 |
| 02:10:00 | relevé | 1213589 | 9706 | 19416653 | legende | 44 | 30 | 2 |
| 02:10:50 | renaissance | 0 | 12288 | 19903462 | fleche | 44 | 30 | 3 |
| 02:16:40 | renaissance | 0 | 17764 | 24462414 | fleche | 44 | 30 | 4 |
| 02:20:00 | relevé | 1104310 | 18477 | 28038424 | legende | 44 | 30 | 4 |
| 02:22:05 | renaissance | 0 | 23189 | 30409480 | fleche | 44 | 30 | 5 |
| 02:27:05 | renaissance | 0 | 30255 | 37669377 | fleche | 44 | 30 | 6 |
| 02:30:00 | relevé | 2856648 | 31047 | 42997725 | legende | 44 | 30 | 6 |
| 02:31:40 | renaissance | 0 | 36982 | 46187225 | fleche | 44 | 30 | 7 |
| 02:35:50 | renaissance | 0 | 42425 | 55526705 | fleche | 44 | 30 | 8 |
| 02:40:00 | renaissance | 0 | 51387 | 66954820 | fleche | 44 | 30 | 9 |
| 02:40:00 | relevé | 0 | 51387 | 66954820 | fleche | 44 | 30 | 9 |
| 02:43:45 | renaissance | 0 | 60942 | 78970453 | fleche | 44 | 30 | 10 |
| 02:47:30 | renaissance | 0 | 66548 | 92714086 | fleche | 44 | 30 | 11 |
| 02:50:00 | relevé | 7514930 | 66548 | 102700716 | legende | 44 | 30 | 11 |
| 02:51:15 | renaissance | 0 | 73327 | 107722951 | fleche | 44 | 30 | 12 |
| 02:55:00 | renaissance | 0 | 83670 | 124586316 | fleche | 44 | 30 | 13 |
| 02:58:20 | renaissance | 0 | 89250 | 141327036 | fleche | 44 | 30 | 14 |
| 03:00:00 | fin | 6455660 | 89250 | 150254396 | legende | 44 | 30 | 14 |

### Rapide

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:18 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:12 | relevé | 11500 | 256 | 102799 | journal | 6 | 12 | 0 |
| 00:20:06 | relevé | 28678 | 771 | 393640 | origami | 12 | 17 | 0 |
| 00:30:00 | relevé | 20910 | 1092 | 977943 | balsa | 19 | 21 | 0 |
| 00:40:12 | relevé | 65412 | 1410 | 1747836 | cerf_volant | 23 | 24 | 0 |
| 00:50:06 | relevé | 6456 | 1995 | 2816117 | alu | 28 | 26 | 0 |
| 01:00:00 | relevé | 83758 | 2349 | 4111997 | alu | 32 | 28 | 0 |
| 01:10:12 | relevé | 20717 | 3066 | 5726285 | carbone | 35 | 30 | 0 |
| 01:20:06 | relevé | 451475 | 3900 | 7709231 | reacteur | 38 | 30 | 0 |
| 01:30:00 | relevé | 317728 | 4740 | 10305714 | stellaire | 42 | 30 | 0 |
| 01:31:12 | renaissance | 0 | 7476 | 10653276 | fleche | 42 | 30 | 1 |
| 01:40:12 | relevé | 509778 | 9845 | 15059257 | legende | 44 | 30 | 1 |
| 01:41:24 | renaissance | 0 | 13229 | 15773255 | fleche | 44 | 30 | 2 |
| 01:46:12 | renaissance | 0 | 20140 | 19929127 | fleche | 44 | 30 | 3 |
| 01:49:48 | renaissance | 0 | 27448 | 24461203 | fleche | 44 | 30 | 4 |
| 01:50:06 | relevé | 112414 | 27448 | 24955317 | alu | 44 | 30 | 4 |
| 01:53:24 | renaissance | 0 | 35354 | 30553728 | fleche | 44 | 30 | 5 |
| 01:56:42 | renaissance | 0 | 44074 | 37632958 | fleche | 44 | 30 | 6 |
| 02:00:00 | renaissance | 0 | 50315 | 46402746 | fleche | 44 | 30 | 7 |
| 02:00:00 | relevé | 0 | 50315 | 46402746 | fleche | 44 | 30 | 7 |
| 02:03:18 | renaissance | 0 | 58198 | 56422025 | fleche | 44 | 30 | 8 |
| 02:06:18 | renaissance | 0 | 70618 | 67284041 | fleche | 44 | 30 | 9 |
| 02:09:18 | renaissance | 0 | 77341 | 80021483 | fleche | 44 | 30 | 10 |
| 02:10:12 | relevé | 1706522 | 77989 | 84199705 | legende | 44 | 30 | 10 |
| 02:12:18 | renaissance | 0 | 85897 | 94079635 | fleche | 44 | 30 | 11 |
| 02:15:18 | renaissance | 0 | 94201 | 109606010 | fleche | 44 | 30 | 12 |
| 02:18:00 | renaissance | 0 | 104783 | 125092072 | fleche | 44 | 30 | 13 |
| 02:20:06 | relevé | 10791668 | 105999 | 138355440 | legende | 44 | 30 | 13 |
| 02:20:42 | renaissance | 0 | 113706 | 142184328 | fleche | 44 | 30 | 14 |
| 02:23:24 | renaissance | 0 | 124053 | 160704043 | fleche | 44 | 30 | 15 |
| 02:26:06 | renaissance | 0 | 134987 | 181102149 | fleche | 44 | 30 | 16 |
| 02:28:48 | renaissance | 0 | 145265 | 203115308 | fleche | 44 | 30 | 17 |
| 02:30:00 | relevé | 7990580 | 145265 | 213577588 | legende | 44 | 30 | 17 |
| 02:31:30 | renaissance | 0 | 158031 | 226939294 | fleche | 44 | 30 | 18 |
| 02:33:54 | renaissance | 0 | 165941 | 249702408 | fleche | 44 | 30 | 19 |
| 02:36:18 | renaissance | 0 | 191758 | 274193684 | fleche | 44 | 30 | 20 |
| 02:38:42 | renaissance | 0 | 203457 | 302122474 | fleche | 44 | 30 | 21 |
| 02:40:12 | relevé | 15843110 | 203457 | 320437284 | legende | 44 | 30 | 21 |
| 02:41:06 | renaissance | 0 | 212305 | 331427337 | fleche | 44 | 30 | 22 |
| 02:43:30 | renaissance | 0 | 225108 | 362100659 | fleche | 44 | 30 | 23 |
| 02:45:54 | renaissance | 0 | 234109 | 394523843 | fleche | 44 | 30 | 24 |
| 02:48:18 | renaissance | 0 | 250114 | 428310383 | fleche | 44 | 30 | 25 |
| 02:50:06 | relevé | 24546092 | 250114 | 455328175 | legende | 44 | 30 | 25 |
| 02:50:24 | renaissance | 0 | 259380 | 459831127 | fleche | 44 | 30 | 26 |
| 02:52:30 | renaissance | 0 | 272404 | 492716403 | fleche | 44 | 30 | 27 |
| 02:54:36 | renaissance | 0 | 281794 | 527046047 | fleche | 44 | 30 | 28 |
| 02:56:42 | renaissance | 0 | 291630 | 562589905 | fleche | 44 | 30 | 29 |
| 02:58:48 | renaissance | 0 | 307582 | 599738457 | fleche | 44 | 30 | 30 |
| 03:00:00 | fin | 19877204 | 313112 | 622087361 | legende | 44 | 30 | 30 |

## Limites à vérifier en jeu

Les quatre premières extensions repoussent le remplissage de six à dix créatures. Sans ces achats, le dixième retour n’est plus le premier enclos plein. Le premier vol exclut le chargement, le tutoriel et les hésitations. La cadence suppose que les trajets, l’éclosion, la vente et la boutique tiennent dans le cycle même à longue distance. Les chronométrer dans Studio avant de conclure sur la première minute ou les temps réels.
