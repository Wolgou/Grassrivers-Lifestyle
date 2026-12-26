# Grassrivers Lifestyle · 0.3.1 alpha

Mod Luau pour le mode histoire hors ligne. Cible technique GTA VI 1.0.2.1 avec VISE, GameUI, stockage et accès au portefeuille. Tests simulés uniquement. Compatibilité VODKA et Bogdy non vérifiée.

## Grassrivers Underground · première version

Le module fait partie du script principal. Remplace uniquement [grassrivers_lifestyle.luau](https://raw.githubusercontent.com/Wolgou/Grassrivers-Lifestyle/main/scripts/grassrivers_lifestyle.luau) et garde ton dossier .data. Évite de charger deux versions. Sauvegarde ta partie avant le premier essai, les primes et ventes modifient le portefeuille du jeu.

### Première rencontre en deux minutes

1. À pied, hors mission, sur une berge sèche, appuie sur **F11**, ou ouvre **P → Grassrivers Underground**. À la manette, utilise **L1 + droite**, puis la dernière entrée. Aucun logement requis.
2. Va dans **Zones et receleurs → Placer Zone 1 → Placer ici**. Recule de quelques mètres. Évite les portes et les autres interactions. Choisis un endroit dégagé sur le sol, pas dans l'eau.
3. À au moins 12 m de ce point, ouvre **Zones et receleurs → Receleur : Cypress → Placer Cypress → Placer ici**. Fais de même pour Blackwater ailleurs. Les points sont persistants. Le menu permet aussi de les déplacer, les effacer ou les retrouver au GPS.
4. Reviens à moins de 35 m de la zone. Ferme les menus. Le script tente un tirage toutes les 8 secondes avec 40 % de chances par zone proche. Approche à moins de 5 m du point et choisis **Examiner**. Si tu as perdu le point, F11 propose le GPS de la rencontre active.
5. Prends la marchandise pour la revendre ou aide l'habitant pour gagner une prime. Tu peux aussi partir. À moins de 3 m d'un receleur, fais défiler les objets avec **Suivant** et **Precedent**. Une vente confirmée retire une unité.

**Pas d'adresse préchargée.** Le premier placement est indispensable pour les tirages. Il y a dix zones possibles. Une seule scène à la fois, pendant 110 secondes, dans un rayon de 70 m. Après une décision, même si tu passes ton chemin, la prochaine rencontre attend trois heures de jeu. Le dernier scénario ne ressort pas immédiatement. Une mission, un passage en véhicule ou une entrée dans l'eau interrompt la scène.

### Créer une rencontre sans écrire de code

Ouvre **F11 → Creer ou modifier un scenario**. Choisis un des dix emplacements. Le premier scénario sert de modèle. Toutes les options se règlent en validant la ligne correspondante.

| Réglage | Effet |
| --- | --- |
| Textes | Édite le titre, la situation et les deux réponses avec les groupes de lettres. Efface le texte initial, compose le nouveau, puis valide chaque champ. |
| Personnage | Pêcheur, habitant rural ou intermédiaire |
| Objet et quantité | Un à trois objets parmi les six marchandises |
| Horaire | Jour de 6 h à 19 h exclues, nuit ou toute heure |
| Fréquence | Poids relatif de 1 à 10. À conditions égales, 6 donne trois fois plus de chances que 2. |
| Prime | Montant de base pour la deuxième réponse, réglable par pas de 50 $ jusqu'à 1 000 $ |
| Zone | Toutes ou une seule zone numérotée. Il faut placer la zone choisie. |

**Enregistre avant de tester.** Sélectionne à nouveau le scénario et choisis **Tester ici / sans gains**. Recule de deux ou trois mètres pour laisser apparaître le PNJ. Le test ignore les conditions de zone et d'heure. Il ne distribue rien et ne change ni réputation ni délai de progression. Un essai ne sauvegarde pas le brouillon. Une fois la scène terminée, attends 30 secondes avant les prochains tirages.

Exemple de création pour le ponton de nuit

- **Titre** — Le cadeau de Roy
- **Situation** — Roy attend un ami qui ne viendra plus
- **Prendre** — Garder sa radio
- **Aider** — Raccompagner Roy
- **Réglages** — Pêcheur, électronique x1, nuit, fréquence 4, prime de 150 $, zone 1.

Les choix sont narratifs. Dans cet exemple, raccompagner Roy accorde la prime sans lancer de mission d'escorte. L'éditeur conserve deux conséquences fixes et une sortie. Pour modifier les cartes intégrées, le tableau `stories` du script contient dans l'ordre le titre, la situation, les deux choix, le personnage, la marchandise, la quantité, l'horaire, le poids et la prime.

### Notes et carnet de terrain

Dans **F11 → Ecrire ou placer une note**, choisis une des 15 histoires ou **Perso 1 à 10** pour tes scénarios. Les entrées Perso servent aussi de notes libres si tu n'as pas encore créé le scénario correspondant. Les numéros restent associés aux emplacements, même si tu remplaces ensuite une histoire.

1. Sélectionne une ligne. Écris avec les lettres du clavier, Maj, les chiffres et Espace. Retour arrière supprime le dernier caractère. Pendant la saisie, P écrit la lettre p. À la manette, choisis les groupes de lettres puis chaque caractère. La ponctuation se trouve aussi dans ces groupes. Pas de caractères accentués en saisie directe.
2. Choisis **Valider** après chaque ligne. Tu disposes de **6 lignes de 36 caractères**. Les lignes vides sont retirées à la sauvegarde. Dans la liste native, descends jusqu'à Valider pour voir le texte en cours.
3. **Enregistrer la note** la relie au scénario. **Enregistrer et placer ici** crée en plus un point de lecture à ta position, même si aucune zone de rencontre n'est installée. Une position par entrée, à au moins 5 m des autres notes. Évite les points de logement prioritaires. Le papier est représenté par une interaction, sans objet 3D.
4. Choisis **Lire la note** à moins de 2,5 m de l'emplacement ou pendant la rencontre. Referme la note pour continuer. Les tests de scénario ne remplissent pas le carnet.
5. Ouvre **F11 → Carnet des notes trouvees** pour relire la dernière version découverte par emplacement. Retirer la note du terrain conserve le lien avec le scénario. Détacher la note enlève aussi ce lien. Une copie déjà découverte reste dans le carnet.

Trois exemples sont fournis, dans Le filet déchiré, La lanterne verte et La valise des roseaux. Tu peux les remplacer. Les commandes du jeu peuvent encore réagir pendant la frappe avec la surcouche. Écris à pied, dans un endroit tranquille.

### Économie et limites

- **Cypress** propose 15 % de plus sur le tabac, l'alcool et l'électronique. **Blackwater** préfère les bijoux, colis scellés et mallettes. Chaque vente ajoute un point chez le receleur concerné, soit deux points de pourcentage de plus sur le prix de base.
- Prendre la marchandise retire un point de réputation locale. Aider en ajoute deux. Chaque point positif ajoute 5 $ aux primes suivantes. Les réputations sont bornées entre −20 et 20. Stock maximum de 99 par catégorie.
- Les objets sont virtuels. Les quinze histoires utilisent des interactions GameUI et des PNJ temporaires assis si les appels VISE et les modèles sont disponibles. Les épaves, véhicules, accessoires et voix ne sont pas générés. Si un PNJ manque, approche du point enregistré. Les interactions de logement ont priorité.
- Vérification en simulation Lua 5.4 avec hôte VISE simulé, y compris les quinze tirages, la création, le retrait des acteurs, la vente et la récupération après interruption. Rendu, modèles, apparition et commandes restent à vérifier en jeu. Modèles identifiés dans le [catalogue VISE](https://github.com/letilav0/VISE/blob/main/plugins/vise-menu/src/ped_catalog_data.hpp).

## Dépannage du menu

1. Remplace le fichier `grassrivers_lifestyle.luau` dans le dossier des scripts VISE actifs. Garde une seule copie et conserve le dossier .data. Redémarre le jeu. Teste à pied, au sec, hors mission et hors cinématique.
2. Appuie sur **P**. Pour essayer directement la liste native, appuie sur **F10** depuis le menu fermé. Si la liste native est indisponible, le script essaie la surcouche. Sur PlayStation, maintiens L1 et presse droite sur la croix directionnelle.
3. Si disponible, passe par **VISE → Extensions & Custom Menus → Grassrivers Lifestyle → Ouvrir les logements**. Les extensions nécessitent `scripts/lib/menu_bridge.luau` et la liste native utilise `scripts/lib/list_menu_helpers.luau` de la distribution VISE. La liste utilise les commandes de sélection du jeu.
4. Si rien ne s'affiche, cherche `Grassrivers` et `grassrivers_lifestyle.luau` dans `vise.log`. Vérifie que le démarrage mentionne **0.3.1**. Une ligne `input=P`, `input=F10` ou `input=LB+RIGHT` confirme la détection. Les indicateurs overlay et list signalent la disponibilité apparente des deux affichages. Si aucune ligne n’apparaît, vérifie le chargement du script et les erreurs Luau. Une erreur d'horloge peut suspendre le décompte des loyers.

## Menu rapide

À pied et hors mission, appuie sur **P** pour ouvrir Grassrivers Lifestyle. Si la surcouche est absente ou sans dimensions valides, le script essaie la liste native. Pour mettre à jour une ancienne version, remplace uniquement le script en conservant son nom et tes données.

| Commande | Clavier | Manette |
| --- | --- | --- |
| Ouvrir ou fermer | P | Maintenir LB / L1 puis appuyer sur la croix directionnelle droite |
| Parcourir | Flèches haut et bas | Croix directionnelle haut et bas |
| Valider | Entrée | A / Croix |
| Revenir | Retour arrière ou Échap | B / Rond |

Choisis un logement, puis une zone pour afficher les actions. La porte regroupe les contrats et les invitations. La cuisine indique les quantités disponibles. Le menu permet aussi de définir un GPS, de mémoriser une tenue et d'interrompre une activité. Les confirmations s'ouvrent sur **Annuler** par défaut.

**Premier essai sans F6** — Devant un bâtiment accessible, ouvre P, choisis Mobil-home, puis Porte et Enregistrer ma position. Descends sur Enregistrer ici et valide. Choisis ensuite Louer et confirme. Reviens à la liste des points pour enregistrer le lit, la cuisine et les autres emplacements. Il n'y a pas d'adresses préchargées.

Les activités et les contrats sont verrouillés à distance. Approche-toi à moins de 2,1 m du point enregistré. Ferme le panneau pour retrouver les interactions GameUI. Le jeu continue pendant la navigation. Les commandes du jeu peuvent aussi réagir aux touches. Si P est déjà utilisé, modifie la valeur de `MENU_KEY` dans le script, par exemple en `"F11"`, puis recharge-le.

## Installation et premier logement avec l'éditeur F6

1. Sauvegarde ta partie et le dossier de données VISE avant l'essai. Le script peut débiter le portefeuille du jeu.
2. Télécharge [le script brut](https://raw.githubusercontent.com/Wolgou/Grassrivers-Lifestyle/main/scripts/grassrivers_lifestyle.luau) et place **grassrivers_lifestyle.luau** dans le même dossier scripts VISE que leonida_campfire.luau. Le mod de camping est facultatif. Redémarre le jeu ou recharge les scripts.
3. À pied, hors mission, devant une maison accessible, appuie sur **F6**. Choisis le logement avec **F1** et le point Porte avec **F2**. Appuie sur **F3** à l'endroit exact où tu souhaites voir l'interaction. La première sélection est Cabane sur pilotis / Porte.
4. Avance jusqu'au lit, sélectionne Lit avec **F2**, puis **F3**. Répète pour les autres points. **F4** guide vers le point sélectionné. Quitte avec **F6** et reviens à moins de 2,1 m de la porte. Utilise les choix GameUI à la manette et confirme le contrat.
5. Pour tester à moindre coût, sélectionne le mobil-home avant de placer la porte. Loue-le puis vérifie que les interactions du lit apparaissent et que le bail reste actif après rechargement.

Aucune adresse prédéfinie. Le script ne crée aucun intérieur et ne déverrouille aucune porte. Chaque logement dispose de ses propres points. Espace-les de 1,5 m au minimum. Les points doivent rester à 85 m de la porte, sauf la boutique. F3 remplace un point existant. Une porte déjà posée ne peut être ajustée que de 5 m à la fois.

| Logement | Achat | Semaine |
| --- | ---: | ---: |
| Cabane sur pilotis | 15 000 $ | 150 $ |
| Mobil-home | 8 000 $ | 80 $ |
| Maison de pêcheur | 25 000 $ | 250 $ |
| Maison rurale | 45 000 $ | 400 $ |

Le loyer est prépayé puis débité automatiquement toutes les 168 heures observées dans le jeu. Un solde insuffisant suspend l'accès. Reloue à la porte pour reprendre. Résiliation immédiate sans remboursement. Revente à 70 %. Les provisions restent liées au logement. Le compteur utilise les changements d'heure modulo 24. Les sauts d'une journée entière peuvent être ignorés et un retour en arrière peut ajouter des heures.

## Points et activités

- **Lit** propose 3, 6 ou 8 heures de sommeil ou une animation de téléphone. Place-toi sur une surface praticable. Le sommeil au sol doit être détecté cinq secondes avant l'avance de l'heure.
- **Boutique** vend canne, eau et provisions pour le logement actif. **Ponton** permet de pêcher avec la canne. Une prise rejoint le stock de cuisine. **Cuisine** transforme une provision en repas. Les stocks sont propres au mod.
- **Feu** déclenche un effet visuel et lumineux. Place le point dehors. Approche par le côté pour t'asseoir ou cuisiner. Le feu disparaît au-delà de 60 m.
- **Douche** et **Salon** demandent des animations sur place. L'alignement dépend du décor. La télévision et le téléphone ne lancent pas d'application. Certains scénarios nécessitent un accessoire compatible et peuvent échouer.
- **Invité** indique une place libre au sol à moins de 35 m de la porte. Au salon, mémorise ta tenue avant de changer de personnage. Invite ensuite ton partenaire depuis la porte. Le script essaie de transférer la tenue à un acteur temporaire. Une tenue générique reste possible. Il alterne des poses pendant 15 minutes maximum et quitte la maison si tu t'éloignes de 65 m. Place le salon à moins de 5 m de lui pour boire ensemble.
- **Parking** et **Ponton** servent de repères GPS. Pas de persistance de véhicule ni d'amarrage physique. Pas de garde-robe, coffre d'armes, mobilier achetable, cohabitation permanente ou sommeil synchronisé dans cette version.

## Sauvegarde et dépannage

VISE conserve les données dans scripts/.data/grassrivers_lifestyle.json, indépendamment des sauvegardes de l'histoire. Utilise une seule partie de test. Restaurer une ancienne partie peut désynchroniser le portefeuille et les propriétés. Pour repartir de zéro, ferme le jeu et déplace ce fichier dans un dossier de sauvegarde. Cela ne rembourse aucun achat.

En cas de paiement interrompu, reste sur la même partie sans modifier le solde. **F5** compare le portefeuille aux soldes enregistrés avant et après l'opération. Il valide ou annule la modification locale sans rejouer le paiement. Si le solde est ambigu, le journal reste bloqué. Restaure alors une paire cohérente de sauvegardes. Vérifie les lignes [Grassrivers] du journal VISE en cas d'erreur.

## Vérification

Depuis la racine, exécuter `lua5.4 tests/simulation.lua`. Le test utilise un hôte simulé. Il ne valide ni le rendu, ni la manette, ni les appels natifs réels. Vérifier en jeu la sortie de mission, le changement de personnage, le nettoyage des invités et du feu ainsi que la compatibilité avec les autres scripts.

Références techniques utilisées pour le développement

- [Leonida Fire Camp 0.9.0 de Wolgou](https://github.com/Wolgou/Leonida-Fire-Camp/blob/main/scripts/leonida_campfire.luau) pour le portefeuille, la protection des acteurs et les tenues.
- [Cookbook VISE](https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md) et [catalogue des scénarios](https://github.com/letilav0/VISE/blob/main/plugins/vise-menu/src/scenario_catalog.hpp).
