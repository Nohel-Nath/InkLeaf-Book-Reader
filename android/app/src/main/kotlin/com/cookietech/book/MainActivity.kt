package com.cookietech.book

import io.flutter.embedding.android.FlutterActivity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val copier = Executors.newSingleThreadExecutor()
    private var channel: MethodChannel? = null

    // A PDF the app was launched with, until Dart asks for it.
    private var launchUri: Uri? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        launchUri = pdfUriOf(intent)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        this.channel = channel
        channel.setMethodCallHandler { call, result ->
            if (call.method == "getInitialFile") {
                val uri = launchUri
                launchUri = null
                if (uri == null) {
                    result.success(null)
                } else {
                    copyAsync(uri) { file, problem ->
                        if (file != null) result.success(file)
                        else result.error("copy_failed", problem, null)
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }

    // The app is already running and another app opened a PDF with it.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val uri = pdfUriOf(intent) ?: return
        copyAsync(uri) { file, problem ->
            if (file != null) channel?.invokeMethod("onFile", file)
            else channel?.invokeMethod("onError", problem)
        }
    }

    private fun pdfUriOf(intent: Intent?): Uri? {
        if (intent == null) return null
        // Reopened from the recents list: the old intent is not a new request.
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        return when (intent.action) {
            // "Open with": the file is the data, or in the clip on some apps.
            Intent.ACTION_VIEW -> intent.data ?: clipUri(intent)
            // "Share": the file is the stream extra.
            Intent.ACTION_SEND -> streamExtra(intent) ?: clipUri(intent)
            else -> null
        }
    }

    private fun clipUri(intent: Intent): Uri? {
        val clip = intent.clipData ?: return null
        return if (clip.itemCount > 0) clip.getItemAt(0).uri else null
    }

    @Suppress("DEPRECATION")
    private fun streamExtra(intent: Intent): Uri? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
        }
    }

    // [done] gets the file, or null and a message the user can read.
    private fun copyAsync(uri: Uri, done: (Map<String, Any>?, String?) -> Unit) {
        copier.execute {
            var file: Map<String, Any>? = null
            var problem: String? = null
            try {
                file = copyToCache(uri)
            } catch (e: TooLargeException) {
                problem = "That file is larger than ${MAX_BYTES / (1024 * 1024)} MB"
            } catch (e: Exception) {
                problem = "Could not open that file"
            }
            runOnUiThread { done(file, problem) }
        }
    }

    // content:// URIs have no file path Dart can read, so copy into the cache.
    private fun copyToCache(uri: Uri): Map<String, Any> {
        val root = File(cacheDir, "incoming")
        val cutoff = System.currentTimeMillis() - 24 * 60 * 60 * 1000
        root.listFiles()?.filter { it.lastModified() < cutoff }
            ?.forEach { it.deleteRecursively() }

        var name = queryName(uri) ?: uri.lastPathSegment?.substringAfterLast('/') ?: "document"
        name = name.replace(Regex("[\\/:*?\"<>|]"), "_")
        if (!name.lowercase().endsWith(".pdf")) name = "$name.pdf"

        // One folder per open, so a running upload never loses its file.
        val dir = File(root, System.currentTimeMillis().toString()).apply { mkdirs() }
        val out = File(dir, name)
        try {
            val input = contentResolver.openInputStream(uri)
                ?: throw java.io.FileNotFoundException("Cannot open $uri")
            input.use { source ->
                out.outputStream().use { sink ->
                    val buffer = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val read = source.read(buffer)
                        if (read < 0) break
                        total += read
                        if (total > MAX_BYTES) throw TooLargeException()
                        sink.write(buffer, 0, read)
                    }
                }
            }
        } catch (e: Exception) {
            // Never leave a half-copied file behind.
            dir.deleteRecursively()
            throw e
        }
        return mapOf("path" to out.absolutePath, "name" to out.name, "size" to out.length())
    }

    private class TooLargeException : Exception()

    private fun queryName(uri: Uri): String? {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (e: Exception) {
            null
        }
    }

    companion object {
        private const val CHANNEL = "com.cookietech.book/open_with"

        // Generous: a guest may read any PDF. Signed-in uploads are limited
        // to 50 MB later, in Dart.
        private const val MAX_BYTES = 200L * 1024 * 1024
    }
}