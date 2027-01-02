package com.example.my_music_player

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : AudioServiceActivity() {
    private var pending: MethodChannel.Result? = null
    private var source: String? = null
    private var backupSave = false
    private val saveRequest = 7314

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "music_player/document")
            .setMethodCallHandler { call, result ->
                if (call.method != "save") {
                    result.notImplemented()
                } else if (pending != null) {
                    result.error("BUSY", "Save already active", null)
                } else {
                    val path = call.argument<String>("path")
                    val name = call.argument<String>("name")
                    val mime = call.argument<String>("mime")
                    if (path == null || name == null || mime == null) {
                        result.error("ARGS", "Missing file arguments", null)
                    } else {
                        pending = result
                        source = path
                        backupSave = call.argument<Boolean>("suggestMusic") == true
                        try {
                            startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = mime
                                putExtra(Intent.EXTRA_TITLE, name)
                                if (backupSave && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                                    !getPreferences(MODE_PRIVATE).getBoolean("backup_saved", false)) {
                                    putExtra(
                                        DocumentsContract.EXTRA_INITIAL_URI,
                                        Uri.parse("content://com.android.externalstorage.documents/document/primary%3AMusic")
                                    )
                                }
                            }, saveRequest)
                        } catch (e: Exception) {
                            pending = null
                            source = null
                            result.error("OPEN", "Cannot open document picker", null)
                        }
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != saveRequest) return
        val result = pending ?: return
        val path = source
        val isBackup = backupSave
        pending = null
        source = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null || path == null) {
            result.success(false)
            return
        }
        Thread {
            try {
                val requested = File(path).absoluteFile
                val file = requested.canonicalFile
                val directory = requested.parentFile ?: throw IllegalArgumentException("Missing directory")
                val cache = cacheDir.canonicalFile
                if (requested.name != "export" || !directory.name.startsWith("lyrics_") ||
                    directory.parentFile?.canonicalFile != cache ||
                    file != File(File(cache, directory.name), "export") ||
                    !file.isFile || uri.scheme != "content") {
                    throw IllegalArgumentException("Invalid export")
                }
                file.inputStream().use { input ->
                    val output = contentResolver.openOutputStream(uri, "wt")
                        ?: throw IllegalStateException("Cannot open output")
                    output.use { input.copyTo(it) }
                }
                runOnUiThread {
                    if (isBackup) getPreferences(MODE_PRIVATE).edit().putBoolean("backup_saved", true).apply()
                    result.success(true)
                }
            } catch (e: Exception) {
                runOnUiThread { result.error("WRITE", "Cannot save document", null) }
            }
        }.start()
    }
}
