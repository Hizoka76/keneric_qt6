# Scripts
## Version Française :
### Présentation :
Proposition d'un script **keneric** qui gérera les vignettes des vidéos, des mkv et des dossiers.
Ce script **keneric** source des sous-scripts pour faciliter son utilisation.

Voici ce que cela peut donner :

Pour les dossiers :

![Screenshot d'exemples de vignettes pour les dossiers.](readme_img/ScriptKenericDirectoryEg.png)

Pour les fichiers matroska (mkv) :

![Screenshot d'exemples de vignettes pour les fichier matroska.](readme_img/VideoMatroskaCover.png)

### Fonctionnement :
Tous les scripts doivent être dans un dossier du path : `echo $PATH`

Les scripts sont rangés par passe de chargement. Le dossier détermine quand le script est
chargé, le début du nom détermine à quel mimetype il s'applique :

| Dossier | Jeton attendu dans le nom | Exemple |
|---|---|---|
| `FullTypes/` | mimetype complet, `/` remplacé par `-` | `FullTypes/video-x-matroska-010-mkv-cover` |
| `SubTypes/` | 2ᵉ partie du mimetype | `SubTypes/x-matroska-010-mkv-cover` |
| `Types/` | 1ʳᵉ partie du mimetype | `Types/video-999-all` |
| `Shared/` | aucune convention | `Shared/mkv-cover` |

Les dossiers sont chargés dans l'ordre `FullTypes`, `SubTypes`, `Types`.

**Un script placé ailleurs que dans le dossier de sa passe n'est pas chargé.** En particulier,
un script laissé à la racine `/usr/share/keneric` est ignoré ; activez le log pour en être
averti.

`Shared/` contient du code partagé par plusieurs passes. Il n'est jamais parcouru : on y accède
par `source "${ExecFolder}/Shared/nom"` depuis un script de passe. Attention, un `return` dans
un script de `Shared/` rend la main au script appelant, pas à keneric : ne placez rien après le
`source`.

#### Ordre concret :
Dans les sous scripts proposés pour la gestion des dossiers, l'ordre sera donc :

 - SubTypes/directory-001-nokeneric : Recherche un fichier noKeneric dans le dossier.
 - SubTypes/directory-010-disk : Recherche un fichier disk dans le dossier.
 - SubTypes/directory-020-full : Recherche un fichier full dans le dossier.
 - SubTypes/directory-030-cover : Recherche un fichier cover dans le dossier.

Dans le cas des fichiers matroska (mkv) :

 - SubTypes/x-matroska-010-mkv-cover : Traitement des mkv identifiés par leur mimetype.
 - Types/application-010-mkv-cover : Traitement des mkv servis en application/*, vérifiés par leur signature EBML.
 - Shared/mkv-cover : Traitement mkv commun aux deux précédents.
 - Types/video-999-all : Traitement pour toutes les vidéos.

### Fonctionnement des sous-scripts :
Ils peuvent utiliser les fonctions partagées suivantes :

 - **Dependencies** : À utiliser pour vérifier des dépendances avant d'utiliser les commandes liées.
 - **SearchInFolder** : Utile pour la recherche d'un fichier dans un dossier
 - **LogFileMessage** : Fonction d'envoi de message au fichier log s'il est actif.
   - Ex de message : **LogFileMessage** "NoKeneric file found : ${Image}"
   - Ex de message d'erreur : convert ...  **|& LogFileMessage**

Ils peuvent utiliser les variables globales :

 - **FullName** : Adresse du fichier/dossier.
 - **MimeType** : Mimetype du fichier/dossier.
 - **ExportPicture** : Adresse de la vignette du fichier/dossier qui sera reprise par keneric.
 - **Thumb** : Nom de la vignette attendue
 - **ExecFolder** : Dossier du script keneric.
 - **LogRedirection** : Sorite des retours des messages log.

Toujours déclarer les variables (avec leurs valeurs par défaut) avant de les tester afin d'éviter qu'un précédent sous-script ait créé des variables portant le même nom.

Un `return` est autorisé : il signifie la fin de ce script, avec retour à l'appelant. C'est
`exit` qui est interdit, car il termine keneric en sautant `EndOfScript`, donc en perdant les
messages de log et le nettoyage de la vignette vide.
Un sous-script ayant créé la vignette doit l'avoir exportée vers **${ExportPicture}** et faire un **ThumbCreated=1** afin de terminer le script keneric.

## English version:
### Presentation:
Proposal for a **keneric** script to manage thumbnails for videos, mkv and folders.
This **keneric** script sources sub-scripts to facilitate its use.

Here's how it looks:

For folders :

![Screenshot of sample thumbnails for directories.](readme_img/ScriptKenericDirectoryEg.png)

For matroska files (mkv) :

![Screenshot of sample thumbnails for matroska files.](readme_img/VideoMatroskaCover.png)

### Introducing :
All scripts must be in a path folder: `echo $PATH`

Scripts are sorted by loading pass. The folder decides when the script is loaded, the start of
the name decides which mimetype it applies to:

| Folder | Token expected in the name | Example |
|---|---|---|
| `FullTypes/` | full mimetype, `/` replaced by `-` | `FullTypes/video-x-matroska-010-mkv-cover` |
| `SubTypes/` | 2nd part of the mimetype | `SubTypes/x-matroska-010-mkv-cover` |
| `Types/` | 1st part of the mimetype | `Types/video-999-all` |
| `Shared/` | no convention | `Shared/mkv-cover` |

Folders are loaded in the order `FullTypes`, `SubTypes`, `Types`.

**A script placed outside the folder of its pass is not loaded.** In particular, a script left
in the root `/usr/share/keneric` is ignored; enable the log to be warned about it.

`Shared/` holds code shared by several passes. It is never scanned: reach it with
`source "${ExecFolder}/Shared/name"` from a pass script. Beware, a `return` in a `Shared/`
script hands control back to the calling script, not to keneric: put nothing after the
`source`.

#### Realistic order :
For example, in the sub-scripts proposed for folder management, the order will be:

 - SubTypes/directory-001-nokeneric: Searches for a noKeneric file in the folder.
 - SubTypes/directory-010-disk: Searches for a disk file in the folder.
 - SubTypes/directory-020-full: Search for a full file in the folder.
 - SubTypes/directory-030-cover: Searches for a cover file in the folder.

In the case of matroska (mkv) files:

 - SubTypes/x-matroska-010-mkv-cover: Processing for mkv identified by their mimetype.
 - Types/application-010-mkv-cover: Processing for mkv served as application/*, verified by their EBML signature.
 - Shared/mkv-cover: mkv processing shared by the two above.
 - Types/video-999-all: Processing for all videos.

### Sub-scripts explanation:
They can use shared functions:

 - **Dependencies**: Use to check dependencies before using linked commands.
 - **SearchInFolder**: Useful for searching for a file in a folder.
 - **LogFileMessage**: Sends a message to the log file if it is active.
    - Example message: **LogFileMessage** "NoKeneric file found: ${Image}".
    - Example of error message: convert ...  **|& LogFileMessage**

They can use the global variables :

 - **FullName**: File/folder address.
 - **MimeType**: Mimetype of the file/folder.
 - **ExportPicture**: Address of the file/folder thumbnail to be exported by keneric.
 - **Thumb**: Name of the expected thumbnail.
 - **ExecFolder**: Folder of the keneric script.
 - **LogRedirection**: Output of log message returns.

Always declare variables (with their default values) before testing them, to avoid a previous script having created variables with the same name.

A `return` is allowed: it means the end of this script, returning to the caller. It is `exit`
that is forbidden, because it terminates keneric by skipping `EndOfScript`, thereby losing the
log messages and the empty-thumbnail cleanup.
A script that has created the thumbnail must have exported it to **${ExportPicture}** and done a **ThumbCreated=1** in order to terminate the keneric script.
