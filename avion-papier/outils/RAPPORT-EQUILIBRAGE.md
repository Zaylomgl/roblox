# Équilibrage de l’avion en papier

Depuis la racine du dépôt, avec Lune 0.11.1, régénérer ce fichier par la commande suivante.

```sh
lune run avion-papier/outils/simulation > avion-papier/outils/RAPPORT-EQUILIBRAGE.md
```

Le chronomètre part du profil neuf et s’arrête après trois heures. Le dernier cycle incomplet ne rapporte que son revenu de tirelire. Les heures sont au format hh:mm:ss. Le franchissement d’une zone compte même si l’atterrissage se fait plus loin. La renaissance devient possible dès que le portefeuille et la distance du cycle suffisent, avant de dépenser.

Les trois parties utilisent la graine 82 et un générateur de Park-Miller (48271). La qualité alterne de part et d’autre de la moyenne, à ±0,16 ou ±0,05 pour le rapide. Les fractions d’anneau sont reportées au vol suivant. Chaque cycle comprend cinq secondes de soufflerie puis le vol et le retour. Les événements durent une minute toutes les dix minutes, en alternant chance puis vent. Aucun ami, code, gain hors ligne ou achat payant.

Le joueur réclame le quotidien à la connexion, puis les quêtes terminées et paliers au retour. On compare le solde au prix de la septième place avant les achats. Le premier remplissage compte dès qu’il y a autant de créatures que de places effectivement ouvertes, avant l’achat suivant. Il place les meilleurs animaux et vend le reste du sac. Il achète au départ et à chaque retour jusqu’à épuiser les offres abordables, en prenant le moins cher entre place, amélioration de soufflerie, avion plus performant et renaissance disponible. Un nouvel avion est immédiatement équipé. Les achats sont comptés même s’ils ont lieu à la même seconde.

| Joueur | Cycle | Qualité visée | Anneaux visés | Qualité observée | Anneaux observés |
|---|---:|---:|---:|---:|---:|
| Lent | 35 s | 0.60 | 10 % | 0.600 | 10.00 % |
| Moyen | 25 s | 0.80 | 30 % | 0.800 | 29.99 % |
| Rapide | 18 s | 0.95 | 60 % | 0.950 | 59.99 % |

## Jalons depuis la connexion

| Jalon | Cible du moyen | Lent | Moyen | Rapide | Moyen conforme |
|---|---|---:|---:|---:|---|
| Première créature | < 60 s | 00:00:35 | 00:00:25 | 00:00:18 | oui |
| Premier avion acheté | 2 à 4 min | 00:04:05 | 00:02:55 | 00:02:24 | oui |
| Zone 2 | 3 à 6 min | 00:05:50 | 00:04:35 | 00:03:54 | oui |
| Zone 3 | 12 à 20 min | 00:21:00 | 00:17:30 | 00:14:42 | oui |
| Zone 4 | 35 à 60 min | 01:00:40 | 00:44:10 | 00:39:00 | oui |
| Première renaissance possible | 90 à 150 min | 02:09:30 | 01:50:25 | 01:27:18 | oui |
| Zone 8 | ≥ 3 renaissances | 02:41:00 (3 renaissances) | 02:16:15 (3 renaissances) | 01:48:54 (3 renaissances) | oui |
| Premier enclos plein | 2 à 4 min | 00:05:15 | 00:03:45 | 00:02:42 | oui |
| Première place supplémentaire achetable | avant le premier remplissage | 00:00:00 | 00:00:00 | 00:00:00 | oui |

## Attente avant achat

| Joueur | Achats | Plus grand intervalle | Début et fin | Financement maximal | Achat et instant | Temps cumulé sans offre |
|---|---:|---:|---|---:|---|---:|
| Lent | 149 | 210 s | 01:55:30 – 01:59:00 | 215.9 s | renaissance à 02:56:45 | 245 s |
| Moyen | 257 | 200 s | 01:47:05 – 01:50:25 | 183.1 s | renaissance à 01:47:05 | 300 s |
| Rapide | 425 | 144 s | 01:24:54 – 01:27:18 | 136.3 s | renaissance à 02:29:42 | 450 s |

L’intervalle inclut le départ et le dernier trajet. Après chaque série d’achats, le financement mesure le solde manquant divisé par le revenu par seconde, sans anticiper de cadeau, vente ou amélioration. Ce délai décroît entre deux retours à revenu constant. Avant la première créature le revenu est nul et ce quotient est indéfini. Si le magasin est épuisé et la distance du cycle insuffisante, on chiffre la prochaine renaissance et on compte séparément le temps sans offre. Les attentes réelles incluent ces vols.

## Sensibilité du joueur moyen

Sur 1000 parties, **1000/1000** respectent simultanément les neuf jalons et les deux mesures sous cinq minutes. Graines i × 104729, i de 1 à 1000. Les parties paires commencent les événements par le vent. Les quantiles prennent le rang supérieur des temps atteints, financement arrondi à la seconde supérieure.

| Mesure | Minimum | P10 | Médiane | P90 | Maximum | Dans la cible |
|---|---:|---:|---:|---:|---:|---:|
| Première créature | 00:00:25 | 00:00:25 | 00:00:25 | 00:00:25 | 00:00:25 | 1000/1000 |
| Premier avion acheté | 00:02:05 | 00:02:55 | 00:03:20 | 00:03:45 | 00:03:45 | 1000/1000 |
| Zone 2 | 00:03:20 | 00:04:35 | 00:05:00 | 00:05:25 | 00:05:25 | 1000/1000 |
| Zone 3 | 00:14:10 | 00:15:50 | 00:17:30 | 00:18:20 | 00:20:00 | 1000/1000 |
| Zone 4 | 00:40:00 | 00:46:40 | 00:50:50 | 00:54:10 | 00:59:10 | 1000/1000 |
| Première renaissance possible | 01:37:05 | 01:49:35 | 01:59:10 | 02:08:20 | 02:19:35 | 1000/1000 |
| Zone 8 | 01:58:45 | 02:15:00 | 02:26:40 | 02:36:40 | 02:50:25 | 1000/1000 |
| Premier enclos plein | 00:03:45 | 00:03:45 | 00:03:45 | 00:03:45 | 00:03:45 | 1000/1000 |
| Première place supplémentaire achetable | 00:00:00 | 00:00:00 | 00:00:00 | 00:00:00 | 00:00:00 | 1000/1000 |
| Intervalle maximal | 00:02:30 | 00:02:55 | 00:03:20 | 00:03:45 | 00:04:10 | 1000/1000 |
| Financement maximal | 00:02:17 | 00:02:48 | 00:03:09 | 00:03:31 | 00:03:58 | 1000/1000 |

Les tailles, mutations, espèces et quêtes font varier le revenu dès le premier vol. Un tirage exceptionnel peut avancer plusieurs achats, et le vent peut faire franchir une frontière avant l’achat prévu. Ces trajectoires déterministes ne mesurent ni la rétention ni la probabilité de réussite d’un nouveau joueur.

## Collection à trois heures

| Joueur | Espèces sur 50 | Espèces géantes sur 50 | Couples espèce et mutation sur 200 | Zones complètes sur 8 |
|---|---:|---:|---:|---:|
| Lent | 39 | 3 | 57 | 2 |
| Moyen | 42 | 3 | 59 | 3 |
| Rapide | 45 | 3 | 66 | 6 |

Le comptage inclut les espèces vendues et la variante sans mutation. L’accès à la dernière zone et la complétion de l’index sont deux jalons distincts.

## Argent et revenu

Relevés au départ, au premier retour, au premier retour de chaque tranche de dix minutes, à chaque renaissance juste après la remise à zéro, et en fin de parcours. Le cumul conserve les gains déjà dépensés. La tirelire est encaissée à chaque retour.

### Lent

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:35 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:30 | relevé | 2209 | 187 | 64495 | journal | 4 | 11 | 0 |
| 00:20:25 | relevé | 16000 | 278 | 197097 | origami | 8 | 13 | 0 |
| 00:30:20 | relevé | 19565 | 555 | 462354 | origami | 14 | 17 | 0 |
| 00:40:15 | relevé | 59873 | 749 | 833769 | balsa | 17 | 20 | 0 |
| 00:50:10 | relevé | 22364 | 833 | 1310783 | balsa | 21 | 23 | 0 |
| 01:00:05 | relevé | 53141 | 1001 | 1855528 | cerf_volant | 24 | 24 | 0 |
| 01:10:00 | relevé | 53244 | 1285 | 2534567 | cerf_volant | 27 | 26 | 0 |
| 01:20:30 | relevé | 35281 | 1703 | 3406995 | alu | 30 | 27 | 0 |
| 01:30:25 | relevé | 190554 | 1965 | 4479749 | alu | 32 | 29 | 0 |
| 01:40:20 | relevé | 282036 | 2125 | 5680206 | carbone | 34 | 30 | 0 |
| 01:50:15 | relevé | 143468 | 2299 | 6989081 | reacteur | 37 | 30 | 0 |
| 02:00:10 | relevé | 217559 | 2652 | 8457320 | reacteur | 40 | 30 | 0 |
| 02:10:05 | relevé | 164980 | 3040 | 10162016 | stellaire | 42 | 30 | 0 |
| 02:13:00 | renaissance | 0 | 4969 | 10715365 | fleche | 42 | 30 | 1 |
| 02:20:00 | relevé | 470808 | 5112 | 12807873 | stellaire | 42 | 30 | 1 |
| 02:28:45 | renaissance | 0 | 8496 | 15779736 | fleche | 44 | 30 | 2 |
| 02:30:30 | relevé | 250862 | 8496 | 16672298 | carbone | 44 | 30 | 2 |
| 02:36:55 | renaissance | 0 | 12202 | 20062663 | fleche | 44 | 30 | 3 |
| 02:40:25 | relevé | 92470 | 12350 | 22626833 | legende | 44 | 30 | 3 |
| 02:43:20 | renaissance | 0 | 16043 | 24858323 | fleche | 44 | 30 | 4 |
| 02:49:10 | renaissance | 0 | 20497 | 30576765 | fleche | 44 | 30 | 5 |
| 02:50:20 | relevé | 393410 | 20497 | 32011875 | reacteur | 44 | 30 | 5 |
| 02:55:00 | renaissance | 0 | 25151 | 37929985 | fleche | 44 | 30 | 6 |
| 03:00:00 | fin | 4750596 | 26928 | 45152281 | legende | 44 | 30 | 6 |

### Moyen

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:25 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:00 | relevé | 7026 | 222 | 81009 | journal | 5 | 11 | 0 |
| 00:20:00 | relevé | 17145 | 636 | 280282 | origami | 10 | 15 | 0 |
| 00:30:00 | relevé | 21097 | 948 | 739993 | origami | 17 | 20 | 0 |
| 00:40:00 | relevé | 59738 | 1117 | 1348157 | balsa | 21 | 23 | 0 |
| 00:50:00 | relevé | 39043 | 1485 | 2089051 | cerf_volant | 25 | 25 | 0 |
| 01:00:00 | relevé | 31656 | 1648 | 3028254 | alu | 28 | 27 | 0 |
| 01:10:00 | relevé | 114518 | 1975 | 4151807 | alu | 32 | 28 | 0 |
| 01:20:00 | relevé | 15373 | 2230 | 5413543 | carbone | 34 | 30 | 0 |
| 01:30:00 | relevé | 52793 | 2631 | 6898406 | reacteur | 37 | 30 | 0 |
| 01:40:00 | relevé | 367569 | 3013 | 8607330 | reacteur | 40 | 30 | 0 |
| 01:50:00 | relevé | 624890 | 3625 | 10621926 | stellaire | 42 | 30 | 0 |
| 01:50:25 | renaissance | 0 | 5507 | 10712956 | fleche | 42 | 30 | 1 |
| 02:00:00 | relevé | 188375 | 5876 | 13947534 | stellaire | 44 | 30 | 1 |
| 02:05:00 | renaissance | 0 | 9175 | 15874579 | fleche | 44 | 30 | 2 |
| 02:10:00 | relevé | 298137 | 9309 | 18644416 | legende | 44 | 30 | 2 |
| 02:12:30 | renaissance | 0 | 12319 | 20070426 | fleche | 44 | 30 | 3 |
| 02:18:20 | renaissance | 0 | 18611 | 24919143 | fleche | 44 | 30 | 4 |
| 02:20:00 | relevé | 240500 | 18611 | 26781343 | stellaire | 44 | 30 | 4 |
| 02:23:20 | renaissance | 0 | 27234 | 30694131 | fleche | 44 | 30 | 5 |
| 02:27:30 | renaissance | 0 | 34795 | 37715392 | fleche | 44 | 30 | 6 |
| 02:30:00 | relevé | 2791093 | 35903 | 42978185 | legende | 44 | 30 | 6 |
| 02:31:40 | renaissance | 0 | 42858 | 46670774 | fleche | 44 | 30 | 7 |
| 02:35:25 | renaissance | 0 | 48612 | 56400524 | fleche | 44 | 30 | 8 |
| 02:39:10 | renaissance | 0 | 54247 | 67397816 | fleche | 44 | 30 | 9 |
| 02:40:00 | relevé | 241105 | 54247 | 70110621 | legende | 44 | 30 | 9 |
| 02:42:55 | renaissance | 0 | 64791 | 79922196 | fleche | 44 | 30 | 10 |
| 02:46:15 | renaissance | 0 | 70972 | 92925160 | fleche | 44 | 30 | 11 |
| 02:49:35 | renaissance | 0 | 76556 | 107131463 | fleche | 44 | 30 | 12 |
| 02:50:00 | relevé | 292280 | 76556 | 109045443 | stellaire | 44 | 30 | 12 |
| 02:52:55 | renaissance | 0 | 85884 | 122671680 | fleche | 44 | 30 | 13 |
| 02:56:15 | renaissance | 0 | 95345 | 140171775 | fleche | 44 | 30 | 14 |
| 02:59:35 | renaissance | 0 | 101313 | 159247095 | fleche | 44 | 30 | 15 |
| 03:00:00 | fin | 61205 | 101313 | 161780000 | legende | 44 | 30 | 15 |

### Rapide

| Heure | Repère | Argent | Revenu/s | Cumul | Avion | Salle | Places | Renaissances |
|---|---|---:|---:|---:|---|---:|---:|---:|
| 00:00:00 | départ | 100 | 0 | 200 | fleche | 1 | 7 | 0 |
| 00:00:18 | premier retour | 100 | 10 | 200 | fleche | 1 | 7 | 0 |
| 00:10:12 | relevé | 11556 | 256 | 98629 | journal | 5 | 12 | 0 |
| 00:20:06 | relevé | 9411 | 739 | 383423 | origami | 12 | 17 | 0 |
| 00:30:00 | relevé | 66568 | 1092 | 963783 | balsa | 18 | 21 | 0 |
| 00:40:12 | relevé | 37642 | 1388 | 1729116 | cerf_volant | 23 | 24 | 0 |
| 00:50:06 | relevé | 116931 | 1981 | 2760642 | cerf_volant | 28 | 26 | 0 |
| 01:00:00 | relevé | 10790 | 2345 | 4048079 | alu | 32 | 28 | 0 |
| 01:10:12 | relevé | 258311 | 3066 | 5656481 | carbone | 34 | 30 | 0 |
| 01:20:06 | relevé | 365494 | 3872 | 7632300 | reacteur | 38 | 30 | 0 |
| 01:30:00 | relevé | 219120 | 4719 | 10216156 | stellaire | 42 | 30 | 0 |
| 01:31:30 | renaissance | 0 | 7455 | 10652278 | fleche | 42 | 30 | 1 |
| 01:40:12 | relevé | 373598 | 9876 | 14922079 | legende | 44 | 30 | 1 |
| 01:41:42 | renaissance | 0 | 13269 | 15817955 | fleche | 44 | 30 | 2 |
| 01:46:30 | renaissance | 0 | 20135 | 20009035 | fleche | 44 | 30 | 3 |
| 01:50:06 | renaissance | 0 | 26719 | 24498978 | fleche | 44 | 30 | 4 |
| 01:50:06 | relevé | 0 | 26719 | 24498978 | fleche | 44 | 30 | 4 |
| 01:53:42 | renaissance | 0 | 34220 | 30423198 | fleche | 44 | 30 | 5 |
| 01:57:00 | renaissance | 0 | 43606 | 37340908 | fleche | 44 | 30 | 6 |
| 02:00:00 | relevé | 5419445 | 44254 | 45232053 | legende | 44 | 30 | 6 |
| 02:00:18 | renaissance | 0 | 50397 | 46029525 | fleche | 44 | 30 | 7 |
| 02:03:36 | renaissance | 0 | 58288 | 56102213 | fleche | 44 | 30 | 8 |
| 02:06:36 | renaissance | 0 | 69740 | 66951779 | fleche | 44 | 30 | 9 |
| 02:09:36 | renaissance | 0 | 76072 | 79513099 | fleche | 44 | 30 | 10 |
| 02:10:12 | relevé | 267932 | 76072 | 82252731 | legende | 44 | 30 | 10 |
| 02:12:36 | renaissance | 0 | 83822 | 93284643 | fleche | 44 | 30 | 11 |
| 02:15:36 | renaissance | 0 | 91964 | 108466043 | fleche | 44 | 30 | 12 |
| 02:18:36 | renaissance | 0 | 102693 | 125375389 | fleche | 44 | 30 | 13 |
| 02:20:06 | relevé | 6784853 | 103271 | 134631942 | legende | 44 | 30 | 13 |
| 02:21:18 | renaissance | 0 | 111413 | 142097832 | fleche | 44 | 30 | 14 |
| 02:24:00 | renaissance | 0 | 120834 | 160274920 | fleche | 44 | 30 | 15 |
| 02:26:42 | renaissance | 0 | 128174 | 179870958 | fleche | 44 | 30 | 16 |
| 02:29:24 | renaissance | 0 | 137819 | 200839538 | fleche | 44 | 30 | 17 |
| 02:30:00 | relevé | 2490744 | 137819 | 205801982 | legende | 44 | 30 | 17 |
| 02:32:06 | renaissance | 0 | 150192 | 223632404 | fleche | 44 | 30 | 18 |
| 02:34:48 | renaissance | 0 | 157711 | 247970803 | fleche | 44 | 30 | 19 |
| 02:37:12 | renaissance | 0 | 185412 | 272200707 | fleche | 44 | 30 | 20 |
| 02:39:36 | renaissance | 0 | 193840 | 298906765 | fleche | 44 | 30 | 21 |
| 02:40:12 | relevé | 4507490 | 193840 | 305885955 | legende | 44 | 30 | 21 |
| 02:42:00 | renaissance | 0 | 202270 | 326826930 | fleche | 44 | 30 | 22 |
| 02:44:24 | renaissance | 0 | 214656 | 356260545 | fleche | 44 | 30 | 23 |
| 02:46:48 | renaissance | 0 | 223240 | 387177764 | fleche | 44 | 30 | 24 |
| 02:49:12 | renaissance | 0 | 238827 | 419763682 | fleche | 44 | 30 | 25 |
| 02:50:06 | relevé | 10426818 | 238827 | 432662200 | legende | 44 | 30 | 25 |
| 02:51:36 | renaissance | 0 | 251302 | 454162660 | fleche | 44 | 30 | 26 |
| 02:54:00 | renaissance | 0 | 260279 | 490357768 | fleche | 44 | 30 | 27 |
| 02:56:24 | renaissance | 0 | 269684 | 527868576 | fleche | 44 | 30 | 28 |
| 02:58:48 | renaissance | 0 | 286260 | 567170276 | fleche | 44 | 30 | 29 |
| 03:00:00 | fin | 18354944 | 292152 | 587996920 | legende | 44 | 30 | 29 |

## Limites à vérifier en jeu

Le quotidien de 200 permet de payer la septième place dès la connexion. Les trois premières extensions portent la capacité à neuf avant le premier remplissage du joueur moyen. À 25 s par vol, cela donne 225 s contre 150 s sans extension. La dixième place coûte 8 100 et vient après deux avions et une amélioration de soufflerie. Le premier vol exclut le chargement, le tutoriel et les hésitations. La cadence suppose que les trajets, l’éclosion, la vente et la boutique tiennent dans le cycle même à longue distance. Les chronométrer dans Studio avant de conclure sur la première minute ou les temps réels.
