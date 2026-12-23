package com.dayflow.dayflow

import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Writes DAYFLOW backups into the phone's shared Downloads folder, in a DAYFLOW
 * subfolder, through MediaStore. That is outside the app's private storage, so
 * the files survive an uninstall and the person can find them in Files.
 *
 * Pre-Android 10 there is no MediaStore Downloads collection, so the same
 * folder is written directly with the legacy WRITE_EXTERNAL_STORAGE permission.
 */
object BackupStore {
    private const val FOLDER = "DAYFLOW"
    private const val MIME = "application/json"

    private fun relativePath() = "${Environment.DIRECTORY_DOWNLOADS}/$FOLDER"

    fun save(context: Context, name: String, content: String): String? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val resolver = context.contentResolver
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, name)
                    put(MediaStore.Downloads.MIME_TYPE, MIME)
                    put(MediaStore.Downloads.RELATIVE_PATH, relativePath())
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val collection = MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                val uri = resolver.insert(collection, values) ?: return null
                resolver.openOutputStream(uri)?.use { it.write(content.toByteArray()) }
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
                uri.toString()
            } else {
                val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), FOLDER)
                if (!dir.exists()) dir.mkdirs()
                val file = File(dir, name)
                file.writeText(content)
                Uri.fromFile(file).toString()
            }
        } catch (e: Exception) {
            null
        }
    }

    /** Every DAYFLOW backup currently in the Downloads/DAYFLOW folder, newest first. */
    fun list(context: Context): JSONArray {
        val out = JSONArray()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val collection = MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
                val projection = arrayOf(
                    MediaStore.Downloads._ID,
                    MediaStore.Downloads.DISPLAY_NAME,
                    MediaStore.Downloads.DATE_MODIFIED,
                    MediaStore.Downloads.SIZE,
                )
                val selection = "${MediaStore.Downloads.RELATIVE_PATH} LIKE ?"
                val args = arrayOf("%$FOLDER%")
                context.contentResolver.query(collection, projection, selection, args, null)?.use { c ->
                    val idCol = c.getColumnIndexOrThrow(MediaStore.Downloads._ID)
                    val nameCol = c.getColumnIndexOrThrow(MediaStore.Downloads.DISPLAY_NAME)
                    val dateCol = c.getColumnIndexOrThrow(MediaStore.Downloads.DATE_MODIFIED)
                    val sizeCol = c.getColumnIndexOrThrow(MediaStore.Downloads.SIZE)
                    while (c.moveToNext()) {
                        val id = c.getLong(idCol)
                        val item = JSONObject()
                        item.put("uri", Uri.withAppendedPath(collection, id.toString()).toString())
                        item.put("name", c.getString(nameCol) ?: "")
                        item.put("modified", c.getLong(dateCol) * 1000L)
                        item.put("size", c.getLong(sizeCol))
                        out.put(item)
                    }
                }
            } else {
                val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), FOLDER)
                dir.listFiles()?.forEach { f ->
                    if (f.isFile && f.name.endsWith(".json")) {
                        val item = JSONObject()
                        item.put("uri", Uri.fromFile(f).toString())
                        item.put("name", f.name)
                        item.put("modified", f.lastModified())
                        item.put("size", f.length())
                        out.put(item)
                    }
                }
            }
        } catch (_: Exception) {
        }
        return out
    }

    fun delete(context: Context, uriString: String): Boolean {
        return try {
            val uri = Uri.parse(uriString)
            if (uriString.startsWith("file:")) {
                val f = File(uri.path ?: return false)
                f.delete()
            } else {
                context.contentResolver.delete(uri, null, null) > 0
            }
        } catch (_: Exception) {
            false
        }
    }
}
