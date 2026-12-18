# Comptage-oiseaux

Une page mobile-first pour compter les oiseaux observés dans son jardin.
Le comptage est sauvegardé automatiquement dans le stockage local du navigateur.
L’en-tête affiche la date et l’heure de la dernière saisie enregistrée.
Utilisez « Tout effacer » pour remettre les compteurs à zéro.
Ajoutez une ligne par oiseau non identifié et décrivez-le ; chaque ligne compte comme une observation.
L’interface et les noms d’oiseaux sont en anglais par défaut. Si la langue principale du navigateur est le français, ils s’affichent en français ; les autres langues utilisent l’anglais.
La section des ressources propose aussi une version imprimable sous forme de liste à cocher, une fiche d’inventaire de la LPO Île-de-France et un lien vers la liste des espèces d’oiseaux recensées en France sur Wikipédia.

Ceci est une version mobile approximative de la page "Transmettre les observations de mon jardin" de oiseauxdesjardins.fr.

## Utilisation

Déployé sur https://garelaplusproche.fr/oiseaux-jardins

## Dev en local

Démarrer un serveur local :

```
python -m http.server 8000
```

Ouvrir http://localhost:8000/ dans un navigateur.
La sauvegarde est propre à ce navigateur et à cette adresse ; elle ne se synchronise pas entre appareils.
