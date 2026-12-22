#!/bin/bash

##############################
## Version 0.3 - 2026/12/22 ##
##############################
# Compilation et installation d'une libKF6KIOGui patchée pour les vignettes de dossiers.
#
# Depuis KIO 6.33, FilePreviewJob dessine lui-même l'icône de dossier du thème sous la vignette
# de TOUT plugin gérant inode/directory :
#  - avec le cache (cas de Dolphin), la vignette est remplacée par une image vide => échec ;
#  - sans le cache, l'icône du thème apparaît autour de l'image du plugin.
# Le patch réserve ce mode au seul plugin directorythumbnail, comme avant pour les autres.
#
# Utilisation :
#  kio-patch.sh               Compile et installe la bibliothèque patchée (sudo pour l'installation)
#  kio-patch.sh --build-only  Compile seulement, la bibliothèque reste dans le dossier de travail
#  kio-patch.sh --restore     Remet la bibliothèque d'origine sauvegardée
#  kio-patch.sh --check       Vérifie si le patch est en place, sans sudo ni réseau. Code retour :
#                             0 = rien à faire, 1 = patch à (ré)installer, 2 = vérification impossible
#
# À relancer après chaque mise à jour de kf6-kio, tant que KDE n'a pas intégré la correction.


# Arrêt à la première erreur, y compris dans les pipes
set -o pipefail

# Dossier du script, pour retrouver le patch
ScriptFolder="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
PatchFile="${ScriptFolder}/kio-folder-thumbnails.patch"

# Action demandée
Action="${1:-install}"
case "${Action}" in
    install|--build-only|--restore|--check) ;;
    *) echo "Usage: ${0##*/} [--build-only|--restore|--check]"; exit 2 ;;
esac

# Code retour des erreurs : avec --check, 1 est réservé au patch à réinstaller
ErrorCode=1
[[ "${Action}" == "--check" ]] && ErrorCode=2


#################
## Fonctions ##
#################
function Error
{
    echo -e "\e[1;31m${1}\e[0m" >&2
    exit "${ErrorCode}"
}

function Info
{
    echo -e "\n\e[1;34m${1}\e[0m"
}

# Déplace la sauvegarde de la version 0.1 hors du dossier des bibliothèques
function MoveOldBackup
{
    [[ -f "${OldBackupLib}" ]] || return 0

    sudo mkdir -p "${BackupFolder}" && sudo mv "${OldBackupLib}" "${BackupLib}" \
        || Error "Cannot move ${OldBackupLib} to ${BackupFolder}."
    echo "Old backup moved: ${BackupLib}"
}

# Le lien utilisé par les programmes doit désigner la bibliothèque du système
function LinkIsCorrect
{
    [[ "$(readlink -f "${SystemLink}")" == "$(readlink -f "${SystemLib}")" ]]
}

# Met à jour le lien libKF6KIOGui.so.6 et vérifie qu'il désigne bien la bibliothèque du système
function UpdateLink
{
    sudo ldconfig || Error "ldconfig failed."

    LinkIsCorrect || Error "${SystemLink} points to $(readlink -f "${SystemLink}") instead of ${SystemLib}."
}


#################################
## Bibliothèque du système ##
#################################
# Version de kf6-kio installée, sans le suffixe de la distribution : 6.33.0-0zneon+... => 6.33.0
PackageVersion=$(dpkg-query -W -f='${Version}' kf6-kio 2>/dev/null) || Error "The kf6-kio package is not installed."
KioVersion="${PackageVersion%%-*}"
KioVersion="${KioVersion#*:}"

# Bibliothèque installée par le paquet
SystemLib=$(dpkg -L kf6-kio | grep -m1 "/libKF6KIOGui\.so\.${KioVersion}$")
[[ -f "${SystemLib}" ]] || Error "libKF6KIOGui.so.${KioVersion} not found in the kf6-kio package."

# Lien chargé par les programmes
SystemLink="${SystemLib%/*}/libKF6KIOGui.so.6"

# Sauvegarde de la bibliothèque d'origine, surtout PAS dans le dossier des bibliothèques :
# ldconfig y ferait pointer libKF6KIOGui.so.6 sur la sauvegarde (.orig est vu comme plus récent)
BackupFolder="/var/backups/keneric-kio-patch"
BackupLib="${BackupFolder}/${SystemLib##*/}"

# Emplacement de la sauvegarde de la version 0.1 du script, à déplacer
OldBackupLib="${SystemLib}.orig"

echo "kf6-kio version : ${PackageVersion} (KIO ${KioVersion})"
echo "System library  : ${SystemLib}"


#######################
## Vérification ##
#######################
if [[ "${Action}" == "--check" ]]
then
    # Le bug n'existe que depuis KIO 6.33
    if dpkg --compare-versions "${KioVersion}" lt 6.33
    then
        echo "OK: KIO ${KioVersion} does not need the patch."
        exit 0
    fi

    # Somme de contrôle de la bibliothèque fournie par le paquet
    PackageSum=$(dpkg-query --control-show kf6-kio md5sums | awk -v Lib="${SystemLib#/}" '$2 == Lib { print $1 }')
    SystemSum=$(md5sum < "${SystemLib}") || Error "Cannot read ${SystemLib}."
    SystemSum="${SystemSum%% *}"
    [[ -n "${PackageSum}" ]] || Error "No checksum for ${SystemLib} in the kf6-kio package."

    # Bibliothèque identique à celle du paquet : une mise à jour a écrasé le patch
    if [[ "${SystemSum}" == "${PackageSum}" ]]
    then
        echo "Patch needed: the original library is installed."
        exit 1
    fi

    if ! LinkIsCorrect
    then
        echo "Patch needed: ${SystemLink} does not point to the patched library."
        exit 1
    fi

    echo "OK: the patched library is in use."
    exit 0
fi


#######################
## Restauration ##
#######################
if [[ "${Action}" == "--restore" ]]
then
    MoveOldBackup
    [[ -f "${BackupLib}" ]] || Error "No backup found (${BackupLib}). Use 'sudo apt reinstall kf6-kio' instead."

    Info "Restoring the original library..."
    sudo install -m 644 "${BackupLib}" "${SystemLib}" && sudo rm "${BackupLib}" || Error "Restoration failed."
    UpdateLink

    echo "Done. Restart Dolphin (killall dolphin) or your session to use it."
    exit 0
fi


##########################
## Dossier de travail ##
##########################
# Hors du dépôt git, supprimé en fin de script sauf en --build-only
WorkFolder="${TMPDIR:-/tmp}/keneric-kio-patch-${KioVersion}"
rm -rf "${WorkFolder}"
mkdir -p "${WorkFolder}" || Error "Cannot create ${WorkFolder}."

[[ "${Action}" != "--build-only" ]] && trap 'rm -rf "${WorkFolder}"' EXIT


###################
## Sources ##
###################
Info "Downloading the KIO ${KioVersion} sources..."
git clone -q -c advice.detachedHead=false --depth 1 --branch "v${KioVersion}" \
    https://invent.kde.org/frameworks/kio.git "${WorkFolder}/src" || Error "Cannot download the v${KioVersion} sources."

Info "Applying the patch..."
# Si le patch ne s'applique plus : KDE a corrigé le bug ou modifié ce code, il faut vérifier
if ! git -C "${WorkFolder}/src" apply --check "${PatchFile}" 2>/dev/null
then
    if git -C "${WorkFolder}/src" apply --check --reverse "${PatchFile}" 2>/dev/null
    then
        Error "KIO ${KioVersion} already contains this fix, the patch is no longer needed."
    fi
    Error "The patch does not apply to KIO ${KioVersion}: the code has changed, the patch must be updated."
fi
git -C "${WorkFolder}/src" apply "${PatchFile}" || Error "Cannot apply the patch."


######################
## Compilation ##
######################
# Seule KIOGui est utile : pas d'outils de doc ni de worker d'aide (libxml2/libxslt non requis)
# SKIP_RPATH : sinon la bibliothèque installée chercherait ses dépendances dans le dossier de travail
# Dépendance de compilation souvent absente : kf6-kded-dev
Info "Configuring..."
cmake -S "${WorkFolder}/src" -B "${WorkFolder}/build" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DCMAKE_SKIP_RPATH=ON \
    -DKIOGUI_ONLY=ON \
    -DBUILD_TESTING=OFF \
    -DBUILD_DESIGNERPLUGIN=OFF \
    -DBUILD_QCH=OFF \
    -DCMAKE_DISABLE_FIND_PACKAGE_KF6DocTools=ON > "${WorkFolder}/cmake.log" 2>&1 \
    || Error "Configuration failed, see ${WorkFolder}/cmake.log (missing package? e.g. kf6-kded-dev)."

Info "Building libKF6KIOGui (a few minutes)..."
cmake --build "${WorkFolder}/build" --target KF6KIOGui -j"$(nproc)" > "${WorkFolder}/build.log" 2>&1 \
    || Error "Build failed, see ${WorkFolder}/build.log."

BuiltLib="${WorkFolder}/build/bin/libKF6KIOGui.so.${KioVersion}"
[[ -f "${BuiltLib}" ]] || Error "Built library not found: ${BuiltLib}."

# Suppression des symboles de débogage pour retrouver une taille normale
strip --strip-unneeded "${BuiltLib}" || Error "strip failed."

if [[ "${Action}" == "--build-only" ]]
then
    echo -e "\nPatched library: ${BuiltLib}"
    echo "Test without installing: LD_LIBRARY_PATH=${BuiltLib%/*} dolphin"
    exit 0
fi


######################
## Installation ##
######################
Info "Installing (sudo)..."

MoveOldBackup

# La sauvegarde n'est faite qu'une fois : relancer le script ne doit pas écraser l'original
if [[ ! -f "${BackupLib}" ]]
then
    sudo mkdir -p "${BackupFolder}" && sudo cp -a "${SystemLib}" "${BackupLib}" || Error "Cannot back up ${SystemLib}."
    echo "Original library saved: ${BackupLib}"
fi

# install crée un nouveau fichier : les programmes en cours gardent l'ancienne version en mémoire
sudo install -m 644 "${BuiltLib}" "${SystemLib}" || Error "Installation failed."
UpdateLink

echo -e "\nDone. Restart Dolphin (killall dolphin) or your session to use the patched library."
echo "A kf6-kio update will restore the original library: run this script again if the bug is not fixed upstream."
