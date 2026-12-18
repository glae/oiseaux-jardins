# Comptage-oiseaux

Une page mobile-first pour compter les oiseaux observés dans son jardin.
Le comptage est sauvegardé automatiquement dans le stockage local du navigateur.
Utilisez « Tout effacer » pour remettre les compteurs à zéro.
Ajoutez une ligne par oiseau non identifié et décrivez-le ; chaque ligne compte comme une observation.
L’interface et les noms d’oiseaux sont en anglais par défaut. Si la langue principale du navigateur est le français, ils s’affichent en français ; les autres langues utilisent l’anglais.
La section des ressources propose aussi une version imprimable sous forme de liste à cocher, une fiche d’inventaire de la LPO Île-de-France et un lien vers la liste des espèces d’oiseaux recensées en France sur Wikipédia.

Ceci est une version mobile approximative de la page "Transmettre les observations de mon jardin" de oiseauxdesjardins.fr.

## Utilisation

Déployé sur http://vps-b819f624.vps.ovh.net/

## Dev en local

Démarrer un serveur local :

```
python -m http.server 8000
```

Ouvrir http://localhost:8000/ dans un navigateur.
La sauvegarde est propre à ce navigateur et à cette adresse ; elle ne se synchronise pas entre appareils.

## Mise à jour en production

Sous Windows, ouvrir « Ubuntu sous Windows », puis :

```
scp /mnt/d/dev-win/projects/local/comptage-oiseaux/* ubuntu@152.228.133.72:~/comptage-oiseaux
```

## Redémarrer le serveur en production

```
ssh ubuntu@152.228.133.72
sudo killall python3
cd comptage-oiseaux/
nohup sudo python3 -m http.server 80&
```
