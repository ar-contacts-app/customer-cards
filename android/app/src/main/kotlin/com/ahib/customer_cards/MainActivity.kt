package com.ahib.customer_cards

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {

    private val installChannel = "com.ahib.customer_cards/install"
    private var pending: MethodChannel.Result? = null
    private var pendingBytes: ByteArray? = null
    private val REQ_SAVE = 7001
    private val REQ_PICK = 7002

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQ_SAVE && requestCode != REQ_PICK) return
        val r = pending ?: return
        val bytes = pendingBytes
        pending = null
        pendingBytes = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            if (requestCode == REQ_SAVE) r.success(false) else r.success(null)
            return
        }
        try {
            if (requestCode == REQ_SAVE) {
                contentResolver.openOutputStream(uri, "w")?.use { it.write(bytes ?: ByteArray(0)) }
                r.success(true)
            } else {
                val data2 = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                if (data2 != null && data2.size > 50 * 1024 * 1024) {
                    r.error("big", "too big", null)
                } else {
                    r.success(data2)
                }
            }
        } catch (e: Exception) {
            r.error("io", e.message, null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, installChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "version" -> result.success(
                        packageManager.getPackageInfo(packageName, 0).versionName ?: "0.0.0"
                    )
                    "cacheDir" -> result.success(cacheDir.absolutePath)
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        result.success(if (path.isNullOrEmpty()) "error" else installApk(path))
                    }
                    "saveFile" -> {
                        val name = call.argument<String>("name") ?: "backup.zip"
                        val mime = call.argument<String>("mime")
                            ?: "application/octet-stream"
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null || pending != null) {
                            result.error("bad", "bad request", null)
                        } else {
                            pending = result
                            pendingBytes = bytes
                            val i = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = mime
                                putExtra(Intent.EXTRA_TITLE, name)
                            }
                            startActivityForResult(i, REQ_SAVE)
                        }
                    }
                    "pickFile" -> {
                        if (pending != null) {
                            result.error("bad", "busy", null)
                        } else {
                            pending = result
                            val i = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "*/*"
                                putExtra(
                                    Intent.EXTRA_MIME_TYPES,
                                    arrayOf(
                                        "application/zip",
                                        "application/x-zip-compressed",
                                        "application/octet-stream"
                                    )
                                )
                            }
                            startActivityForResult(i, REQ_PICK)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Opens the Android installer for a downloaded APK. */
    private fun installApk(path: String): String {
        val file = File(path)
        if (!file.exists()) return "error"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !packageManager.canRequestPackageInstalls()
        ) {
            try {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                        Uri.parse("package:$packageName")
                    )
                )
            } catch (_: Exception) {
            }
            return "needPermission"
        }
        return try {
            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            "installed"
        } catch (_: Exception) {
            "error"
        }
    }
}
