package com.vibefm.file_manager_pro

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import androidx.core.content.FileProvider
import androidx.documentfile.provider.DocumentFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "file_manager_pro/platform"
    private val scope = CoroutineScope(Dispatchers.IO)

    private var pendingSafResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listSafRoots" -> result.success(persistedRoots())
                    "pickSafTree" -> {
                        pendingSafResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                        startActivityForResult(intent, REQUEST_TREE)
                    }
                    "requestAllFilesAccess" -> requestAllFilesAccess()
                    "openWithSystem" -> openWithSystem(call.argument<String>("path")!!, result)
                    "safList" -> scope.launch {
                        val items = safList(Uri.parse(call.argument<String>("uri")!!))
                        withContext(Dispatchers.Main) { result.success(items) }
                    }
                    "safStat" -> scope.launch {
                        val node = safStat(Uri.parse(call.argument<String>("uri")!!))
                        withContext(Dispatchers.Main) {
                            if (node != null) result.success(node)
                            else result.error("NOT_FOUND", "uri not found", null)
                        }
                    }
                    "safMkdir" -> scope.launch {
                        val ok = safMkdir(
                            Uri.parse(call.argument<String>("parent")!!),
                            call.argument<String>("name")!!
                        )
                        withContext(Dispatchers.Main) {
                            if (ok) result.success(null)
                            else result.error("MKDIR_FAILED", "mkdir failed", null)
                        }
                    }
                    "safRename" -> scope.launch {
                        val ok = safRename(
                            Uri.parse(call.argument<String>("uri")!!),
                            call.argument<String>("name")!!
                        )
                        withContext(Dispatchers.Main) {
                            if (ok) result.success(null)
                            else result.error("RENAME_FAILED", "rename failed", null)
                        }
                    }
                    "safDelete" -> scope.launch {
                        val uris = call.argument<List<String>>("uris")!!
                        val ok = safDelete(uris.map { Uri.parse(it) })
                        withContext(Dispatchers.Main) {
                            if (ok) result.success(null)
                            else result.error("DELETE_FAILED", "delete failed", null)
                        }
                    }
                    "safTransfer" -> scope.launch {
                        val uris = call.argument<List<String>>("uris")!!
                        val destination = call.argument<String>("destination")!!
                        val move = call.argument<Boolean>("move") ?: false
                        val ok = safTransfer(uris.map { Uri.parse(it) }, destination, move)
                        withContext(Dispatchers.Main) {
                            if (ok) result.success(null)
                            else result.error("TRANSFER_FAILED", "transfer failed", null)
                        }
                    }
                    "safSearch" -> scope.launch {
                        val items = safSearch(
                            Uri.parse(call.argument<String>("uri")!!),
                            call.argument<String>("query")!!,
                            call.argument<Int>("limit") ?: 500
                        )
                        withContext(Dispatchers.Main) { result.success(items) }
                    }
                    "safRead" -> scope.launch {
                        val bytes = safRead(
                            Uri.parse(call.argument<String>("uri")!!),
                            call.argument<Int>("maxBytes") ?: (256 * 1024)
                        )
                        withContext(Dispatchers.Main) { result.success(bytes) }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun persistedRoots(): List<Map<String, Any>> {
        val prefs = getPreferences(Activity.MODE_PRIVATE)
        val uri = prefs.getString("tree_uri", null) ?: return emptyList()
        val file = DocumentFile.fromTreeUri(this, Uri.parse(uri)) ?: return emptyList()
        return listOf(
            mapOf(
                "path" to file.uri.toString(),
                "name" to (file.name ?: "SAF")
            )
        )
    }

    private fun requestAllFilesAccess() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            !Environment.isExternalStorageManager()
        ) {
            val intent = Intent(
                Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                Uri.parse("package:$packageName")
            )
            startActivity(intent)
        }
    }

    private fun openWithSystem(path: String, result: MethodChannel.Result) {
        try {
            val uri: Uri = if (path.startsWith("content://")) {
                Uri.parse(path)
            } else {
                FileProvider.getUriForFile(this, "$packageName.fileprovider", File(path))
            }
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, guessMime(path))
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            startActivity(intent)
            result.success(null)
        } catch (e: Exception) {
            result.error("OPEN_FAILED", e.message, null)
        }
    }

    private fun guessMime(path: String): String {
        val ext = path.substringAfterLast('.', "").lowercase()
        return when (ext) {
            "png" -> "image/png"
            "jpg", "jpeg" -> "image/jpeg"
            "gif" -> "image/gif"
            "webp" -> "image/webp"
            "pdf" -> "application/pdf"
            "txt", "log", "md" -> "text/plain"
            "html" -> "text/html"
            "json", "xml" -> "application/json"
            "mp3" -> "audio/mpeg"
            "wav" -> "audio/wav"
            "ogg" -> "audio/ogg"
            "mp4" -> "video/mp4"
            "mkv" -> "video/x-matroska"
            "zip" -> "application/zip"
            "apk" -> "application/vnd.android.package-archive"
            else -> "*/*"
        }
    }

    private fun safList(treeUri: Uri): List<Map<String, Any>> {
        val dir = DocumentFile.fromTreeUri(this, treeUri) ?: return emptyList()
        return dir.listFiles().map { file ->
            mapOf(
                "path" to file.uri.toString(),
                "name" to (file.name ?: ""),
                "isDir" to file.isDirectory,
                "size" to file.length(),
                "modified" to file.lastModified()
            )
        }
    }

    private fun safStat(uri: Uri): Map<String, Any>? {
        val file = DocumentFile.fromSingleUri(this, uri) ?: return null
        if (!file.exists()) return null
        return mapOf(
            "path" to file.uri.toString(),
            "name" to (file.name ?: ""),
            "isDir" to file.isDirectory,
            "size" to file.length(),
            "modified" to file.lastModified()
        )
    }

    private fun safMkdir(parent: Uri, name: String): Boolean {
        val dir = DocumentFile.fromTreeUri(this, parent) ?: return false
        return dir.createDirectory(name) != null
    }

    private fun safRename(uri: Uri, newName: String): Boolean {
        val file = if (uri.path?.endsWith("/") == true) {
            DocumentFile.fromTreeUri(this, uri)
        } else {
            DocumentFile.fromSingleUri(this, uri)
        } ?: return false
        return file.renameTo(newName)
    }

    private fun safDelete(uris: List<Uri>): Boolean {
        var allOk = true
        for (uri in uris) {
            val file = DocumentFile.fromSingleUri(this, uri)
            if (file == null || !file.delete()) allOk = false
        }
        return allOk
    }

    private fun safTransfer(uris: List<Uri>, destination: String, move: Boolean): Boolean {
        var allOk = true
        if (destination.startsWith("content://")) {
            val destDir = DocumentFile.fromTreeUri(this, Uri.parse(destination)) ?: return false
            for (uri in uris) {
                val source = DocumentFile.fromSingleUri(this, uri)
                if (source == null || copyDocumentToTree(source, destDir) == null) {
                    allOk = false
                    continue
                }
                if (move) source.delete()
            }
        } else {
            for (uri in uris) {
                val source = DocumentFile.fromSingleUri(this, uri)
                if (source == null) {
                    allOk = false
                    continue
                }
                val name = source.name ?: continue
                val target = File(destination, name)
                try {
                    contentResolver.openInputStream(source.uri)?.use { input ->
                        target.outputStream().use { output -> input.copyTo(output) }
                    } ?: run { allOk = false; continue }
                    if (move) source.delete()
                } catch (e: Exception) {
                    allOk = false
                }
            }
        }
        return allOk
    }

    private fun copyDocumentToTree(source: DocumentFile, destDir: DocumentFile): DocumentFile? {
        val name = source.name ?: return null
        val created = if (source.isDirectory) {
            destDir.createDirectory(name)
        } else {
            destDir.createFile(guessMime(name), name)
        } ?: return null

        if (source.isDirectory) {
            for (child in source.listFiles()) {
                copyDocumentToTree(child, created)
            }
        } else {
            contentResolver.openInputStream(source.uri)?.use { input ->
                contentResolver.openOutputStream(created.uri)?.use { output ->
                    input.copyTo(output)
                } ?: return null
            } ?: return null
        }
        return created
    }

    private fun safSearch(rootUri: Uri, query: String, limit: Int): List<Map<String, Any>> {
        val needle = query.lowercase()
        val results = mutableListOf<Map<String, Any>>()
        val stack = ArrayDeque<DocumentFile>()
        DocumentFile.fromTreeUri(this, rootUri)?.let { stack.add(it) }
        while (stack.isNotEmpty() && results.size < limit) {
            val dir = stack.removeFirst()
            for (file in dir.listFiles()) {
                val name = file.name ?: continue
                if (name.lowercase().contains(needle)) {
                    results.add(
                        mapOf(
                            "path" to file.uri.toString(),
                            "name" to name,
                            "isDir" to file.isDirectory,
                            "size" to file.length(),
                            "modified" to file.lastModified()
                        )
                    )
                }
                if (file.isDirectory) stack.add(file)
                if (results.size >= limit) break
            }
        }
        return results
    }

    private fun safRead(uri: Uri, maxBytes: Int): ByteArray? {
        return contentResolver.openInputStream(uri)?.use { input ->
            val buffer = ByteArray(maxBytes)
            val read = input.read(buffer)
            if (read <= 0) ByteArray(0) else buffer.copyOf(read)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQUEST_TREE) {
            val result = pendingSafResult
            pendingSafResult = null
            val uri = data?.data
            if (uri != null) {
                val flags =
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                contentResolver.takePersistableUriPermission(uri, flags)
                getPreferences(Activity.MODE_PRIVATE)
                    .edit().putString("tree_uri", uri.toString()).apply()
            }
            result?.success(uri?.toString())
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    companion object {
        private const val REQUEST_TREE = 4201
    }
}
