#!/bin/bash

function Packages()
{
# Liste des paquets
DpkgList=$(dpkg -l)

# Installation des paquets
for Paquet in "${@}"
do
    # S'il y a un paquet ou un autre
    if [[ "${Paquet}" == *"|"* ]]
    then
        # Teste chaque paquet
        for SubPaquet in ${Paquet//|/ }
        do
            # Si un paquet est installé, on s'arrête là
            grep -qE "^ii  ${SubPaquet}[[:space:]]" <<< "${DpkgList}" && return 0
        done
    fi

    # Installation du 1er paquet
    if ! grep -qE "^ii  ${Paquet%%|*}[[:space:]]" <<< "${DpkgList}"
    then
        echo -e "${BLEUFONCE}Installation de ${Paquet%%|*}\n${RAZ}"
        sudo apt-get -qy install ${Paquet%%|*}
    fi
done

# Liste des paquets
DpkgList=$(dpkg -l)

# Vérification de l'installation des paquets
for Paquet in "${@}"
do
    if ! grep -qE "^ii  ${Paquet%%|*}[[:space:]]" <<< "${DpkgList}"
    then
        echo -e "${ROUGE}${Paquet%%|*} non installé !${RAZ}"
        return 1
    fi
done

# Si tout est OK
return 0
}


# Vérification des dépendances et installation des paquets si besoin
echo -e "\nChecking and installation of the packages..."
Packages build-essential kf6-kio-dev kf6-kcoreaddons-dev kf6-kcoreaddons-dev cmake extra-cmake-modules

# Création du dossier de build
echo -e "\n(Remove and) Création of the build folder..."
rm -rf build &>/dev/null
mkdir build

# Préparation du build
echo -e "\nPreparation of the build..."
cmake -B build/

# Copie du dossier Services original
[[ ! -e "Services_original" ]] && mv "Services" "Services_original"

# Dossier Services
[[ -e "Services" ]] && rm -rf "Services"
mkdir -p "Services"/{Desktop,Scripts}

# Reprise des fichiers desktop
find "Services_original" -type f -iname "*.desktop" -exec cp {} "Services/Desktop" \;

# Reprise des fichiers sans extension
find "Services_original" -type f ! -name "*.*" -exec cp {} "Services/Scripts" \;

echo -e "\nWhat do you want?"
select Action in "Just compile" "Make install" "Create an debian package"
do
    case "${Action}" in
        "Just compile")
            # Lancement du build
            cmake --build build/

            break ;;

        "Make install")
            # Lancement du build
            cmake --build build/

            # installation des fichiers
            sudo cmake --install build/

            break ;;

        "Create an debian package")
            # Lancement du build
            cmake --build build/

            # Vérification de la présence de dpkg-shlibdeps
            Packages dpkg-dev

            # Version reprise de l'en-tête de Script/keneric
            [[ -f "Script/keneric" ]] && Version=$(sed -nE 's/^# v([0-9.]+) .*/\1/p' "Script/keneric" | head -1)
            [[ -z "${Version}" ]] && Version="0.0"

            # Révision debian, à incrémenter pour réempaqueter une même version de keneric
            Release="1"

            Arch=$(dpkg --print-architecture)
            Stage="${PWD}/build/stage"
            Deb="${PWD}/build/keneric_${Version}-${Release}_${Arch}.deb"

            # Installation dans une fausse racine : rien n'est écrit sur le système,
            # donc aucun sudo n'est nécessaire.
            echo -e "\nStaging of the files..."
            rm -rf "${Stage}"

            # Les execute_process du CMakeLists écrivent en dur dans / et échouent faute de
            # droits root. Leurs erreurs sont sans conséquence, le stage étant réparé juste
            # après : on les masque pour ne pas les confondre avec un véritable échec.
            StagingLog=$(DESTDIR="${Stage}" cmake --install build/ 2>&1 > /dev/null)
            StagingStatus=${?}

            if (( StagingStatus ))
            then
                echo -e "${ROUGE}Staging failed !${RAZ}"
                echo "${StagingLog}"
                break
            fi

            grep -vE "^(ln|chmod): " <<< "${StagingLog}" | grep -vE "^$"

            # Le CMakeLists du dépôt pose les droits et le lien via des execute_process
            # qui écrivent en dur dans / et ignorent DESTDIR : ils n'ont aucun effet sur
            # la fausse racine. On les rejoue donc ici, directement dans le stage.
            [[ -f "${Stage}/usr/share/keneric/keneric" ]] && chmod 755 "${Stage}/usr/share/keneric/keneric"

            # Les scripts des services doivent être exécutables. Le test ! -L évite de
            # suivre un lien symbolique et de modifier le vrai système par ricochet.
            for ServiceScript in "${Stage}/usr/local/bin/"*
            do
                [[ -f "${ServiceScript}" ]] && [[ ! -L "${ServiceScript}" ]] && chmod 755 "${ServiceScript}"
            done

            # Création du lien keneric dans /usr/local/bin
            if [[ -f "${Stage}/usr/share/keneric/keneric" ]] && [[ ! -e "${Stage}/usr/local/bin/keneric" ]]
            then
                mkdir -p "${Stage}/usr/local/bin"
                ln -sf "/usr/share/keneric/keneric" "${Stage}/usr/local/bin/keneric"
            fi

            # Reprise des licences si le dépôt en fournit
            if [[ -d "doc-pak" ]] && [[ -d "${Stage}/usr/share/doc/keneric" ]]
            then
                find "doc-pak" -maxdepth 1 -type f -exec cp {} "${Stage}/usr/share/doc/keneric/" \;
            fi

            # Calcul des dépendances réelles de la bibliothèque
            echo -e "\nComputation of the dependencies..."
            SoFile=$(find "${Stage}" -type f -name "keneric.so" | head -1)

            if [[ -n "${SoFile}" ]]
            then
                mkdir -p "build/shlibdeps/debian"
                printf 'Source: keneric\n\nPackage: keneric\nArchitecture: %s\nDescription: keneric\n' "${Arch}" > "build/shlibdeps/debian/control"
                Depends=$(cd "build/shlibdeps" && dpkg-shlibdeps -O --ignore-missing-info "${SoFile}" 2>/dev/null | sed -E 's/^shlibs:Depends=//')
            fi

            [[ -z "${Depends}" ]] && echo -e "${ROUGE}Dependencies could not be computed, the Depends field will be empty.${RAZ}"

            # Métadonnées du paquet
            mkdir -p "${Stage}/DEBIAN"

            {
                echo "Package: keneric"
                echo "Version: ${Version}-${Release}"
                echo "Section: libs"
                echo "Priority: optional"
                echo "Architecture: ${Arch}"
                [[ -n "${Depends}" ]] && echo "Depends: ${Depends}"
                echo "Recommends: imagemagick, mkvtoolnix, ffmpegthumbnailer, xclip, kdialog"
                echo "Installed-Size: $(du -sk --exclude=DEBIAN "${Stage}" | cut -f1)"
                echo "Maintainer: hizo@free.fr"
                echo "Description: keneric, a thumbnail generator for KDE6 plasma"
                echo " keneric is a thumbnail generator for KDE6 plasma that uses a script"
                echo " (bash or python) to create these thumbnails."
            } > "${Stage}/DEBIAN/control"

            # /etc/keneric.conf est un fichier de configuration : dpkg ne doit pas
            # écraser les modifications de l'utilisateur lors d'une mise à jour.
            [[ -f "${Stage}/etc/keneric.conf" ]] && echo "/etc/keneric.conf" > "${Stage}/DEBIAN/conffiles"

            # Création du fichier postinst
            cat << 'EOF' > "${Stage}/DEBIAN/postinst"
#!/bin/sh

set -e

for user in /home/*
do
    # Les comptes de service n'ont pas de dossier .config, les ignorer évite
    # un cp en échec qui laisserait le paquet en état half-configured.
    [ -d "${user}/.config" ] || continue

    if [ ! -e "${user}/.config/keneric.conf" ]
    then
        cp "/etc/keneric.conf" "${user}/.config/keneric.conf"
    fi
done
EOF

            # Création du fichier postrm
            cat << 'EOF' > "${Stage}/DEBIAN/postrm"
#!/bin/sh

set -e

if [ "${1}" = "purge" ]
then
    for user in /home/*
    do
        rm -fv "${user}/.config/keneric.conf"
    done
fi
EOF

            chmod 755 "${Stage}/DEBIAN/postinst" "${Stage}/DEBIAN/postrm"

            # Sommes de contrôle, les conffiles en sont exclus
            (cd "${Stage}" && find . -path "./DEBIAN" -prune -o -type f ! -path "./etc/keneric.conf" -print0 | xargs -0 md5sum | sed 's| \./| |' > "DEBIAN/md5sums")

            # Création du paquet, --root-owner-group évite d'avoir besoin de root
            echo -e "\nBuilding of the debian package..."
            rm -f "${Deb}"
            if dpkg-deb --build --root-owner-group "${Stage}" "${Deb}"
            then
                echo -e "\nPackage created: ${Deb}"
                echo -e "Install it with: sudo dpkg -i \"${Deb}\""
            else
                echo -e "${ROUGE}The debian package could not be created !${RAZ}"
            fi

            break ;;
    esac
done
