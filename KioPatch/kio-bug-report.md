Product: frameworks-kio
Component: Previews (or "general")
Version: 6.33.0 (kio-extras 26.12.0, Dolphin 26.12.0)

Title: Third-party folder thumbnailers broken since 6.33: cached previews fail, uncached ones get the theme folder icon drawn underneath

Description:
Commit 90bdfa09 ("FilePreviewJob: render folder icon job-side, to pick up app settings"),
together with kio-extras 26.12 whose thumbnail worker advertises "SupportsProvidedFolderIcon",
makes FilePreviewJob draw the theme folder icon itself and blit the worker's image onto it for
every item that is a directory. This "raw folder" mode only makes sense for the
directorythumbnail plugin, the only one that knows how to render folder contents without the
folder icon (via the rawFolderPhysicalWidth/Height metadata). It is however applied to any
plugin handling inode/directory, which breaks third-party folder thumbnailers in two ways.

1) Cached previews always fail (plugins with "CacheThumbnail": true)

In createThumbnail(), m_folderPreviewBaseLayer is only prepared when the thumbnail is NOT saved:

    if (save) {
        thumb_width = thumb_height = m_cacheSize;
    } else if (isRawFolderThumbCapableWorker() && m_fileItem.isDir()) {
        m_folderPreviewBaseLayer = QIcon::fromTheme(...).pixmap(...).toImage();
        ...
    }

but slotThumbData() composes for every folder:

    if (isRawFolderThumbCapableWorker() && m_fileItem.isDir()) {
        QPainter p;
        p.begin(&m_folderPreviewBaseLayer);   // null QImage when save == true
        p.drawImage(0, 0, thumb);
        p.end();
        thumb = m_folderPreviewBaseLayer;     // valid thumbnail replaced by a null image
    }

With PreviewJob::ScaledAndCached (Dolphin's default) the valid image returned by the plugin is
replaced by a null image and the job emits failed(): Dolphin shows the plain folder icon.
directorythumbnail itself is not affected since it has "CacheThumbnail": false.

2) Uncached previews get the theme folder icon underneath

A plugin rendering the complete folder appearance (e.g. a DVD case or a poster replacing the
folder icon, typically not square) now ends up drawn at (0, 0) over the theme folder icon, which
stays visible around it. Third-party plugins are not told about the raw mode
(ThumbnailRequest carries no rawFolderPhysicalWidth/Height), so they cannot adapt.

Steps to reproduce:
1. Install a thumbnailer plugin handling inode/directory with "CacheThumbnail": true
   (here the third-party plugin "keneric", which returns a poster image for a folder).
2. Remove the folder's thumbnail from ~/.cache/thumbnails and browse its parent in Dolphin,
   or run a KIO::PreviewJob on it with the default scale type.
3. failed() is emitted although the plugin returned a valid image (checked with plugin-side
   logging). With setScaleType(PreviewJob::Scaled), a preview is generated but shows the theme
   folder icon around the plugin's image, which is stuck in the top-left corner.

Expected: as before 6.33, the plugin's image is used as is, cached or not.

Proposed fix (tested on 6.33.0, patch attached): only use the raw folder mode for the
directorythumbnail plugin, prepare the base layer in the cached case too, and never compose onto
a null base layer.

--- a/src/gui/filepreviewjob.cpp
+++ b/src/gui/filepreviewjob.cpp
@@ static bool isRawFolderThumbCapableWorker()
     return isCapable;
 }
 
+// Only the directorythumbnail plugin, handled by the thumbnail worker itself, knows how to render
+// raw folder contents without the folder icon. Any other plugin handling inode/directory renders
+// the complete folder appearance, so its image must be used as is, like before.
+static bool usesRawFolderThumbnail(const KFileItem &item, const KPluginMetaData &plugin)
+{
+    return isRawFolderThumbCapableWorker() && item.isDir() && plugin.pluginId() == QLatin1String("directorythumbnail");
+}
+
@@ void FilePreviewJob::createThumbnail(const QString &pixPath)
     if (save) {
         thumb_width = thumb_height = m_cacheSize;
-    } else if (isRawFolderThumbCapableWorker() && m_fileItem.isDir()) {
+    }
+    // Also needed when the thumbnail is saved: the worker then renders no folder background either
+    if (usesRawFolderThumbnail(m_fileItem, m_plugin)) {
@@ void FilePreviewJob::slotThumbData(KIO::Job *job, const QByteArray &data)
     // compose folder thumbnail by blitting the raw content preview onto the folder
-    if (isRawFolderThumbCapableWorker() && m_fileItem.isDir()) {
+    if (usesRawFolderThumbnail(m_fileItem, m_plugin) && !m_folderPreviewBaseLayer.isNull()) {

Test results with the patch (KIO 6.33.0, kio-extras 26.12.0):
- third-party folder plugin, cached: before "failed", after the plugin's image, saved to and
  reloaded from the cache;
- third-party folder plugin, uncached: before plugin image over the theme folder icon, after
  the plugin's image alone;
- directorythumbnail, cached and uncached: identical output before and after.

Still present on master as of 2026-12-21.
