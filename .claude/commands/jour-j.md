---
description: Sortir un jeu de qualité en une journée — déroulé complet, étape par étape
argument-hint: [format] [thème]
---

Lance un « jour J » : lis `JOUR-J.md` et suis son déroulé. Demande : $ARGUMENTS

1. Si `lune`, `selene` ou `stylua` manque, installe-les comme indiqué dans `CLAUDE.md`
   (la compilation prend plusieurs minutes : lance-la tout de suite, en tâche de fond).
2. Regarde où en est la journée : un jeu a-t-il déjà un `jeux/<nom>-sortie.md` avec un
   verdict qui n'est pas « PRÊT » ? Si oui, propose de le finir avant d'en créer un autre.
3. Sans format ni thème imposés : montre `lune run fabrique/creer -- --tendances` en deux
   phrases et propose **un** choix, avec sa raison.
4. Crée le jeu avec `./fabrique/nouveau-jeu.sh`, regarde toi-même l'aperçu
   (`jeux/apercus/<nom>.jpg`) et corrige un décor vide ou illisible avant de le montrer.
5. Donne au propriétaire le fichier `build/<nom>.rbxl` et les étapes pour jouer, une
   action par étape. Puis attends ses remarques : ne coche jamais à sa place une case de
   `jeux/<nom>-sortie.md`.
6. Chaque bug corrigé reçoit un test qui échoue sur l'ancien code. Régénère les jeux
   touchés, lance `./pipeline/run.sh`, commit. Trois allers-retours au plus.
7. Page Roblox : `opencloud.py relier`, puis envoi en `--brouillon`. **Publier une version
   visible, créer une boutique ou payer quoi que ce soit demande un accord exprès.**

Termine chaque message par où en est la journée (étape, verdict) et la seule prochaine action.
