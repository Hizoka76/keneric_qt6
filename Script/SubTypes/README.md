# SubTypes

**FR** — Scripts chargés d'après la **2e partie** du mimetype, celle qui suit le `/`.
C'est la 2e des 3 passes : `FullTypes`, puis `SubTypes`, puis `Types`.

**EN** — Scripts loaded from the **2nd part** of the mimetype, the one after the `/`.
Second of the 3 passes: `FullTypes`, then `SubTypes`, then `Types`.

Nom attendu / Expected name : `<jeton>-<NNN>-<nom libre>`

Exemples / Examples :

    x-matroska-010-mkv-cover     ->  video/x-matroska, application/x-matroska
    directory-030-cover          ->  inode/directory

`NNN` fixe la priorité dans la passe, du plus petit au plus grand.
`NNN` sets the priority within the pass, lowest first.

Un script placé ailleurs que dans le dossier de sa passe n'est pas chargé.
A script placed outside the folder of its pass is not loaded.
