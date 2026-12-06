package com.example.task

import android.content.ContentValues
import android.content.Intent
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.InputStream

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val SCOPED_STORAGE_CHANNEL = "com.example.task/scoped_storage"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCOPED_STORAGE_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveBytesToDownloads" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val subFolder = call.argument<String>("subFolder") ?: "PulseFeedback"

                    if (bytes == null || fileName.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "bytes and fileName are required", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val saved = saveToDownloads(
                            fileName = fileName,
                            mimeType = mimeType,
                            subFolder = subFolder,
                            writer = { output -> output.write(bytes) }
                        )
                        result.success(saved)
                    } catch (e: Exception) {
                        result.error("STORAGE_ERROR", e.message, null)
                    }
                }

                "saveFileToDownloads" -> {
                    val sourcePath = call.argument<String>("sourcePath")
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val subFolder = call.argument<String>("subFolder") ?: "PulseFeedback"

                    if (sourcePath.isNullOrBlank() || fileName.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "sourcePath and fileName are required", null)
                        return@setMethodCallHandler
                    }

                    val sourceFile = File(sourcePath)
                    if (!sourceFile.exists()) {
                        result.error("FILE_NOT_FOUND", "Source file does not exist: $sourcePath", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val saved = saveToDownloads(
                            fileName = fileName,
                            mimeType = mimeType,
                            subFolder = subFolder,
                            writer = { output ->
                                FileInputStream(sourceFile).use { input: InputStream ->
                                    input.copyTo(output)
                                }
                            }
                        )
                        result.success(saved)
                    } catch (e: Exception) {
                        result.error("STORAGE_ERROR", e.message, null)
                    }
                }

                "openUri" -> {
                    val uriString = call.argument<String>("uri")
                    val mimeType = call.argument<String>("mimeType") ?: "text/csv"
                    if (uriString.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "uri is required", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(Uri.parse(uriString), mimeType)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(Intent.createChooser(intent, "Open exported report"))
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun saveToDownloads(
        fileName: String,
        mimeType: String,
        subFolder: String,
        writer: (java.io.OutputStream) -> Unit
    ): Map<String, Any> {
        val cleanSubFolder = subFolder.trim().trim('/')
        val relativePath = if (cleanSubFolder.isEmpty()) {
            Environment.DIRECTORY_DOWNLOADS
        } else {
            "${Environment.DIRECTORY_DOWNLOADS}/$cleanSubFolder"
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val contentValues = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }

            val uri: Uri = resolver.insert(
                MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                contentValues
            ) ?: throw IllegalStateException("MediaStore failed to create Downloads entry")

            try {
                resolver.openOutputStream(uri)?.use { output ->
                    writer(output)
                    output.flush()
                } ?: throw IllegalStateException("Failed to open MediaStore output stream")

                val publishValues = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                resolver.update(uri, publishValues, null, null)

                return mapOf(
                    "uri" to uri.toString(),
                    "displayPath" to "Download/${if (cleanSubFolder.isEmpty()) "" else "$cleanSubFolder/"}$fileName",
                    "usedMediaStore" to true
                )
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
        } else {
            @Suppress("DEPRECATION")
            val downloadsDir = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_DOWNLOADS
            )
            val targetDir = if (cleanSubFolder.isEmpty()) {
                downloadsDir
            } else {
                File(downloadsDir, cleanSubFolder)
            }
            if (!targetDir.exists()) {
                targetDir.mkdirs()
            }
            val outFile = File(targetDir, fileName)
            outFile.outputStream().use { output ->
                writer(output)
                output.flush()
            }
            MediaScannerConnection.scanFile(
                applicationContext,
                arrayOf(outFile.absolutePath),
                arrayOf(mimeType),
                null
            )
            return mapOf(
                "uri" to Uri.fromFile(outFile).toString(),
                "displayPath" to outFile.absolutePath,
                "usedMediaStore" to false
            )
        }
    }
}
