# Script

## Version Française :
### Présentation :
Ce dossier contient les scripts de génération des vignettes, installés dans `/usr/share/keneric/`.

`keneric` est le point d'entrée : le plugin l'exécute, puis il charge les scripts de chaque passe.

### Contenu :
| Dossier | Rôle | Détail |
|---|---|---|
| `FullTypes/` | passe 1, mimetype complet | [FullTypes/README.md](FullTypes/README.md) |
| `SubTypes/` | passe 2, 2e partie du mimetype | [SubTypes/README.md](SubTypes/README.md) |
| `Types/` | passe 3, 1re partie du mimetype | [Types/README.md](Types/README.md) |
| `Shared/` | code partagé, jamais parcouru | [Shared/README.md](Shared/README.md) |
| `img/` | ressources utilisées par les scripts | |

### Fonctionnement :
Les passes sont parcourues dans l'ordre `FullTypes`, `SubTypes` puis `Types`, et s'arrêtent dès qu'une vignette est créée.

Un script placé ailleurs que dans le dossier de sa passe n'est pas chargé.

Documentation complète : [docs/KenericScripts.md](../docs/KenericScripts.md)


## English version:
### Presentation:
This folder contains the thumbnail generation scripts, installed in `/usr/share/keneric/`.

`keneric` is the entry point: the plugin runs it, then it loads the scripts of each pass.

### Contents:
| Folder | Role | Details |
|---|---|---|
| `FullTypes/` | pass 1, full mimetype | [FullTypes/README.md](FullTypes/README.md) |
| `SubTypes/` | pass 2, 2nd part of the mimetype | [SubTypes/README.md](SubTypes/README.md) |
| `Types/` | pass 3, 1st part of the mimetype | [Types/README.md](Types/README.md) |
| `Shared/` | shared code, never scanned | [Shared/README.md](Shared/README.md) |
| `img/` | resources used by the scripts | |

### How it works:
The passes are walked in the order `FullTypes`, `SubTypes` then `Types`, and stop as soon as a thumbnail is created.

A script placed outside the folder of its pass is not loaded.

Full documentation: [docs/KenericScripts.md](../docs/KenericScripts.md)
