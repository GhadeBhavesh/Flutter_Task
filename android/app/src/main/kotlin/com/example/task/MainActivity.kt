package com.example.task

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.InputStream

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val SCOPED_STORAGE_CHANNEL = "com.example.task/scoped_storage"
        private const val STORAGE_PERMISSION_REQUEST_CODE = 4102
        private const val DOWNLOAD_CHANNEL_ID = "pulsefeedback_downloads"
    }

    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SCOPED_STORAGE_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestStoragePermission" -> handlePermissionRequest(result)

                "saveBytesToDownloads" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val subFolder = call.argument<String>("subFolder") ?: ""
                    val showNotification = call.argument<Boolean>("showNotification") ?: true

                    if (bytes == null || fileName.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "bytes and fileName are required", null)
                        return@setMethodCallHandler
                    }

                    if (!hasLegacyWritePermissionIfNeeded()) {
                        result.error(
                            "PERMISSION_DENIED",
                            "Storage permission is required to save files to Downloads.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    try {
                        val saved = saveToDownloads(
                            fileName = fileName,
                            mimeType = mimeType,
                            subFolder = subFolder,
                            showNotification = showNotification,
                            writer = { output -> output.write(bytes) }
                        )
                        result.success(saved)
                    } catch (e: Exception) {
                        result.error("STORAGE_ERROR", e.message ?: "Failed to save file", null)
                    }
                }

                "saveFileToDownloads" -> {
                    val sourcePath = call.argument<String>("sourcePath")
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val subFolder = call.argument<String>("subFolder") ?: ""
                    val showNotification = call.argument<Boolean>("showNotification") ?: false

                    if (sourcePath.isNullOrBlank() || fileName.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "sourcePath and fileName are required", null)
                        return@setMethodCallHandler
                    }

                    if (!hasLegacyWritePermissionIfNeeded()) {
                        result.error(
                            "PERMISSION_DENIED",
                            "Storage permission is required to save media to Downloads.",
                            null
                        )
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
                            showNotification = showNotification,
                            writer = { output ->
                                FileInputStream(sourceFile).use { input: InputStream ->
                                    input.copyTo(output)
                                }
                            }
                        )
                        result.success(saved)
                    } catch (e: Exception) {
                        result.error("STORAGE_ERROR", e.message ?: "Failed to save media", null)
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

    private fun handlePermissionRequest(result: MethodChannel.Result) {
        val permissionsToRequest = mutableListOf<String>()

        if (Build.VERSION.SDK_INT <= Build.VERSION_CODES.S_V2) {
            if (ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.WRITE_EXTERNAL_STORAGE
                ) != PackageManager.PERMISSION_GRANTED
            ) {
                permissionsToRequest.add(Manifest.permission.WRITE_EXTERNAL_STORAGE)
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.POST_NOTIFICATIONS
                ) != PackageManager.PERMISSION_GRANTED
            ) {
                permissionsToRequest.add(Manifest.permission.POST_NOTIFICATIONS)
            }
        }

        if (permissionsToRequest.isEmpty()) {
            result.success(true)
            return
        }

        if (pendingPermissionResult != null) {
            pendingPermissionResult?.success(false)
            pendingPermissionResult = null
        }

        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            permissionsToRequest.toTypedArray(),
            STORAGE_PERMISSION_REQUEST_CODE
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == STORAGE_PERMISSION_REQUEST_CODE) {
            val pending = pendingPermissionResult
            pendingPermissionResult = null
            if (pending != null) {
                pending.success(hasLegacyWritePermissionIfNeeded())
            }
        }
    }

    private fun hasLegacyWritePermissionIfNeeded(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return true
        }
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.WRITE_EXTERNAL_STORAGE
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun saveToDownloads(
        fileName: String,
        mimeType: String,
        subFolder: String,
        showNotification: Boolean,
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

                val displayPath =
                    "Download/${if (cleanSubFolder.isEmpty()) "" else "$cleanSubFolder/"}$fileName"
                if (showNotification) {
                    postDownloadNotification(
                        fileName = fileName,
                        displayPath = displayPath,
                        uri = uri,
                        mimeType = mimeType
                    )
                }

                return mapOf(
                    "uri" to uri.toString(),
                    "displayPath" to displayPath,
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
            if (!targetDir.exists() && !targetDir.mkdirs()) {
                throw IllegalStateException("Unable to create Downloads directory")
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
            val fileUri = Uri.fromFile(outFile)
            if (showNotification) {
                postDownloadNotification(
                    fileName = fileName,
                    displayPath = outFile.absolutePath,
                    uri = fileUri,
                    mimeType = mimeType
                )
            }
            return mapOf(
                "uri" to fileUri.toString(),
                "displayPath" to outFile.absolutePath,
                "usedMediaStore" to false
            )
        }
    }

    private fun postDownloadNotification(
        fileName: String,
        displayPath: String,
        uri: Uri,
        mimeType: String
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                DOWNLOAD_CHANNEL_ID,
                "Downloads",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Notifications for exported feedback reports"
            }
            manager.createNotificationChannel(channel)
        }

        val openIntent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, mimeType)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val contentIntent = PendingIntent.getActivity(
            this,
            fileName.hashCode(),
            openIntent,
            pendingFlags
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, DOWNLOAD_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val notification = builder
            .setSmallIcon(android.R.drawable.stat_sys_download_done)
            .setContentTitle("Download complete")
            .setContentText("$fileName • $displayPath")
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()

        manager.notify(fileName.hashCode(), notification)
    }
}
