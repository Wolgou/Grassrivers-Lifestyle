# Grassrivers Underground · 0.6.0 alpha

Version solo pour VISE Luau. Les logements, les invités à domicile et les loyers sont retirés. Les anciennes données restent dans le stockage VISE. Le nom du fichier est conservé pour retrouver les notes, les rencontres et les inventaires.

## Trois coups sous la coque

À 2 h 17, on retrouve le bateau de Nino Serra sans son pilote. Le bras droit du clan Vitale était venu récupérer une cargaison de cocaïne. Elle est intacte. Le lendemain, sa femme prévient les enquêteurs qu’il est rentré. Elle leur demande de continuer les recherches.

1. Installe **les deux fichiers** de cette branche. Dans le menu F11, choisis **GPS : Note / Grassrivers Cafe & Deli**.
2. À pied, hors mission, approche à moins de 20 m du café. Choisis **Lire la note** sur le ticket taché de sang. La lecture enregistre le départ de l’enquête. Le mode Test ne la lance pas.
3. À chaque étape, rouvre F11 et sélectionne la ligne GPS avec l’horaire et le nom du prochain lieu. Premier rendez-vous à Kingfishers Dock entre 19 h et 6 h. Laisse quelques secondes aux interactions pour apparaître. Les autres étapes suivent la progression, indépendamment du hasard et des trois heures entre rencontres ordinaires.
4. Si tu quittes une scène ou passes ton tour, reviens au même repère. Une fois un choix validé, il est conservé. Sept scènes par parcours, deux fins. Les témoignages et les notes racontent la rencontre des doubles. Il n'y a pas de cinématique, de bateau généré ou de double animé.

Les positions proviennent du [catalogue des lieux VISE 1.0.2.1](https://github.com/letilav0/VISE/blob/main/plugins/vise-menu/src/world_poi_catalog.hpp). Ce sont des centres de zones. Les PNJ ne sont demandés que si la sonde de sol répond sur les points automatiques. Si le PNJ ne se matérialise pas, approche du repère à pied. Tests simulés, sans validation en jeu.

## Créer des histoires hors du jeu

Le dossier [scripts](scripts) contient le mod et un fichier d'histoires indépendant. Télécharge les deux fichiers en conservant cette arborescence dans le dossier VISE. Garde les autres scripts déjà installés.

- [scripts/grassrivers_lifestyle.luau](scripts/grassrivers_lifestyle.luau) est le moteur du mod.
- [scripts/lib/grassrivers_stories.luau](scripts/lib/grassrivers_stories.luau) contient les histoires. Crée le sous-dossier lib s'il manque. Pour les prochaines modifications, seul ce deuxième fichier doit changer.

Pour éviter de perdre tes histoires, garde une copie personnelle de ce deuxième fichier avant une mise à jour. C'est un module Luau exécuté par VISE. Utilise uniquement des fichiers de confiance. La validation porte sur les données retournées, elle ne bloque pas l'exécution de code.

### Exemple à envoyer à ChatGPT

> Dans Wolgou/Grassrivers-Lifestyle, ajoute une histoire au fichier scripts/lib/grassrivers_stories.luau. Conserve les autres scénarios et leurs identifiants. Un pêcheur a disparu. Sa fille retrouve une cassette près du ponton de la zone 2, uniquement la nuit. Imagine trois rencontres reliées, deux fins selon le choix du joueur et des notes manuscrites. Respecte le format version 1. Teste les deux branches.

Si tu as modifié le module sur ton PC, joins la version locale à ta demande. Si tu veux garder ton histoire privée, précise que tu veux seulement un fichier téléchargeable, sans publication sur le dépôt public.

### Essayer La dernière fréquence

Redémarre le jeu après installation. Dans **F11 → Scenarios externes (12)**, choisis une scène. Chaque essai se déroule à ta position et ignore zone, horaire et progression. Il ne distribue rien et n'ajoute pas les notes au carnet. Termine la rencontre avant de lancer un autre essai.

Quatre zones sont actives par défaut. Les épisodes rejoignent les tirages ordinaires. La première rencontre peut arriver à toute heure. La deuxième se déroule de nuit. Ton choix pendant cet épisode ouvre l'une des deux fins. L'option Passer ne valide pas l'épisode. Les choix sont narratifs, les effets disponibles sont les objets, primes, réputations, notes et déblocages de scènes. Les personnages sont les modèles existants du mod.

### Format du module

Le module renvoie une table contenant version = 1 et une liste scenarios de 1 à 24 entrées. Les 10 scénarios de l'éditeur et les 15 rencontres intégrées restent indépendants. Modifie le modèle fourni en UTF-8.

| Champ | Valeurs |
| --- | --- |
| id | 1 à 32 lettres minuscules sans accent, chiffres ou traits de soulignement. Unique et stable entre les versions |
| titre, situation | 28 et 42 caractères maximum |
| prendre, aider | Deux réponses de 28 caractères maximum. La première donne un objet, la deuxième verse une prime |
| personnage | pecheur, habitant ou intermediaire |
| objet | tabac, alcool, electronique, bijoux, colis ou mallette |
| quantite, prime | 1 à 3 et 0 à 1 000, par défaut 1 et 100 |
| horaire, zone, poids | jour, nuit ou tous. Zone 1 à 10 ou 0 pour toutes. Poids de 1 à 10. Par défaut tous, 0 et 5 |
| note | Facultative, 1 à 6 lignes de 36 caractères maximum |
| lieu | Étape guidée plutôt que tirage aléatoire. Valeurs disponibles cafe, dock, centre, royal, marina, marsh, xero, garage, snack. Non répétable |
| depart | Lieu de lecture de la note initiale, seulement sur une première étape avec lieu et note. Même liste de lieux |
| apres | Identifiant facultatif d'un épisode non répétable plus haut dans la liste |
| si | Avec apres, exiger la réponse prendre ou aider. Sans ce champ les deux choix conviennent |
| repetable | Par défaut false. Utilise true pour une rencontre récurrente |

La progression est associée aux identifiants dans la sauvegarde du mod. Ne réutilise pas un ancien identifiant pour une histoire différente. Une note découverte reste dans le carnet après retrait du module. Si le menu indique zéro scénario externe, vérifie le nom, le dossier et la ligne « scenarios externes ignores » de vise.log. Un fichier absent ou rejeté ne remplace aucune donnée locale.

## Installation et premier démarrage

1. Sauvegarde ta partie et le dossier scripts/.data avant de tester. Les ventes et les primes modifient le portefeuille du jeu.
2. Installe les deux fichiers de cette branche en conservant le sous-dossier lib dans le dossier **scripts** surveillé par **vise-luau.asi**, au même niveau que ton script de camping VISE. Garde une seule copie active. Vérifie que le nom ne finit pas en .txt. Ce fichier cible VISE, pas ViceHook.
3. Lance le mode histoire et mets-toi à pied au sec, hors mission. Si la zone 1 est absente, une invitation **Ouvrir Underground** est proposée pendant 12 secondes via GameUI lorsque le contexte est valide. Cette entrée ouvre le menu de secours.

| Commande | Fonction |
| --- | --- |
| F11, P ou L1 + droite | Ouvrir ou fermer Underground |
| F10 | Passer directement aux interactions GameUI, ou fermer ce mode |
| Flèches haut/bas, Entrée, retour arrière | Parcourir, valider, revenir |
| Croix directionnelle, Croix et Rond | Parcourir la surcouche, valider et revenir sur PlayStation |

En mode GameUI, suis les boutons affichés pour la ligne courante, Suivant, Précédent et Retour. F10 fonctionne sans menu_bridge ni list_menu_helpers. F11 utilise la surcouche, puis la liste native si disponible, puis les interactions GameUI. Les boutons du jeu peuvent aussi réagir pendant la navigation.

## Si le menu reste invisible

Dans **vise.log**, cherche **Grassrivers** et **grassrivers_lifestyle.luau** après un essai F11 puis F10.

- Aucune trace de `0.6.0 init` — vérifier le dossier scripts actif, le chargement de vise-luau.asi et les erreurs de compilation.
- `init` sans `ready` — chercher la première erreur qui suit.
- `ready` sans `input=` — remettre le jeu au premier plan et tester P. Essayer aussi le bouton de démarrage GameUI.
- `input=` présent — relever les valeurs HUD et GameUI et les erreurs suivantes. Elles renseignent sur la disponibilité des interfaces, sans prouver leur affichage réel.

### Lieux automatiques

| Point | Lieu par défaut |
| --- | --- |
| Cypress | Pay 'n' Spray Grassrivers |
| Blackwater | Chihuahua Hotdogs Grassrivers |
| Zone 1 | Grassrivers Center |
| Zone 2 | Royal Bay Marina |
| Zone 3 | Marshland Burger Shack |
| Zone 4 | Xero Gas Grassrivers, côté ouest |

Les anciens points personnels et les suppressions sont prioritaires. Pour revenir au préréglage d'un point, sélectionne **Zones et receleurs → Retablir le lieu initial** et confirme. Les emplacements de l'enquête restent indépendants des points libres.

Le menu F11 propose deux raccourcis GPS vers les receleurs. À pied à moins de 18 m, sélectionne la marchandise et confirme la vente. Pour les rencontres ordinaires, approche à moins de 35 m d'une zone. Un tirage toutes les huit secondes donne 40 % de chances par zone proche. Les interactions s'affichent à moins de 20 m des sites par défaut. Sur un emplacement manuel, les rayons restent de 3 m pour une vente et de 5 m pour une rencontre. Après une décision, le prochain tirage attend trois heures de jeu.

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
| Zone | Toutes ou une seule zone numérotée. Les zones 5 à 10 sont libres. |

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
3. **Enregistrer la note** la relie au scénario. **Enregistrer et placer ici** crée en plus un point de lecture à ta position, même si aucune zone de rencontre n'est installée. Une position par entrée, à au moins 5 m des autres notes. Évite les points de rencontre. Le papier est représenté par une interaction, sans objet 3D.
4. Choisis **Lire la note** à moins de 2,5 m de l'emplacement ou pendant la rencontre. Referme la note pour continuer. Les tests de scénario ne remplissent pas le carnet.
5. Ouvre **F11 → Carnet des notes trouvees** pour relire la dernière version découverte par emplacement. Retirer la note du terrain conserve le lien avec le scénario. Détacher la note enlève aussi ce lien. Une copie déjà découverte reste dans le carnet.

Trois exemples sont fournis, dans Le filet déchiré, La lanterne verte et La valise des roseaux. Tu peux les remplacer. Les commandes du jeu peuvent encore réagir pendant la frappe avec la surcouche. Écris à pied, dans un endroit tranquille.

### Économie et limites

- **Cypress** propose 15 % de plus sur le tabac, l'alcool et l'électronique. **Blackwater** préfère les bijoux, colis scellés et mallettes. Chaque vente ajoute un point chez le receleur concerné, soit deux points de pourcentage de plus sur le prix de base.
- Prendre la marchandise retire un point de réputation locale. Aider en ajoute deux. Chaque point positif ajoute 5 $ aux primes suivantes. Les réputations sont bornées entre −20 et 20. Stock maximum de 99 par catégorie.
- Les objets sont virtuels. Les quinze histoires utilisent des interactions GameUI et des PNJ temporaires assis si les appels VISE et les modèles sont disponibles. Les épaves, véhicules, accessoires et voix ne sont pas générés. Si un PNJ manque, approche du point enregistré. Les rencontres ont priorité sur les notes posées.
- Vérification en simulation Lua 5.4 avec hôte VISE simulé, y compris les quinze tirages, la création, le retrait des acteurs, la vente et la récupération après interruption. Rendu, modèles, apparition et commandes restent à vérifier en jeu. Modèles identifiés dans le [catalogue VISE](https://github.com/letilav0/VISE/blob/main/plugins/vise-menu/src/ped_catalog_data.hpp).

## Sauvegarde et dépannage

VISE conserve les données dans scripts/.data/grassrivers_lifestyle.json, indépendamment des sauvegardes de l'histoire. Utilise une seule partie de test. Restaurer une ancienne partie peut désynchroniser le portefeuille et les stocks. Pour repartir de zéro, ferme le jeu et déplace ce fichier dans un dossier de sauvegarde. Cela ne rembourse aucun achat.

En cas de paiement interrompu, reste sur la même partie sans modifier le solde. **F5** compare le portefeuille aux soldes enregistrés avant et après l'opération. Il valide ou annule la modification locale sans rejouer le paiement. Si le solde est ambigu, le journal reste bloqué. Restaure alors une paire cohérente de sauvegardes. Vérifie les lignes [Grassrivers] du journal VISE en cas d'erreur.

## Vérification

Depuis la racine, exécuter `lua5.4 tests/simulation.lua`. Le test utilise un hôte simulé. Il ne valide ni le rendu, ni la manette, ni les appels natifs réels. Vérifier en jeu la sortie de mission, le changement de personnage, le nettoyage des PNJ ainsi que la compatibilité avec les autres scripts.

Références techniques utilisées pour le développement

- [Leonida Fire Camp 0.9.0 de Wolgou](https://github.com/Wolgou/Leonida-Fire-Camp/blob/main/scripts/leonida_campfire.luau) pour le portefeuille, la protection des acteurs.
- [Cookbook VISE](https://github.com/letilav0/VISE/blob/main/docs/luau-cookbook.md) et [catalogue des scénarios](https://github.com/letilav0/VISE/blob/main/plugins/vise-menu/src/scenario_catalog.hpp).
