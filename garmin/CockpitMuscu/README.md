# Cockpit Muscu : l'application pour la montre

Une application Connect IQ pour la Forerunner 165. Elle récupère la séance du jour (A, B, C ou D) et ses charges calculées par Cockpit. Elle te guide ensuite série par série et enregistre l'activité « Cockpit X » sur Garmin, qui part vers Strava comme d'habitude.

## Comment elle reçoit la séance

1. Quand tu ouvres Cockpit sur ton téléphone, il envoie le plan des 4 séances au script Google, avec les charges du jour et la prochaine séance du cycle.
2. Au lancement, la montre demande ce plan au script. Elle passe par ton téléphone, donc l'appli Garmin Connect doit être ouverte en arrière-plan et le Bluetooth activé.
3. Le dernier plan reçu reste en mémoire sur la montre. Elle fonctionne donc aussi sans réseau à la salle.

## Installation (à faire une fois)

1. **Mettre à jour le script Google** : colle le nouveau `apps-script/Code.gs` dans ton projet Apps Script. Va ensuite dans **Déployer → Gérer les déploiements → ✏️ (modifier) → Version : Nouvelle version → Déployer**. L'adresse ne change pas.
2. **Installer les outils Garmin sur ton PC** :
   - installe [Visual Studio Code](https://code.visualstudio.com/) ;
   - installe le **Connect IQ SDK Manager** : https://developer.garmin.com/connect-iq/sdk/. Avec, télécharge le dernier SDK et l'appareil **Forerunner 165** ;
   - dans VS Code, installe l'extension **Monkey C** (éditeur : Garmin) ;
   - dans VS Code, lance la commande `Monkey C: Generate a Developer Key` (Ctrl+Maj+P) et enregistre la clé dans un dossier hors du projet.
3. **Récupérer le projet** : télécharge le dépôt GitHub `Cockpit_coach` (bouton Code → Download ZIP), puis ouvre le dossier `garmin/CockpitMuscu` dans VS Code.
4. **Ton adresse et ta clé** : copie `properties.example.xml` dans `resources-local/properties.xml`. Remplace ensuite les deux valeurs par l'adresse du script et la clé secrète, les mêmes que dans les réglages de Cockpit. Ce fichier n'est jamais envoyé sur GitHub.

## Tester dans le simulateur

1. Dans VS Code, lance `Monkey C: Run` et choisis **fr165**. Le simulateur s'ouvre.
2. L'écran d'accueil doit afficher « Séance C » (ou la prochaine du cycle) et « Plan du jj/mm à jour ».
3. Pour simuler les boutons : **Entrée** correspond à START, **Échap** à BACK, et les **flèches** à HAUT et BAS.

## Installer sur la montre (sans câble, en bêta privée)

1. Lance `Monkey C: Export Project`. Un fichier `CockpitMuscu.iq` est créé.
2. Va sur https://apps.garmin.com/developer, puis **Upload an App** (ou **Upload New Version** sur la page de l'appli). Coche **Beta App**. Pour la confidentialité, réponds « No » : les données vont seulement vers ton propre script.
3. Sur la page de l'appli, clique sur **Download**, puis synchronise la montre depuis Garmin Connect.

## Installer sur la montre (par câble USB)

1. Lance `Monkey C: Build for Device`, puis choisis **fr165**. Un fichier `CockpitMuscu.prg` est créé dans `bin/`.
2. Branche la montre en USB et copie ce fichier dans le dossier `GARMIN/APPS` de la montre.
3. Débranche la montre. L'application apparaît dans la liste des activités et des applications.

## Pendant la séance

Les commandes sont les mêmes que pour l'activité Musculation native :

| Écran | BACK (tour) | Glisser haut / bas | START |
|---|---|---|---|
| Accueil | quitter | changer de séance | commencer |
| Série en cours | série finie | — | menu (pause) |
| Répétitions | valider | +1 / −1 (gainage : ±5 s) | menu |
| Charge (kg) | passer au demi-kilo (à 0 kg : valider, poids du corps) | ±1 kg | menu |
| Demi-kilo | valider | ,0 ↔ ,5 | menu |
| Repos | série suivante | — | menu |

Toucher l'écran ne fait rien, pour éviter les erreurs pendant la séance. Les boutons HAUT et BAS ajustent aussi les valeurs. Sur la fr165, un doigt qui monte arrive dans l'appli comme SWIPE_DOWN : c'est voulu dans le code.

- Chaque appui sur BACK fait vibrer brièvement la montre. Elle ne crée plus de tours, donc plus d'alerte « circuit ».
- Le repos démarre dès que tu appuies sur BACK à la fin de la série. Il tourne aussi pendant la saisie des répétitions et de la charge : il est affiché en haut de l'écran.
- Les écrans de saisie fonctionnent comme une roulette : glisse le doigt n'importe où sur l'écran, avec un cran tous les 30 pixels.
- Le temps de repos est celui du programme : glisser ne le change pas pendant le repos.
- Le repos se décompte. À zéro, la montre vibre et le chrono passe en rouge avec un « - » tant que tu n'as pas appuyé sur BACK.
- Pendant la série, la charge et l'objectif sont sur une seule ligne. Aucun chrono, sauf pour le gainage.
- La charge se saisit pour tous les exercices, sauf le gainage chronométré. Au poids du corps, laisse 0 kg ; mets le lest si tu en ajoutes.
- START > **Exercice suivant** met l'exercice en cours de côté (machine prise) : ses séries restantes sont gardées. Après chaque exercice fini, la montre passe au prochain pas encore fait ; à la fin du plan, elle revient aux exercices sautés (« Exercice sauté » au repos). START > **Exercice précédent** revient au plus proche exercice pas fini. La séance se termine quand tout est fait, ou par START > Terminer et enregistrer.
- Repos : deux vibrations franches 15 s avant la fin, longue à la fin.
- Après la dernière série d'un exercice : chrono « Changement d'exercice » (réglable dans Cockpit, Séances > Montre ; 4 min par défaut).
- START > **Mode express** : repos et changements d'exercice à 60 %. Cockpit ne compte pas une baisse de performance de cette séance.
- La montre envoie le vrai repos avant chaque série : une série ratée après un repos trop court (< 70 % du repos prévu, < 50 % du changement d'exercice) ne compte pas contre la progression.
- Appli coupée en pleine séance : l'accueil affiche « Séance X en cours », START la reprend (mêmes séries, même heure de début).
- START > **Série en plus** (au repos après la dernière série d'un exercice) : une série de plus du même exercice. Elle compte dans le volume, pas dans l'objectif.
- Gainage latéral : l'objectif est affiché « 2 x 60 s » (un côté puis l'autre) ; vibration courte à l'objectif d'un côté pour changer, longue à la fin. On valide le temps total, la montre envoie le temps par côté.
- START > **Retour en arrière** annule le dernier BACK : série lancée par erreur → retour au repos ; repos → retour à la saisie de la série ; saisie → étape d'avant.
- En bas de l'écran de série : l'exercice d'après. Au repos : la série suivante, puis l'exercice d'après, ou la charge et l'objectif du prochain exercice quand on en change.
- Le menu propose : Reprendre, Exercice suivant, Exercice précédent, Terminer et enregistrer, Abandonner.
- Les répétitions sont préremplies avec l'objectif, puis avec ta série d'avant. La charge est préremplie avec la charge du jour.

## Version

La version est affichée à l'accueil (« COCKPIT MUSCU · v1.1 »). Elle augmente de 0,1 à chaque mise à jour : 1.2, 1.3…

## Les 4 écrans pendant la séance

La séance démarre sur l'écran 2. On passe d'un écran à l'autre en glissant le doigt (ou avec HAUT / BAS), sauf pendant la saisie des répétitions et de la charge : là, le glissement ajuste la valeur. BACK fonctionne depuis n'importe quel écran.

1. **Heure et cardio** : l'heure, la fréquence cardiaque et la zone, calculée à partir des zones de ton profil Garmin.
2. **Série** : l'exercice, la série, la charge et l'objectif. Pendant le repos, le décompte s'affiche ici.
3. **Progression** : les séries faites sur le total, l'exercice en cours, le volume, la durée et l'heure de fin estimée (35 s par série, 2 min de repos entre séries, 4 min entre exercices).
4. **Dessin et comparaison** : le dessin de l'exercice, ce que tu as fait la dernière fois sur la même séance (fourni par Cockpit) et tes séries du jour. Les textes trop longs sont réduits ou passent sur deux lignes.

Les dessins (`resources/drawables/ex/`) sont générés par `tools/fiches/gen_watch_img.py`.

## Récap de fin de séance

Après « Terminer et enregistrer », un récap s'affiche sur fond clair. Tu passes d'un écran à l'autre en glissant, et BACK ramène à l'accueil.

1. **Résumé** : durée, séries faites sur le total, volume, calories, FC moyenne et max, et l'état de l'envoi vers Cockpit.
2. **Bilan** : nombre d'exercices où l'objectif est rempli, et écart de volume avec la dernière séance du même type (en tonnes et en %).
3. **Détail**, 2 exercices par page. Pour chaque exercice :
   - l'objectif : ✓ toutes les séries en haut de la fourchette, ~ toutes dans la fourchette, ✕ en dessous ;
   - l'écart de volume avec la dernière fois. Pour les exercices au poids du corps, c'est l'écart de répétitions.

## Envoi de la séance à Cockpit

Quand tu choisis « Terminer et enregistrer », la montre envoie au script la séance (A, B, C ou D), la date, l'heure de début et toutes les séries.

Le script la rattache à l'activité de musculation Strava du même jour, démarrée à moins de 30 minutes d'écart. Ce rattachement se fait à la réception, ou à la synchro suivante si Strava n'a pas encore l'activité.

Garmin et Strava ignorent le nom choisi par l'appli : l'activité s'appelle « Entraînement aux poids… ». Cockpit la reconnaît quand même grâce à cet envoi.

Sans téléphone à portée, la séance attend sur la montre et part au prochain lancement de l'appli. La tâche Strava de 12 h / 20 h n'écrase jamais des séries venues de la montre.
