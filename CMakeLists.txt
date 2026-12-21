cmake_minimum_required(VERSION 3.16)
project(keneric)

#set(QT_MIN_VERSION "5.15.2")
set(QT_MIN_VERSION "6.0.0")

#set(KF_MIN_VERSION "5.92.0")
set(KF_MIN_VERSION "6.0.0")

#set(KDE_COMPILERSETTINGS_LEVEL "5.82")
set(KDE_COMPILERSETTINGS_LEVEL "6")

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(ECM ${KF_MIN_VERSION} REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})

include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(FeatureSummary)
include(ECMDeprecationSettings)

find_package(Qt${QT_MAJOR_VERSION} ${QT_MIN_VERSION} CONFIG REQUIRED COMPONENTS Gui)
find_package(KF${QT_MAJOR_VERSION} ${KF_MIN_VERSION} REQUIRED COMPONENTS KIO)

#kcoreaddons_add_plugin(keneric INSTALL_NAMESPACE "kf${QT_MAJOR_VERSION}/thumbcreator")

kcoreaddons_add_plugin(keneric
    INSTALL_NAMESPACE "kf${QT_MAJOR_VERSION}/thumbcreator"
    SOURCES keneric.cpp
)

target_sources(keneric PRIVATE
    keneric.cpp
)

target_link_libraries(keneric
    KF${QT_MAJOR_VERSION}::KIOGui
    KF${QT_MAJOR_VERSION}::KIOWidgets
    Qt::Gui
)



install(FILES org.kde.keneric.metainfo.xml
        DESTINATION ${KDE_INSTALL_METAINFODIR})

# Installation de l'icone
install(FILES keneric.png
        DESTINATION /usr/share/icons/hicolor/256x256/apps/)

# Installation de keneric et ses scripts
# Les scripts de dispatch (FullTypes/, SubTypes/, Types/, Shared/) sont sourcés par
# keneric, ils n'ont pas besoin du bit d'exécution.
install(DIRECTORY Script/
        DESTINATION /usr/share/keneric
        FILES_MATCHING PATTERN "*")

# keneric est le point d'entrée : lui seul doit être exécutable (PROGRAMS = 755)
install(PROGRAMS Script/keneric
        DESTINATION /usr/share/keneric)

# Chaque service a son dossier Services/<Service>/ : ses scripts keneric-* et son .desktop
# y sont regroupés, mais s'installent à plat dans leurs dossiers respectifs
file(GLOB KENERIC_SERVICE_SCRIPTS CONFIGURE_DEPENDS Services/*/keneric-*)
list(FILTER KENERIC_SERVICE_SCRIPTS EXCLUDE REGEX "\\.desktop$")
file(GLOB KENERIC_SERVICE_MENUS CONFIGURE_DEPENDS Services/*/*.desktop)

# Installation des scripts des services, en 755
install(PROGRAMS ${KENERIC_SERVICE_SCRIPTS}
        DESTINATION /usr/local/bin)

# Installation des menu services, en 755 : KDE6 exige qu'ils soient exécutables
install(PROGRAMS ${KENERIC_SERVICE_MENUS}
        DESTINATION /usr/share/kio/servicemenus)

# Installation du fichier de config
install(FILES conf/keneric.conf
        DESTINATION /etc/)

# Installation de la documentation
install(DIRECTORY docs/
        DESTINATION /usr/share/doc/keneric
        FILES_MATCHING PATTERN "*.pdf")

# Création du lien keneric dans /usr/local/bin
# file(CREATE_LINK) respecte DESTDIR : le lien atterrit dans la fausse racine lors de
# la génération du paquet, et dans / lors d'un vrai make install.
install(CODE "file(CREATE_LINK /usr/share/keneric/keneric \"\$ENV{DESTDIR}/usr/local/bin/keneric\" SYMBOLIC)")

feature_summary(WHAT ALL INCLUDE_QUIET_PACKAGES FATAL_ON_MISSING_REQUIRED_PACKAGES)
