package com.vrlabexplorer.vrlabxplorer

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // "Export Report": saves a generated file (the Teacher progress
        // Excel workbook) into the phone's Downloads folder.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FILES_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveFile" -> {
                        val name = call.argument<String>("name")
                        val mime = call.argument<String>("mime")
                        val bytes = call.argument<ByteArray>("bytes")

                        if (name == null || mime == null || bytes == null) {
                            result.error("BAD_ARGS", "Missing file details.", null)
                            return@setMethodCallHandler
                        }

                        try {
                            result.success(saveToDownloads(name, mime, bytes))
                        } catch (e: Exception) {
                            result.error(
                                "SAVE_FAILED",
                                e.message ?: "The file could not be saved.",
                                null
                            )
                        }
                    }

                    "openFile" -> {
                        val uri = call.argument<String>("uri")
                        val mime = call.argument<String>("mime")

                        if (uri == null || mime == null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }

                        result.success(openFile(uri, mime))
                    }

                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Android 10+: inserts the file into MediaStore's Downloads collection
     * (no permission needed). Older versions: the app's own Downloads
     * folder, which also needs no permission.
     */
    private fun saveToDownloads(
        name: String,
        mime: String,
        bytes: ByteArray
    ): Map<String, Any?> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = contentResolver

            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, name)
                put(MediaStore.Downloads.MIME_TYPE, mime)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }

            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create the file in Downloads.")

            try {
                resolver.openOutputStream(uri)?.use { it.write(bytes) }
                    ?: throw IllegalStateException("Could not write the file.")

                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }

            // MediaStore renames a duplicate ("name (1).xlsx"): report the real name.
            var savedName = name
            resolver.query(
                uri,
                arrayOf(MediaStore.Downloads.DISPLAY_NAME),
                null,
                null,
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) savedName = cursor.getString(0) ?: name
            }

            return mapOf(
                "location" to "Downloads/$savedName",
                "uri" to uri.toString()
            )
        }

        val directory = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            ?: filesDir
        directory.mkdirs()

        val file = File(directory, name)
        file.writeBytes(bytes)

        return mapOf("location" to file.absolutePath, "uri" to null)
    }

    private fun openFile(uri: String, mime: String): Boolean {
        return try {
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(Uri.parse(uri), mime)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        } catch (e: Exception) {
            false
        }
    }

    companion object {
        private const val FILES_CHANNEL = "com.vrlabexplorer/files"
    }
}
