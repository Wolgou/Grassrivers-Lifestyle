-- La dernière fréquence | Grassrivers Underground 0.5
-- Conserver les identifiants après publication pour préserver la progression.
return {
    version = 1,
    scenarios = {
        {
            id = "roy_radio", titre = "La dernière fréquence",
            situation = "Un pêcheur tend la radio de Roy.",
            prendre = "Garder la radio", aider = "Prévenir sa fille",
            personnage = "pecheur", objet = "electronique", quantite = 1,
            horaire = "tous", zone = 0, poids = 9, prime = 100,
            note = {
                "Mercredi, 4 h 12.",
                "On a entendu papa sur le canal 9.",
                "Il demandait la météo de dimanche.",
                "Ça fait six ans qu'on l'a enterré.",
                "— June",
            },
        },
        {
            id = "roy_bande", apres = "roy_radio",
            titre = "Les voix de la jetée",
            situation = "Le gardien a enregistré les appels.",
            prendre = "Prendre la cassette", aider = "La confier à June",
            personnage = "habitant", objet = "electronique",
            horaire = "nuit", poids = 10, prime = 175,
            note = {
                "Même souffle. Même toux.",
                "Et à la fin de chaque appel,",
                "le même chien qui aboie trois fois.",
                "Quelqu'un repasse une vieille bande.",
            },
        },
        {
            id = "roy_silence", apres = "roy_bande", si = "prendre",
            titre = "Le prix du silence",
            situation = "Un inconnu veut racheter la bande.",
            prendre = "Accepter la mallette", aider = "Révéler son nom",
            personnage = "intermediaire", objet = "mallette",
            poids = 10, prime = 300,
            note = {
                "Le nom sur son chèque est celui",
                "du frère de Roy. Le ponton passe",
                "à June si personne ne conteste",
                "la succession avant dimanche.",
            },
        },
        {
            id = "roy_june", apres = "roy_bande", si = "aider",
            titre = "Dimanche matin",
            situation = "June a fait ouvrir le vieux hangar.",
            prendre = "Garder la montre", aider = "Rendre les clés",
            personnage = "habitant", objet = "bijoux",
            horaire = "jour", poids = 10, prime = 250,
            note = {
                "J'ai débranché le magnétophone.",
                "La radio s'est tue. Sur le mur,",
                "mon oncle avait écrit la date",
                "de la vente du ponton. Merci.",
                "— June",
            },
        },
    },
}
