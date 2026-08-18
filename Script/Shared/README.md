# Shared

**FR** — Code partagé par plusieurs passes. Ce dossier n'est **jamais parcouru** par keneric :
un fichier posé ici ne s'exécute pas tout seul. Aucune convention de nommage, puisque rien ne
le sélectionne par motif.

**EN** — Code shared by several passes. This folder is **never scanned** by keneric: a file
dropped here does not run on its own. No naming convention, since nothing selects it by pattern.

Utilisation / Usage — depuis un script de passe :

    source "${ExecFolder}/Shared/mkv-cover"

Exemple / Example : `SubTypes/x-matroska-010-mkv-cover` et `Types/application-010-mkv-cover`
sourcent tous deux `Shared/mkv-cover`. Seul le second vérifie la signature EBML du fichier,
parce que seul lui est chargé pour des mimetypes qui ne garantissent pas un mkv.

**Piège / Gotcha** — un `return` dans un script de `Shared/` rend la main au script qui l'a
sourcé, pas à keneric. Ne placez donc rien après le `source` dans le script appelant.
A `return` in a `Shared/` script hands control back to the sourcing script, not to keneric.
So put nothing after the `source` in the calling script.
