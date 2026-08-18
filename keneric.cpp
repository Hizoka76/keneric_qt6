//    Copyright (C) 2015 Rog131 <samrog131@hotmail.com>
//
//    This program is free software; you can redistribute it and/or modify
//    it under the terms of the GNU General Public License as published by
//    the Free Software Foundation; either version 3 of the License, or
//    (at your option) any later version.
//
//    This program is distributed in the hope that it will be useful,
//    but WITHOUT ANY WARRANTY; without even the implied warranty of
//    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//    GNU General Public License for more details.
//
//    You should have received a copy of the GNU General Public License
//    along with this program; if not, write to the Free Software
//    Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA  02111-1307  USA


// https://specifications.freedesktop.org/thumbnail-spec/thumbnail-spec-latest.html


// v26-08-16 by Terence Belleguic
//  Fix: QFile::remove(protoThumbnail) sorti de la branche !previewImage.isNull(),
//       la vignette temporaire est supprimée quel que soit le résultat du chargement

// v24-04-06 by Terence Belleguic
//  Added: DebugMode

// v24-04-04 by Terence Belleguic
//  Updated: Config file patched
//  Added: separate pathURL and pathURLWithFile

// 2024/03/24 - v0.8 by Terence Belleguic
//  Updated: Replace ThumbCreator with ThumbnailRequest for Qt6

// 2023/12/09 - v0.7 by Terence Belleguic
//  Added and removed: Add path command : ~/.local/bin/

// 2023/12/09 - v0.6 by Terence Belleguic
//  Added and removed: Log file created in tmp folder.

// 2022/01/23 - v0.5 by Terence Belleguic
//  Added: Load of the thumbnail if exists.

// 2022/01/18 - v0.4 by Terence Belleguic
//  Added: Use of a conf file.
//  Updated: The temp thumbnail name is now the md5 hash of the final thumbnail file.
//  Updated: The executed script was renamed from stripPicture to keneric.

// Optimisations :
//  Fix: QImage img locale masquait la variable parente (shadowing)
//  Fix: QUrl(path) remplacé par QUrl::fromLocalFile(path)
//  Fix: QProcess::waitForFinished() limité à 5000ms pour éviter un gel indéfini
//  Fix: QMimeDatabase déclarée static pour éviter le rechargement à chaque appel
//  Fix: Variable slash remplacée par QLatin1Char('/')


#include "keneric.h"

#include <QDir>
#include <QFile>
#include <QUrl>
#include <QImage>
#include <QProcess>
#include <QMimeType>
#include <QMimeDatabase>
#include <QStandardPaths>
#include <QCryptographicHash>
#include <QSettings>
#include <QTextStream>

#include <QImageReader>

#include <KPluginFactory>


K_PLUGIN_CLASS_WITH_JSON(Keneric, "kenericthumbnail.json")

Keneric::Keneric(QObject *parent, const QVariantList &args)
    : KIO::ThumbnailCreator(parent, args)
{
}

Keneric::~Keneric()
{
}


// Fonction de création et de mise à jour du fichier log
void writeToLogFile(const QStringList &content) {
    // Fichier log
    QFile logFile(QStringLiteral("/tmp/KenericCpp.log"));

    // Ouverture du fichier en mode ajout
    if (logFile.open(QIODevice::Append | QIODevice::Text)) {
        QTextStream stream(&logFile);

        stream << QStringLiteral("\n-------\n");

        // Ajout des éléments 1 à 1 dans le stream
        for (const QString &element : content) {
            stream << element;
        }

        // Fermeture du fichier
        logFile.close();
    }
}


KIO::ThumbnailResult Keneric::create(const KIO::ThumbnailRequest &request)
{
    // Fichier Log
    bool debugMode = false;
    QStringList debugContent;

    // Fichier pour lequel il faut une vignette
    QString path = request.url().toLocalFile();

    // FIX: utilisation de fromLocalFile() pour une construction correcte de l'URL
    // même si path contient des caractères spéciaux
    QUrl pathURL = QUrl::fromLocalFile(path);
    QUrl pathURLWithFile = QUrl::fromLocalFile(path);

    // FIX: QMimeDatabase déclarée static pour éviter le rechargement de la base
    // de données à chaque appel de create()
    static QMimeDatabase db;
    QMimeType mime = db.mimeTypeForFile(path);
    QStringList mimeInfos = mime.name().split(QLatin1Char('/'));

    // Encodage de l'adresse
    QByteArray pathURI = pathURLWithFile.toEncoded();

    // Hash de l'URI qui sera utilisé par le système
    QByteArray hashData = QCryptographicHash::hash(pathURI, QCryptographicHash::Md5);
    QString md5Hash = QString::fromUtf8(hashData.toHex());

    // Vignette finale
    QString pathThumb = QString(QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + QStringLiteral("/thumbnails/large/") + md5Hash + QStringLiteral(".png"));

    QImage img;

    // Si la vignette existe déjà, on la recharge directement
    // C'est le cas lorsqu'on survol un fichier pour afficher ses infos dans Dolphin
    if (QFile::exists(pathThumb))
    {
        // Chargement de la vignette existante
        QImageReader reader(pathThumb);

        // FIX: suppression du "QImage img" local qui masquait (shadowing) la variable
        // img déclarée plus haut, causant un comportement potentiellement indéfini
        img = reader.read();

        // Vérifier si le chargement a réussi
        if (!img.isNull())
        {
            // Le chargement a réussi, renvoyer l'image chargée
            return KIO::ThumbnailResult::pass(img);
        }
    }

    // CONFIG FILE //
    // Fichier de config
    QString settingsFile(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + QStringLiteral("/keneric.conf"));

    // Si le fichier de config existe
    if (QFile::exists(settingsFile))
    {
        // Chargement du fichier de config qui est créé si besoin
        QSettings settingsValues(settingsFile, QSettings::NativeFormat);

        // Mode debug, vu que l'info est dans general, il ne faut pas préciser le groupe
        if (settingsValues.contains(QStringLiteral("debugMode")))
        {
            debugMode = settingsValues.value(QStringLiteral("debugMode")).toBool();
        }

        // Texte de debug
        if (debugMode)
        {
            debugContent << QStringLiteral("File : ") << path << QStringLiteral("\n");
            debugContent << QStringLiteral("File Mimetype : ") << mime.name() << QStringLiteral("\n");
        }

        // Si le md5Hash est présent dans le groupe icons du fichier de config
        if (settingsValues.contains(QStringLiteral("icons/") + md5Hash))
        {
            // Texte de debug
            if (debugMode)
            {
                debugContent << QStringLiteral("File have its md5Hash in icons group : ") << QStringLiteral("icons/") + md5Hash << QStringLiteral("\n");
            }

            // Adresse de l'image
            QString imageURL = settingsValues.value(QStringLiteral("icons/") + md5Hash).toString();

            if (QFile::exists(imageURL))
            {
                // Texte de debug
                if (debugMode)
                {
                    debugContent << QStringLiteral("ImageURL exists for this icon.") << imageURL << QStringLiteral("\n");
                }

                // Chargement de l'image temporaire en mémoire
                QImage previewImage(imageURL);

                // Redimensionnement de l'image temporaire chargée en mémoire
                img = previewImage.scaled(256, 256, Qt::KeepAspectRatio, Qt::SmoothTransformation);

                // Ne valide que si l'image n'est pas vide
                if (!img.isNull())
                {
                    // Texte de debug
                    if (debugMode)
                    {
                        debugContent << QStringLiteral("ImageURL is not null, end") << QStringLiteral("\n");
                        writeToLogFile(debugContent);
                    }

                    return KIO::ThumbnailResult::pass(img);
                }

                // Texte de debug
                else if (debugMode)
                {
                    debugContent << QStringLiteral("ImageURL is null") << QStringLiteral("\n");
                }
            }

            // Texte de debug
            else if (debugMode)
            {
                debugContent << QStringLiteral("ImageURL doesn't exists for this icon.") << imageURL << QStringLiteral("\n");
            }
        }

        // Liste des groupes
        QStringList settingsGroups = settingsValues.childGroups();

        // Texte de debug
        if (debugMode)
        {
            debugContent << QStringLiteral("Settings groups : ") << QStringLiteral("\n");

            for (const QString &group : settingsGroups)
            {
                debugContent << QStringLiteral(" - ") << group << QStringLiteral("\n");
            }
        }

        // Groupes testés (du plus spécifique au plus général)
        QStringList groupNames;
        groupNames << mimeInfos[1] << mimeInfos[0] << QStringLiteral("all");

        // Variables testées
        QStringList variableNames;
        variableNames << QStringLiteral("itemsAuthorized") << QStringLiteral("itemsProhibited");

        // FIX: QLatin1Char('/') utilisé à la place d'une QString slash dédiée
        // plus idiomatique en Qt et évite une allocation inutile

        // Variable donnant le dessus de itemsAuthorized sur itemsProhibited
        bool ItemAuthorized = false;

        for (const QString &groupName : groupNames)
        {
            // Si le fichier de config ne contient pas le groupe
            if (!settingsGroups.contains(groupName))
            {
                continue;
            }

            // Texte de debug
            if (debugMode)
            {
                debugContent << QStringLiteral("The group name exists in the settings file : ") << groupName << QStringLiteral("\n");
            }

            // Si le groupe est présent
            for (const QString &variableName : variableNames)
            {
                // FIX: QLatin1Char('/') à la place de la variable slash
                if (!settingsValues.contains(groupName + QLatin1Char('/') + variableName))
                {
                    continue;
                }

                // Liste des dossiers
                QStringList folders;

                if (settingsValues.value(groupName + QLatin1Char('/') + variableName).metaType().id() == QMetaType::QStringList)
                {
                    folders = settingsValues.value(groupName + QLatin1Char('/') + variableName).toStringList();
                }

                else if (settingsValues.value(groupName + QLatin1Char('/') + variableName).metaType().id() == QMetaType::QString)
                {
                    folders << settingsValues.value(groupName + QLatin1Char('/') + variableName).toString();
                }

                // Texte de debug
                if (debugMode)
                {
                    debugContent << QStringLiteral("The key exists in the settings file : ") << groupName + QLatin1Char('/') + variableName << QStringLiteral("\n");
                    debugContent << QStringLiteral("Folders : ") << QStringLiteral("\n");

                    for (const QString &folder : folders)
                    {
                        debugContent << QStringLiteral(" - ") << folder << QStringLiteral("\n");
                    }
                }

                // S'il y a la clé itemsAuthorized
                if (variableName == QStringLiteral("itemsAuthorized"))
                {
                    // Variable bloquante
                    bool Stop = true;

                    // Pour chaque dossier à scanner / pour chaque valeur de la clé
                    for (const QString &folder : folders)
                    {
                        // Débloque la variable si l'élément travaillé est l'enfant de l'élément ou est l'élément lui-même
                        QUrl folderURL = QUrl::fromLocalFile(folder);
                        if (folderURL.isParentOf(pathURL) || folderURL == pathURL)
                        {
                            // Texte de debug
                            if (debugMode)
                            {
                                debugContent << QStringLiteral("This file is authorized") << QStringLiteral("\n");
                            }

                            Stop = false;
                            ItemAuthorized = true;
                            break;
                        }
                    }

                    // Arrêt de la fonction si l'élément n'est pas autorisé
                    if (Stop)
                    {
                        // Texte de debug
                        if (debugMode)
                        {
                            debugContent << QStringLiteral("This file is not authorized, end") << QStringLiteral("\n");
                            writeToLogFile(debugContent);
                        }

                        return KIO::ThumbnailResult::fail();
                    }
                }

                // S'il y a la clé itemsProhibited
                else if (variableName == QStringLiteral("itemsProhibited"))
                {
                    // Pour chaque dossier à ne pas scanner / pour chaque valeur de la clé
                    for (const QString &folder : folders)
                    {
                        // Arrêt de la fonction si l'élément travaillé est l'enfant de l'élément ou l'élément lui-même
                        QUrl folderURL = QUrl::fromLocalFile(folder);
                        if ((folderURL.isParentOf(pathURL) || folderURL == pathURL) && !ItemAuthorized)
                        {
                            // Texte de debug
                            if (debugMode)
                            {
                                debugContent << QStringLiteral("This file is prohibited, end") << QStringLiteral("\n");
                                writeToLogFile(debugContent);
                            }

                            return KIO::ThumbnailResult::fail();
                        }
                    }
                }
            }

            // Arrêt de la boucle si on avait un groupe correspondant
            if (ItemAuthorized)
            {
                // Texte de debug
                if (debugMode) {
                    debugContent << QStringLiteral("This file is authorized, break of the loop") << QStringLiteral("\n");
                }

                break;
            }
        }
    }
    // CONFIG FILE FIN //


    // Dossier temporaire dans lequel le script keneric devra déposer la vignette
    QString kenericDirectory(QStandardPaths::writableLocation(QStandardPaths::TempLocation) + QStringLiteral("/keneric/"));

    // Création du dossier temporaire si besoin, doit être sur le disque que le dossier des vignettes
    QDir directory(kenericDirectory);
    if (!directory.exists())
    {
        directory.mkpath(QStringLiteral("."));
    }

    // Vignette temporaire attendue par Keneric
    QString protoThumbnail(kenericDirectory + md5Hash);

    // Nom du programme appelé qui doit créé la vignette temporaire
    QString program = QStringLiteral("keneric");

    // Arguments qui seront donnés au programme ci-dessus
    QStringList arguments;
    arguments << path << mime.name() << protoThumbnail;

    // Texte de debug
    if (debugMode)
    {
        debugContent << QStringLiteral("Launch of the keneric script") << QStringLiteral("\n");
        debugContent << QStringLiteral("Keneric temporary directory : ") << kenericDirectory << QStringLiteral("\n");
        debugContent << QStringLiteral("Thumb temporary : ") << protoThumbnail << QStringLiteral("\n");
    }

    // Exécution du script avec les arguments puis attente de sa fin d'exécution avec un parent vide
    // FIX: timeout de 5000ms pour éviter un gel indéfini si le script externe se bloque
    QProcess startAction;
    startAction.start(program, arguments);
    startAction.waitForFinished(5000);

    // Si le script a bien créé l'image temporaire
    QFile thumbnailFile(protoThumbnail);
    if (thumbnailFile.exists())
    {
        // Texte de debug
        if (debugMode)
        {
            debugContent << QStringLiteral("Thumb temporary exists") << QStringLiteral("\n");
        }

        // Chargement de l'image temporaire en mémoire
        QImage previewImage(protoThumbnail);

        // Suppression de l'image temporaire : elle est désormais chargée en mémoire, et un
        // fichier vide ou illisible ne doit pas rester derrière nous dans le dossier temporaire
        QFile::remove(protoThumbnail);

        // Vérifie que l'image n'est pas vide
        if (!previewImage.isNull())
        {
            // Redimensionnement de l'image temporaire chargée en mémoire
            img = previewImage.scaled(256, 256, Qt::KeepAspectRatio, Qt::SmoothTransformation);

            // Texte de debug
            if (debugMode)
            {
                debugContent << QStringLiteral("Thumb temporary is not null, end") << QStringLiteral("\n");
                writeToLogFile(debugContent);
            }

            return KIO::ThumbnailResult::pass(img);
        }

        // Texte de debug
        else if (debugMode)
        {
            debugContent << QStringLiteral("Thumb temporary is null, end") << QStringLiteral("\n");
            writeToLogFile(debugContent);
        }
    }

    // Texte de debug
    else if (debugMode)
    {
        debugContent << QStringLiteral("Thumb temporary doesn't exists, end") << QStringLiteral("\n");
        writeToLogFile(debugContent);
    }

    return KIO::ThumbnailResult::fail();
}

#include "keneric.moc"
