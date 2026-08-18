# FullTypes

**FR** — Scripts chargés d'après le mimetype **complet**, avec `/` remplacé par `-`.
C'est la 1re des 3 passes : `FullTypes`, puis `SubTypes`, puis `Types`.

**EN** — Scripts loaded from the **full** mimetype, with `/` replaced by `-`.
First of the 3 passes: `FullTypes`, then `SubTypes`, then `Types`.

Nom attendu / Expected name : `<jeton>-<NNN>-<nom libre>`

Exemple / Example — pour un fichier `video/x-matroska` :

    video-x-matroska-010-mkv-cover

`NNN` fixe la priorité dans la passe, du plus petit au plus grand.
`NNN` sets the priority within the pass, lowest first.

Un script placé ailleurs que dans le dossier de sa passe n'est pas chargé.
A script placed outside the folder of its pass is not loaded.
