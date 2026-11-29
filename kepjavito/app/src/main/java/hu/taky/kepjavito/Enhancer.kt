package hu.taky.kepjavito

import android.graphics.Bitmap
import java.util.concurrent.Executors
import java.util.concurrent.Future
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sign

/** Minden érték 0..1 között; 0 = nincs hatás. */
data class Params(
    val sharpen: Float = 0f,
    val denoise: Float = 0f,
    val deblock: Float = 0f,
    val levels: Float = 0f,
    val shadows: Float = 0f,
    val highlights: Float = 0f,
    val detail: Float = 0f,
    val whiteBalance: Float = 0f,
    val vibrance: Float = 0f,
)

/** A kép három színcsatornája lebegőpontosan (0..1). */
class Planes(val w: Int, val h: Int) {
    val c: Array<FloatArray> = Array(3) { FloatArray(w * h) }
}

/**
 * Klasszikus képfeldolgozás, mesterséges intelligencia nélkül:
 * élmegtartó zajszűrés (guided filter), JPEG-kockásság simítása, automatikus
 * szintek és fehéregyensúly, helyi kontraszt (árnyék/csúcsfény), élénkség,
 * Catmull-Rom nagyítás és élesítés (unsharp mask küszöbbel).
 */
object Enhancer {
    private val nThreads = Runtime.getRuntime().availableProcessors().coerceIn(2, 8)
    private val pool = Executors.newFixedThreadPool(nThreads)

    private fun par(n: Int, body: (Int, Int) -> Unit) {
        if (n <= 0) return
        val chunk = (n + nThreads - 1) / nThreads
        val fs = ArrayList<Future<*>>()
        var s = 0
        while (s < n) {
            val a = s
            val e = min(n, s + chunk)
            fs += pool.submit(Runnable { body(a, e) })
            s = e
        }
        fs.forEach { it.get() }
    }

    // ───────────── átalakítás ─────────────

    fun fromBitmap(b: Bitmap): Planes {
        val w = b.width
        val h = b.height
        val px = IntArray(w * h)
        b.getPixels(px, 0, w, 0, 0, w, h)
        val p = Planes(w, h)
        val r = p.c[0]; val g = p.c[1]; val bl = p.c[2]
        par(h) { y0, y1 ->
            for (i in y0 * w until y1 * w) {
                val v = px[i]
                r[i] = ((v shr 16) and 255) / 255f
                g[i] = ((v shr 8) and 255) / 255f
                bl[i] = (v and 255) / 255f
            }
        }
        return p
    }

    fun toBitmap(p: Planes): Bitmap {
        val w = p.w
        val px = IntArray(p.w * p.h)
        val r = p.c[0]; val g = p.c[1]; val b = p.c[2]
        par(p.h) { y0, y1 ->
            for (i in y0 * w until y1 * w) {
                val rr = (r[i] * 255f + 0.5f).toInt().coerceIn(0, 255)
                val gg = (g[i] * 255f + 0.5f).toInt().coerceIn(0, 255)
                val bb = (b[i] * 255f + 0.5f).toInt().coerceIn(0, 255)
                px[i] = (0xFF shl 24) or (rr shl 16) or (gg shl 8) or bb
            }
        }
        return Bitmap.createBitmap(px, p.w, p.h, Bitmap.Config.ARGB_8888)
    }

    // ───────────── alapműveletek ─────────────

    /** Doboz-elmosás, sugár r; dst lehet ugyanaz, mint src. */
    private fun box(src: FloatArray, dst: FloatArray, tmp: FloatArray, w: Int, h: Int, r: Int) {
        par(h) { y0, y1 ->
            for (y in y0 until y1) {
                val o = y * w
                var sum = 0f
                var cnt = 0
                for (i in 0..min(r, w - 1)) { sum += src[o + i]; cnt++ }
                for (x in 0 until w) {
                    tmp[o + x] = sum / cnt
                    val add = x + r + 1
                    if (add < w) { sum += src[o + add]; cnt++ }
                    val rem = x - r
                    if (rem >= 0) { sum -= src[o + rem]; cnt-- }
                }
            }
        }
        par(w) { x0, x1 ->
            for (x in x0 until x1) {
                var sum = 0f
                var cnt = 0
                for (i in 0..min(r, h - 1)) { sum += tmp[i * w + x]; cnt++ }
                for (y in 0 until h) {
                    dst[y * w + x] = sum / cnt
                    val add = y + r + 1
                    if (add < h) { sum += tmp[add * w + x]; cnt++ }
                    val rem = y - r
                    if (rem >= 0) { sum -= tmp[rem * w + x]; cnt-- }
                }
            }
        }
    }

    private class Work(n: Int) {
        val tmp = FloatArray(n)
        val a = FloatArray(n)
        val b = FloatArray(n)
        val c = FloatArray(n)
    }

    /** Élmegtartó simítás (guided filter, önmagával vezérelve). out lehet ugyanaz, mint p. */
    private fun guided(p: FloatArray, out: FloatArray, w: Int, h: Int, r: Int, eps: Float, wk: Work) {
        val a = wk.a; val b = wk.b; val c = wk.c
        par(h) { y0, y1 -> for (i in y0 * w until y1 * w) { val v = p[i]; a[i] = v * v } }
        box(a, b, wk.tmp, w, h, r)              // b = átlag(I*I)
        box(p, a, wk.tmp, w, h, r)              // a = átlag(I)
        par(h) { y0, y1 ->
            for (i in y0 * w until y1 * w) {
                val mI = a[i]
                val v = max(0f, b[i] - mI * mI)
                val aa = v / (v + eps)
                b[i] = aa
                a[i] = mI - aa * mI
            }
        }
        box(b, c, wk.tmp, w, h, r)
        box(a, b, wk.tmp, w, h, r)
        par(h) { y0, y1 -> for (i in y0 * w until y1 * w) out[i] = c[i] * p[i] + b[i] }
    }

    private fun luma(p: Planes, out: FloatArray) {
        val r = p.c[0]; val g = p.c[1]; val b = p.c[2]
        par(p.h) { y0, y1 -> for (i in y0 * p.w until y1 * p.w) out[i] = 0.299f * r[i] + 0.587f * g[i] + 0.114f * b[i] }
    }

    // ───────────── lépések ─────────────

    private fun fixEdge(c: FloatArray, i0: Int, i1: Int, i2: Int, i3: Int, t: Float, k: Float) {
        val a2 = c[i0]; val a = c[i1]; val b = c[i2]; val b2 = c[i3]
        val d = b - a
        if (abs(d) < t && abs(a - a2) < t * 0.5f && abs(b2 - b) < t * 0.5f) {
            val q = d * k
            c[i1] = a + q * 0.375f
            c[i2] = b - q * 0.375f
            c[i0] = a2 + q * 0.125f
            c[i3] = b2 - q * 0.125f
        }
    }

    /** JPEG 8×8-as kockák határainak simítása (csak eredeti felbontásnál van értelme). */
    private fun deblock(p: Planes, s: Float) {
        val w = p.w; val h = p.h
        val t = 0.02f + 0.06f * s
        for (ch in p.c) {
            par(h) { y0, y1 ->
                for (y in y0 until y1) {
                    val o = y * w
                    var x = 8
                    while (x < w - 1) { fixEdge(ch, o + x - 2, o + x - 1, o + x, o + x + 1, t, s); x += 8 }
                }
            }
            par(w) { x0, x1 ->
                for (x in x0 until x1) {
                    var y = 8
                    while (y < h - 1) { fixEdge(ch, (y - 2) * w + x, (y - 1) * w + x, y * w + x, (y + 1) * w + x, t, s); y += 8 }
                }
            }
        }
    }

    /** Zajszűrés: fényesség finoman, színzaj erősebben, élek megtartásával. */
    private fun denoise(p: Planes, s: Float, wk: Work) {
        val r = p.c[0]; val g = p.c[1]; val b = p.c[2]
        par(p.h) { y0, y1 ->
            for (i in y0 * p.w until y1 * p.w) {
                val y = 0.299f * r[i] + 0.587f * g[i] + 0.114f * b[i]
                val cb = (b[i] - y) * 0.564f
                val cr = (r[i] - y) * 0.713f
                r[i] = y; g[i] = cb; b[i] = cr
            }
        }
        val rad = 2 + (s * 3f).roundToInt()
        guided(r, r, p.w, p.h, rad, 0.0003f + 0.004f * s * s, wk)
        val radC = rad + 2
        val epsC = 0.001f + 0.02f * s * s
        guided(g, g, p.w, p.h, radC, epsC, wk)
        guided(b, b, p.w, p.h, radC, epsC, wk)
        par(p.h) { y0, y1 ->
            for (i in y0 * p.w until y1 * p.w) {
                val y = r[i]; val cb = g[i]; val cr = b[i]
                r[i] = y + 1.403f * cr
                g[i] = y - 0.344f * cb - 0.714f * cr
                b[i] = y + 1.773f * cb
            }
        }
    }

    private fun wbGains(p: Planes): FloatArray? {
        val r = p.c[0]; val g = p.c[1]; val b = p.c[2]
        var sr = 0.0; var sg = 0.0; var sb = 0.0; var n = 0
        var i = 0
        while (i < r.size) {
            val rr = r[i]; val gg = g[i]; val bb = b[i]
            val mx = max(rr, max(gg, bb)); val mn = min(rr, min(gg, bb))
            val y = 0.299f * rr + 0.587f * gg + 0.114f * bb
            if (y > 0.08f && y < 0.92f && mx - mn < 0.3f) { sr += rr; sg += gg; sb += bb; n++ }
            i += 3
        }
        if (n < 200) return null
        val avg = (sr + sg + sb) / 3.0
        return floatArrayOf(
            (avg / sr).toFloat().coerceIn(0.7f, 1.4f),
            (avg / sg).toFloat().coerceIn(0.7f, 1.4f),
            (avg / sb).toFloat().coerceIn(0.7f, 1.4f),
        )
    }

    /** Automatikus fehéregyensúly (szürkevilág-elv a közel semleges pontokon). */
    private fun whiteBalance(p: Planes, s: Float) {
        val gains = wbGains(p) ?: return
        for (ch in 0..2) {
            val k = 1f + (gains[ch] - 1f) * s
            val a = p.c[ch]
            par(p.h) { y0, y1 -> for (i in y0 * p.w until y1 * p.w) a[i] *= k }
        }
    }

    /** Automatikus szintek: a fakó, szürkés kép kontrasztját kiterjeszti. */
    private fun levels(p: Planes, s: Float) {
        val r = p.c[0]; val g = p.c[1]; val b = p.c[2]
        val hist = IntArray(1024)
        var total = 0
        var i = 0
        while (i < r.size) {
            val y = (0.299f * r[i] + 0.587f * g[i] + 0.114f * b[i]).coerceIn(0f, 1f)
            hist[(y * 1023f).toInt()]++
            total++
            i += 2
        }
        if (total == 0) return
        var acc = 0; var lo = 0f; var hi = 1f
        for (k in 0 until 1024) { acc += hist[k]; if (acc >= total * 0.004f) { lo = k / 1023f; break } }
        acc = 0
        for (k in 1023 downTo 0) { acc += hist[k]; if (acc >= total * 0.004f) { hi = k / 1023f; break } }
        val lo2 = lo * s
        val hi2 = 1f - (1f - hi) * s
        if (hi2 - lo2 < 0.2f) return
        val scale = 1f / (hi2 - lo2)
        for (ch in p.c) par(p.h) { y0, y1 -> for (j in y0 * p.w until y1 * p.w) ch[j] = (ch[j] - lo2) * scale }
    }

    /** Árnyékok világosítása, csúcsfények visszafogása és részletkiemelés (helyi kontraszt). */
    private fun tone(p: Planes, detail: Float, sh: Float, hl: Float, wk: Work) {
        val n = p.w * p.h
        val yA = FloatArray(n)
        val base = FloatArray(n)
        luma(p, yA)
        System.arraycopy(yA, 0, base, 0, n)
        guided(base, base, p.w, p.h, max(4, min(p.w, p.h) / 40), 0.015f, wk)
        val r = p.c[0]; val g = p.c[1]; val b = p.c[2]
        par(p.h) { y0, y1 ->
            for (i in y0 * p.w until y1 * p.w) {
                val y = yA[i]
                val bs = base[i].coerceIn(0f, 1f)
                val det = y - bs
                var b1 = bs + sh * 1.1f * bs * (1f - bs) * (1f - bs)
                b1 -= hl * 1.1f * b1 * b1 * (1f - b1)
                val yn = b1 + det * (1f + 1.6f * detail)
                if (y > 0.04f) {
                    val k = (yn / y).coerceIn(0.2f, 4f)
                    r[i] *= k; g[i] *= k; b[i] *= k
                } else {
                    val d = yn - y
                    r[i] += d; g[i] += d; b[i] += d
                }
            }
        }
    }

    /** Élénkség: a fakó színeket jobban, a már élénkeket alig erősíti. */
    private fun vibrance(p: Planes, v: Float) {
        val r = p.c[0]; val g = p.c[1]; val b = p.c[2]
        par(p.h) { y0, y1 ->
            for (i in y0 * p.w until y1 * p.w) {
                val rr = r[i]; val gg = g[i]; val bb = b[i]
                val mx = max(rr, max(gg, bb)); val mn = min(rr, min(gg, bb))
                val sat = (mx - mn).coerceIn(0f, 1f)
                val y = 0.299f * rr + 0.587f * gg + 0.114f * bb
                val k = 1f + v * (1f - sat) * 0.9f
                r[i] = y + (rr - y) * k
                g[i] = y + (gg - y) * k
                b[i] = y + (bb - y) * k
            }
        }
    }

    private fun catmull(t: Float): FloatArray {
        val t2 = t * t; val t3 = t2 * t
        return floatArrayOf(
            0.5f * (-t3 + 2f * t2 - t),
            0.5f * (3f * t3 - 5f * t2 + 2f),
            0.5f * (-3f * t3 + 4f * t2 + t),
            0.5f * (t3 - t2),
        )
    }
    private val W25 = catmull(0.25f)
    private val W75 = catmull(0.75f)

    /** 2× nagyítás Catmull-Rom (bikubikus) szűrővel. */
    private fun upscale2(p: Planes): Planes {
        val w = p.w; val h = p.h
        val bw = w * 2; val bh = h * 2
        val out = Planes(bw, bh)
        val tmp = FloatArray(bw * h)
        for (ch in 0..2) {
            val s = p.c[ch]; val d = out.c[ch]
            par(h) { y0, y1 ->
                for (y in y0 until y1) {
                    val o = y * w; val oo = y * bw
                    for (x in 0 until bw) {
                        val sx = (x + 0.5f) / 2f - 0.5f
                        val x0 = floor(sx).toInt()
                        val wt = if (sx - x0 > 0.5f) W75 else W25
                        var acc = 0f
                        for (k in 0..3) acc += s[o + (x0 - 1 + k).coerceIn(0, w - 1)] * wt[k]
                        tmp[oo + x] = acc
                    }
                }
            }
            par(bw) { x0, x1 ->
                for (x in x0 until x1) {
                    for (y in 0 until bh) {
                        val sy = (y + 0.5f) / 2f - 0.5f
                        val yy = floor(sy).toInt()
                        val wt = if (sy - yy > 0.5f) W75 else W25
                        var acc = 0f
                        for (k in 0..3) acc += tmp[(yy - 1 + k).coerceIn(0, h - 1) * bw + x] * wt[k]
                        d[y * bw + x] = acc
                    }
                }
            }
        }
        return out
    }

    /** Élesítés küszöbbel (a finom zajt nem élesíti), túllövés-korláttal (nincs „glória”). */
    private fun sharpen(p: Planes, s: Float, radius: Int) {
        val n = p.w * p.h
        val yA = FloatArray(n)
        val blur = FloatArray(n)
        val tmp = FloatArray(n)
        luma(p, yA)
        box(yA, blur, tmp, p.w, p.h, radius)
        box(blur, blur, tmp, p.w, p.h, radius)
        val amt = s * 2.2f
        val th = 0.008f
        val r = p.c[0]; val g = p.c[1]; val b = p.c[2]
        par(p.h) { y0, y1 ->
            for (i in y0 * p.w until y1 * p.w) {
                val hp = yA[i] - blur[i]
                val m = abs(hp) - th
                if (m > 0f) {
                    val d = (sign(hp) * m * amt).coerceIn(-0.12f, 0.12f)
                    r[i] += d; g[i] += d; b[i] += d
                }
            }
        }
    }

    // ───────────── teljes folyamat ─────────────

    /**
     * @param nativeGrid igaz, ha a kép az eredeti felbontásában van (csak ekkor van értelme a kockásság-simításnak)
     */
    fun process(src: Bitmap, p: Params, upscale: Boolean, nativeGrid: Boolean): Bitmap {
        var pl = fromBitmap(src)
        run {
            val needWork = p.denoise > 0.01f || p.detail > 0.01f || p.shadows > 0.01f || p.highlights > 0.01f
            val wk = if (needWork) Work(pl.w * pl.h) else null
            if (p.deblock > 0.01f && nativeGrid) deblock(pl, p.deblock)
            if (p.denoise > 0.01f) denoise(pl, p.denoise, wk!!)
            if (p.whiteBalance > 0.01f) whiteBalance(pl, p.whiteBalance)
            if (p.levels > 0.01f) levels(pl, p.levels)
            if (p.detail > 0.01f || p.shadows > 0.01f || p.highlights > 0.01f) tone(pl, p.detail, p.shadows, p.highlights, wk!!)
            if (p.vibrance > 0.01f) vibrance(pl, p.vibrance)
        }
        var sharpRadius = 1
        if (upscale) {
            pl = upscale2(pl)
            sharpRadius = 2
        }
        if (p.sharpen > 0.01f) sharpen(pl, p.sharpen, sharpRadius)
        return toBitmap(pl)
    }

    // ───────────── automatikus beállítás ─────────────

    /** Megvizsgálja a képet, és javasol beállításokat. crop: eredeti felbontású részlet (zaj, kockásság). */
    fun analyze(full: Bitmap, crop: Bitmap?): Params {
        val pf = fromBitmap(full)
        val n = pf.w * pf.h
        val y = FloatArray(n)
        luma(pf, y)
        var sum = 0.0
        var bright = 0
        for (v in y) { sum += v; if (v > 0.97f) bright++ }
        val meanY = (sum / n).toFloat()
        val brightFrac = bright.toFloat() / n
        val gains = wbGains(pf)
        val cast = gains?.maxOf { abs(it - 1f) } ?: 0f

        var denoise = 0.15f
        var deblock = 0f
        if (crop != null) {
            val pc = fromBitmap(crop)
            val m = pc.w * pc.h
            val yc = FloatArray(m)
            luma(pc, yc)
            val blur = FloatArray(m)
            box(yc, blur, FloatArray(m), pc.w, pc.h, 1)
            val diffs = FloatArray(m)
            for (i in 0 until m) diffs[i] = abs(yc[i] - blur[i])
            diffs.sort()
            val sigma = diffs[m / 2] * 1.4826f
            denoise = ((sigma - 0.004f) / 0.014f).coerceIn(0.05f, 0.8f)

            var onB = 0.0; var offB = 0.0; var cOn = 0; var cOff = 0
            for (yy in 0 until pc.h) {
                val o = yy * pc.w
                for (x in 1 until pc.w) {
                    val d = abs(yc[o + x] - yc[o + x - 1]).toDouble()
                    if (x % 8 == 0) { onB += d; cOn++ } else { offB += d; cOff++ }
                }
            }
            if (cOn > 0 && cOff > 0 && offB > 0) {
                val ratio = ((onB / cOn) / (offB / cOff)).toFloat()
                deblock = ((ratio - 1.08f) * 2.5f).coerceIn(0f, 0.8f)
            }
        }
        return Params(
            sharpen = (0.45f - denoise * 0.25f).coerceIn(0.2f, 0.5f),
            denoise = denoise,
            deblock = deblock,
            levels = 0.7f,
            shadows = when { meanY < 0.3f -> 0.5f; meanY < 0.45f -> 0.3f; else -> 0.15f },
            highlights = if (brightFrac > 0.015f) 0.4f else 0.1f,
            detail = 0.3f,
            whiteBalance = if (cast > 0.06f) 0.7f else 0.3f,
            vibrance = 0.25f,
        )
    }
}
