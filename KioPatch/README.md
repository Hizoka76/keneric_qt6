# KioPatch

## Version Française :
### Présentation :
Depuis **KIO 6.33** (KDE Gear 26.12), les vignettes de dossiers produites par **keneric** ne fonctionnent plus :
 - avec le cache (cas de Dolphin), la génération échoue et Dolphin affiche l'icône de dossier par défaut ;
 - sans le cache, l'icône de dossier du thème apparaît autour de l'image de keneric (jaquettes, disques).

KIO dessine désormais lui-même l'icône de dossier sous la vignette de **tout** plugin gérant `inode/directory`, alors que seul le plugin `directorythumbnail` de KDE sait produire une image prévue pour ça.

Le patch `kio-folder-thumbnails.patch` réserve ce mode au seul `directorythumbnail` : les autres plugins retrouvent le comportement d'avant 6.33. Il reprend la [correction proposée par KDE](https://invent.kde.org/frameworks/kio/-/merge_requests/2648) et ne modifie que `src/gui/filepreviewjob.cpp` et `.h`, donc la seule bibliothèque `libKF6KIOGui`.

### Utilisation :
```
./kio-patch.sh               # Compile et installe la bibliothèque patchée (demande sudo)
./kio-patch.sh --build-only  # Compile seulement, pour tester : LD_LIBRARY_PATH=<dossier> dolphin
./kio-patch.sh --restore     # Remet la bibliothèque d'origine
./kio-patch.sh --check       # Vérifie si le patch est en place (sans sudo ni réseau)
```

Le script détecte la version de `kf6-kio` installée, télécharge les sources de KIO correspondantes dans un dossier temporaire, applique le patch, compile uniquement `libKF6KIOGui`, sauvegarde la bibliothèque d'origine (dans `/var/backups/keneric-kio-patch`) et la remplace.

Il faut ensuite relancer Dolphin (`killall dolphin`) ou la session.

Codes retour de `--check`, pour l'utiliser dans un script : `0` rien à faire, `1` patch à (ré)installer, `2` vérification impossible.

Dépendance de compilation souvent absente : `kf6-kded-dev`.

### Important :
 - **dpkg** ne sait pas que la bibliothèque a été remplacée : une mise à jour de `kf6-kio` remet la version d'origine.
 - Il faut alors relancer le script tant que KDE n'a pas intégré la correction.
 - Si le patch ne s'applique plus, le script s'arrête : soit KDE a corrigé le bug, soit le code a changé et le patch doit être mis à jour.
 - En cas de problème : `./kio-patch.sh --restore` ou `sudo apt reinstall kf6-kio`.


## English version:
### Presentation:
Since **KIO 6.33** (KDE Gear 26.12), folder thumbnails produced by **keneric** no longer work:
 - with the cache (Dolphin's case), generation fails and Dolphin shows the default folder icon;
 - without the cache, the theme folder icon shows around keneric's image (cases, discs).

KIO now draws the folder icon itself under the thumbnail of **any** plugin handling `inode/directory`, while only KDE's `directorythumbnail` plugin produces an image meant for that.

The `kio-folder-thumbnails.patch` patch restricts this mode to `directorythumbnail`: other plugins get the pre-6.33 behaviour back. It comes from the [fix proposed by KDE](https://invent.kde.org/frameworks/kio/-/merge_requests/2648) and only changes `src/gui/filepreviewjob.cpp` and `.h`, hence only the `libKF6KIOGui` library.

### Usage:
```
./kio-patch.sh               # Builds and installs the patched library (asks for sudo)
./kio-patch.sh --build-only  # Builds only, to test: LD_LIBRARY_PATH=<folder> dolphin
./kio-patch.sh --restore     # Restores the original library
./kio-patch.sh --check       # Checks whether the patch is in place (no sudo, no network)
```

The script detects the installed `kf6-kio` version, downloads the matching KIO sources to a temporary folder, applies the patch, builds only `libKF6KIOGui`, backs up the original library (to `/var/backups/keneric-kio-patch`) and replaces it.

Then restart Dolphin (`killall dolphin`) or the session.

`--check` exit codes, for use in a script: `0` nothing to do, `1` patch to be (re)installed, `2` check not possible.

Build dependency often missing: `kf6-kded-dev`.

### Important:
 - **dpkg** does not know the library was replaced: a `kf6-kio` update restores the original version.
 - Run the script again until KDE ships the fix.
 - If the patch no longer applies, the script stops: either KDE fixed the bug, or the code changed and the patch must be updated.
 - If something goes wrong: `./kio-patch.sh --restore` or `sudo apt reinstall kf6-kio`.
