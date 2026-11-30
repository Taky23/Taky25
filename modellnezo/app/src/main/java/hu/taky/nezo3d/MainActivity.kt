package hu.taky.nezo3d

import android.annotation.SuppressLint
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Base64
import android.webkit.JavascriptInterface
import android.webkit.MimeTypeMap
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts
import androidx.webkit.WebViewAssetLoader
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

/**
 * A 3D Néző: a megjelenítés egy beépített (offline) three.js oldal a WebView-ban,
 * ez az osztály adja hozzá a fájlokat (választó, "Megnyitás ezzel", megosztás),
 * a legutóbbi fájlok listáját és a képernyőkép mentését.
 */
class MainActivity : ComponentActivity() {

    private lateinit var web: WebView
    private var pageReady = false
    private var pendingUris: List<Uri>? = null

    /** token -> fájl; a weboldal a https://appassets.androidplatform.net/file/<token>/<név> címen éri el */
    private val files = ConcurrentHashMap<String, Uri>()

    private val prefs by lazy { getSharedPreferences("nezo3d", MODE_PRIVATE) }

    private val picker = registerForActivityResult(ActivityResultContracts.OpenMultipleDocuments()) { uris ->
        if (uris.isNullOrEmpty()) return@registerForActivityResult
        for (u in uris) {
            try {
                contentResolver.takePersistableUriPermission(u, Intent.FLAG_GRANT_READ_URI_PERMISSION)
            } catch (_: Exception) { }
        }
        addRecent(uris)
        openUris(uris)
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val loader = WebViewAssetLoader.Builder()
            .addPathHandler("/assets/", WebViewAssetLoader.AssetsPathHandler(this))
            .addPathHandler("/file/", WebViewAssetLoader.PathHandler { path -> serveFile(path) })
            .build()

        web = WebView(this)
        web.setBackgroundColor(0xFF101318.toInt())
        web.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            allowFileAccess = false
            allowContentAccess = false
            mediaPlaybackRequiresUserGesture = false
        }
        web.webChromeClient = WebChromeClient()
        web.webViewClient = object : WebViewClient() {
            override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? =
                loader.shouldInterceptRequest(request.url)
        }
        web.addJavascriptInterface(Bridge(), "Android")
        setContentView(web)

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                web.evaluateJavascript("window.hpBack ? window.hpBack() : false") { r ->
                    if (r != "true") finish()
                }
            }
        })

        pendingUris = urisFromIntent(intent)
        web.loadUrl("https://appassets.androidplatform.net/assets/web/index.html")
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val uris = urisFromIntent(intent) ?: return
        if (pageReady) openUris(uris) else pendingUris = uris
    }

    private fun urisFromIntent(i: Intent?): List<Uri>? {
        if (i == null) return null
        val list = mutableListOf<Uri>()
        when (i.action) {
            Intent.ACTION_VIEW -> i.data?.let { list.add(it) }
            Intent.ACTION_SEND -> {
                @Suppress("DEPRECATION")
                (i.getParcelableExtra<Uri>(Intent.EXTRA_STREAM))?.let { list.add(it) }
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                @Suppress("DEPRECATION")
                i.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)?.let { list.addAll(it) }
            }
        }
        if (list.isEmpty()) {
            val clip = i.clipData
            if (clip != null) for (k in 0 until clip.itemCount) clip.getItemAt(k).uri?.let { list.add(it) }
        }
        return list.ifEmpty { null }
    }

    // ───────────── fájlok kiszolgálása a weboldalnak ─────────────

    private fun serveFile(path: String): WebResourceResponse? {
        val token = path.substringBefore('/')
        val uri = files[token] ?: return null
        return try {
            val stream = contentResolver.openInputStream(uri) ?: return null
            val name = path.substringAfter('/', "")
            val ext = name.substringAfterLast('.', "").lowercase()
            val mime = MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext)
                ?.takeIf { it.startsWith("image/") } ?: "application/octet-stream"
            WebResourceResponse(mime, null, stream).apply {
                responseHeaders = mapOf("Access-Control-Allow-Origin" to "*", "Cache-Control" to "no-store")
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun nameOf(uri: Uri): String {
        var name: String? = null
        try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) name = c.getString(0)
            }
        } catch (_: Exception) { }
        if (name.isNullOrBlank()) name = uri.lastPathSegment?.substringAfterLast('/')
        return name?.takeIf { it.isNotBlank() } ?: "modell"
    }

    private fun sizeOf(uri: Uri): Long {
        try {
            contentResolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)?.use { c ->
                if (c.moveToFirst() && !c.isNull(0)) return c.getLong(0)
            }
        } catch (_: Exception) { }
        return -1
    }

    private fun openUris(uris: List<Uri>) {
        files.clear()
        val arr = JSONArray()
        for (u in uris) {
            val token = UUID.randomUUID().toString().substring(0, 8)
            files[token] = u
            val name = nameOf(u)
            arr.put(JSONObject().apply {
                put("name", name)
                put("url", "https://appassets.androidplatform.net/file/$token/" + Uri.encode(name))
                put("size", sizeOf(u))
            })
        }
        val js = "window.hpOpenFiles(" + JSONObject.quote(arr.toString()) + ")"
        runOnUiThread { web.evaluateJavascript(js, null) }
    }

    // ───────────── legutóbbi fájlok ─────────────

    private fun recents(): JSONArray = try {
        JSONArray(prefs.getString("recent", "[]"))
    } catch (_: Exception) { JSONArray() }

    private fun addRecent(uris: List<Uri>) {
        val names = uris.map { nameOf(it) }
        val entry = JSONObject().apply {
            put("title", names.first())
            put("count", uris.size)
            put("time", System.currentTimeMillis())
            put("uris", JSONArray(uris.map { it.toString() }))
            put("names", JSONArray(names))
        }
        val old = recents()
        val out = JSONArray().put(entry)
        val key = entry.getJSONArray("uris").toString()
        for (k in 0 until old.length()) {
            val o = old.getJSONObject(k)
            if (o.optJSONArray("uris")?.toString() == key) continue
            if (out.length() >= 15) break
            out.put(o)
        }
        prefs.edit().putString("recent", out.toString()).apply()
    }

    private fun removeRecent(index: Int) {
        val old = recents()
        val out = JSONArray()
        for (k in 0 until old.length()) if (k != index) out.put(old.get(k))
        prefs.edit().putString("recent", out.toString()).apply()
    }

    // ───────────── híd a weboldal felé ─────────────

    inner class Bridge {
        @JavascriptInterface
        fun ready() {
            pageReady = true
            pendingUris?.let { pendingUris = null; openUris(it) }
        }

        @JavascriptInterface
        fun pickFiles() {
            runOnUiThread { picker.launch(arrayOf("*/*")) }
        }

        @JavascriptInterface
        fun getRecent(): String {
            val arr = recents()
            val out = JSONArray()
            for (k in 0 until arr.length()) {
                val o = arr.getJSONObject(k)
                out.put(JSONObject().apply {
                    put("title", o.optString("title"))
                    put("count", o.optInt("count", 1))
                    put("time", o.optLong("time"))
                    put("names", o.optJSONArray("names") ?: JSONArray())
                })
            }
            return out.toString()
        }

        @JavascriptInterface
        fun openRecent(index: Int): Boolean {
            val arr = recents()
            if (index !in 0 until arr.length()) return false
            val us = arr.getJSONObject(index).optJSONArray("uris") ?: return false
            val uris = (0 until us.length()).map { Uri.parse(us.getString(it)) }
            val ok = uris.all { u ->
                try { contentResolver.openInputStream(u)?.close(); true } catch (_: Exception) { false }
            }
            if (!ok) {
                removeRecent(index)
                return false
            }
            addRecent(uris)
            openUris(uris)
            return true
        }

        @JavascriptInterface
        fun removeRecentAt(index: Int) = removeRecent(index)

        @JavascriptInterface
        fun clearRecent() {
            prefs.edit().putString("recent", "[]").apply()
        }

        @JavascriptInterface
        fun saveImage(base64: String, name: String): Boolean {
            return try {
                val bytes = Base64.decode(base64.substringAfter(","), Base64.DEFAULT)
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, "$name.png")
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/3D Nezo")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return false
                contentResolver.openOutputStream(uri)?.use { it.write(bytes) } ?: return false
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                contentResolver.update(uri, values, null, null)
                true
            } catch (_: Exception) {
                false
            }
        }

        @JavascriptInterface
        fun toast(msg: String) {
            runOnUiThread { Toast.makeText(this@MainActivity, msg, Toast.LENGTH_SHORT).show() }
        }

        @JavascriptInterface
        fun sdk(): Int = Build.VERSION.SDK_INT
    }
}
