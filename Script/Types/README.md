# Types

**FR** — Scripts chargés d'après la **1re partie** du mimetype, celle qui précède le `/`.
C'est la 3e et dernière passe : `FullTypes`, puis `SubTypes`, puis `Types`.
Attention, c'est la passe la plus large : un script `application-*` est chargé pour **tout**
`application/*`, y compris `application/octet-stream` quand le type n'est pas reconnu. Vérifiez
le contenu du fichier, pas seulement son mimetype.

**EN** — Scripts loaded from the **1st part** of the mimetype, the one before the `/`.
Third and last pass: `FullTypes`, then `SubTypes`, then `Types`.
Beware, this is the widest pass: an `application-*` script is loaded for **every**
`application/*`, including `application/octet-stream` when the type is unknown. Check the file
content, not just its mimetype.

Nom attendu / Expected name : `<jeton>-<NNN>-<nom libre>`

Exemples / Examples :

    video-999-all                ->  video/*
    application-010-mkv-cover    ->  application/*

`NNN` fixe la priorité dans la passe, du plus petit au plus grand.
`NNN` sets the priority within the pass, lowest first.

Un script placé ailleurs que dans le dossier de sa passe n'est pas chargé.
A script placed outside the folder of its pass is not loaded.
