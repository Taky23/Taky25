package hu.taky.gtanaplo

import android.content.Context
import android.net.Uri
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

data class Photo(
    val id: String,
    val file: String,
    val tag: String,
    val note: String,
    val time: Long,
)

val TAGS = listOf("Helyszín", "Autó", "Titok", "Vicces", "Egyéb")

class PhotoStore(private val ctx: Context) {
    private val dir: File = File(ctx.filesDir, "photos").apply { mkdirs() }
    private val meta = File(ctx.filesDir, "photos.json")

    fun load(): List<Photo> = try {
        val arr = JSONArray(meta.readText())
        (0 until arr.length()).map { i ->
            val o = arr.getJSONObject(i)
            Photo(
                id = o.getString("id"),
                file = o.getString("file"),
                tag = o.optString("tag", "Egyéb"),
                note = o.optString("note", ""),
                time = o.getLong("time"),
            )
        }.filter { File(dir, it.file).exists() }.sortedByDescending { it.time }
    } catch (e: Exception) {
        emptyList()
    }

    fun save(list: List<Photo>) {
        val arr = JSONArray()
        list.forEach {
            arr.put(
                JSONObject()
                    .put("id", it.id)
                    .put("file", it.file)
                    .put("tag", it.tag)
                    .put("note", it.note)
                    .put("time", it.time)
            )
        }
        meta.writeText(arr.toString())
    }

    fun newFile(): File = File(dir, "img_${System.currentTimeMillis()}.jpg")

    fun fileOf(p: Photo): File = File(dir, p.file)

    fun importUri(uri: Uri): File? = try {
        val f = newFile()
        ctx.contentResolver.openInputStream(uri)!!.use { input ->
            f.outputStream().use { input.copyTo(it) }
        }
        f
    } catch (e: Exception) {
        null
    }
}
