package hu.taky.kepjavito

import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapRegionDecoder
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.graphics.Rect
import android.net.Uri
import android.os.Environment
import android.provider.MediaStore
import androidx.exifinterface.media.ExifInterface
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

object ImageIO {

    /** Betölti a képet úgy, hogy a hosszabbik oldala legfeljebb maxSide legyen. second = kicsinyítve lett-e. */
    fun decode(ctx: Context, uri: Uri, maxSide: Int): Pair<Bitmap, Boolean> {
        var scaled = false
        val src = ImageDecoder.createSource(ctx.contentResolver, uri)
        val bmp = ImageDecoder.decodeBitmap(src) { decoder, info, _ ->
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            decoder.isMutableRequired = false
            val w = info.size.width
            val h = info.size.height
            val scale = min(1.0, maxSide.toDouble() / max(w, h))
            if (scale < 1.0) {
                scaled = true
                decoder.setTargetSize((w * scale).roundToInt().coerceAtLeast(1), (h * scale).roundToInt().coerceAtLeast(1))
            }
        }
        val argb = if (bmp.config != Bitmap.Config.ARGB_8888) bmp.copy(Bitmap.Config.ARGB_8888, false) else bmp
        return argb to scaled
    }

    /** A kép közepéből egy eredeti felbontású részlet (a zaj és az élesség megítéléséhez). */
    @Suppress("DEPRECATION")
    fun centerCrop(ctx: Context, uri: Uri, size: Int): Bitmap? {
        try {
            val rot = ctx.contentResolver.openInputStream(uri)?.use { ExifInterface(it).rotationDegrees } ?: 0
            ctx.contentResolver.openInputStream(uri)?.use { ins ->
                val dec = BitmapRegionDecoder.newInstance(ins, false) ?: return null
                val cw = min(size, dec.width)
                val ch = min(size, dec.height)
                val l = (dec.width - cw) / 2
                val t = (dec.height - ch) / 2
                val opts = BitmapFactory.Options().apply { inPreferredConfig = Bitmap.Config.ARGB_8888 }
                val bmp = dec.decodeRegion(Rect(l, t, l + cw, t + ch), opts)
                dec.recycle()
                if (bmp == null) return null
                return if (rot != 0) {
                    Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, Matrix().apply { postRotate(rot.toFloat()) }, true)
                } else bmp
            }
        } catch (_: Exception) {
        }
        // tartalék: középső részlet egy kisebb felbontású betöltésből
        return try {
            val (b, _) = decode(ctx, uri, 3000)
            val cw = min(size, b.width)
            val ch = min(size, b.height)
            Bitmap.createBitmap(b, (b.width - cw) / 2, (b.height - ch) / 2, cw, ch)
        } catch (_: Exception) {
            null
        }
    }

    /** JPEG mentése a galériába: Képek/Kepjavito mappa. */
    fun saveJpeg(ctx: Context, bmp: Bitmap, name: String): Uri? {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, name)
            put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
            put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Kepjavito")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val resolver = ctx.contentResolver
        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return null
        resolver.openOutputStream(uri)?.use { out -> bmp.compress(Bitmap.CompressFormat.JPEG, 95, out) }
        values.clear()
        values.put(MediaStore.Images.Media.IS_PENDING, 0)
        resolver.update(uri, values, null, null)
        return uri
    }
}
