package hu.taky.kepjavito

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Color as AColor
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

private val Teal = Color(0xFF4FD1C5)
private val Amber = Color(0xFFFFC857)
private val Colors = darkColorScheme(
    primary = Teal, onPrimary = Color(0xFF06201D),
    secondary = Amber, onSecondary = Color(0xFF2A1F00),
    background = Color(0xFF0E1114), onBackground = Color(0xFFE8EEF2),
    surface = Color(0xFF171C21), onSurface = Color(0xFFE8EEF2),
    surfaceVariant = Color(0xFF222A31), onSurfaceVariant = Color(0xFF9AA8B3),
    secondaryContainer = Color(0xFF1E3A37), onSecondaryContainer = Teal,
)

@Suppress("DEPRECATION")
private fun sharedUri(intent: Intent): Uri? =
    if (Build.VERSION.SDK_INT >= 33) intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
    else intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(AColor.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(AColor.TRANSPARENT),
        )
        val shared: Uri? = if (intent?.action == Intent.ACTION_SEND) sharedUri(intent) else null
        setContent { MaterialTheme(colorScheme = Colors) { App(shared) } }
    }
}

private const val PREVIEW_SIDE = 1400
private const val CROP_SIDE = 900
private const val SAVE_SIDE = 3200
private const val SAVE_SIDE_UPSCALE = 2048

@Composable
fun App(initial: Uri?) {
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    var uri by remember { mutableStateOf<Uri?>(null) }
    var full by remember { mutableStateOf<Bitmap?>(null) }
    var crop by remember { mutableStateOf<Bitmap?>(null) }
    var params by remember { mutableStateOf(Params()) }
    var detailView by remember { mutableStateOf(false) }
    var upscale by remember { mutableStateOf(false) }
    var result by remember { mutableStateOf<Bitmap?>(null) }
    var loading by remember { mutableStateOf(false) }
    var working by remember { mutableStateOf(false) }
    var saving by remember { mutableStateOf(false) }

    fun load(u: Uri) {
        uri = u
        loading = true
        result = null
        scope.launch {
            try {
                val f = withContext(Dispatchers.IO) { ImageIO.decode(ctx, u, PREVIEW_SIDE).first }
                val c = withContext(Dispatchers.IO) { ImageIO.centerCrop(ctx, u, CROP_SIDE) }
                full = f
                crop = c
                params = withContext(Dispatchers.Default) { Enhancer.analyze(f, c) }
            } catch (e: Exception) {
                Toast.makeText(ctx, "Nem sikerült megnyitni a képet.", Toast.LENGTH_LONG).show()
                uri = null
            } finally {
                loading = false
            }
        }
    }

    LaunchedEffect(Unit) { if (initial != null) load(initial) }

    val picker = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { u ->
        if (u != null) load(u)
    }
    fun pick() = picker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))

    val before = if (detailView) (crop ?: full) else full
    LaunchedEffect(before, params, upscale, detailView) {
        val b = before ?: return@LaunchedEffect
        delay(120)
        working = true
        val r = withContext(Dispatchers.Default) {
            Enhancer.process(b, params, upscale = upscale && detailView, nativeGrid = detailView && crop != null)
        }
        result = r
        working = false
    }

    fun save() {
        val u = uri ?: return
        saving = true
        scope.launch {
            val msg = withContext(Dispatchers.Default) {
                try {
                    var cap = if (upscale) SAVE_SIDE_UPSCALE else SAVE_SIDE
                    var out: Bitmap? = null
                    while (out == null) {
                        try {
                            val (src, scaled) = ImageIO.decode(ctx, u, cap)
                            out = Enhancer.process(src, params, upscale, nativeGrid = !scaled)
                        } catch (e: OutOfMemoryError) {
                            if (cap <= 1200) throw e
                            cap = (cap * 0.75f).toInt()
                            System.gc()
                        }
                    }
                    val name = "kepjavito_${System.currentTimeMillis()}.jpg"
                    ImageIO.saveJpeg(ctx, out, name) ?: throw IllegalStateException("mentés")
                    "Elmentve: Képek/Kepjavito (${out.width}×${out.height})"
                } catch (e: Throwable) {
                    "Hiba mentés közben: ${e.message ?: e.javaClass.simpleName}"
                }
            }
            saving = false
            Toast.makeText(ctx, msg, Toast.LENGTH_LONG).show()
        }
    }

    val cs = MaterialTheme.colorScheme
    Column(
        Modifier.fillMaxSize().background(cs.background).statusBarsPadding().navigationBarsPadding()
            .verticalScroll(rememberScrollState()).padding(horizontal = 16.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text("KÉPJAVÍTÓ", color = cs.primary, fontWeight = FontWeight.Black, fontSize = 24.sp, letterSpacing = 2.sp)
        Text("Élesítés, zajszűrés, fény és szín javítása – mesterséges intelligencia nélkül, a telefonon.",
            color = cs.onSurfaceVariant, fontSize = 13.sp)

        if (uri == null) {
            Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(16.dp), color = cs.surface) {
                Column(Modifier.padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Text("Válassz egy képet a galériából.", color = cs.onSurface, textAlign = TextAlign.Center)
                    Text("Tipp: a Galériában a Megosztás → Képjavító is működik.", color = cs.onSurfaceVariant,
                        fontSize = 12.sp, textAlign = TextAlign.Center)
                    Button(onClick = { pick() }, modifier = Modifier.fillMaxWidth().height(52.dp)) {
                        Text("Kép kiválasztása", fontWeight = FontWeight.Bold)
                    }
                }
            }
            return@Column
        }

        if (loading || before == null) {
            Box(Modifier.fillMaxWidth().height(260.dp), contentAlignment = Alignment.Center) {
                CircularProgressIndicator(color = cs.primary)
            }
            return@Column
        }

        Compare(before = before, after = result ?: before)
        if (working) LinearProgressIndicator(Modifier.fillMaxWidth(), color = cs.primary)

        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            ViewChip("Teljes kép", !detailView) { detailView = false }
            ViewChip("Részlet 100%", detailView) { detailView = true }
        }
        Text(
            if (detailView) "A kép közepe eredeti felbontásban: így látszik igazán az élesítés, a zajszűrés és a kockásság."
            else "Húzd a csúszkát a képen: bal oldalt a javított, jobb oldalt az eredeti.",
            color = cs.onSurfaceVariant, fontSize = 12.sp,
        )

        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Button(onClick = {
                full?.let { f ->
                    scope.launch { params = withContext(Dispatchers.Default) { Enhancer.analyze(f, crop) } }
                }
            }, colors = ButtonDefaults.buttonColors(containerColor = cs.secondary, contentColor = cs.onSecondary)) {
                Text("✨ Automatikus", fontWeight = FontWeight.Bold)
            }
            OutlinedButton(onClick = { params = Params() }) { Text("Eredeti") }
            OutlinedButton(onClick = { pick() }) { Text("Másik kép") }
        }

        Section("Élesség és zaj") {
            Knob("Élesítés", params.sharpen) { params = params.copy(sharpen = it) }
            Knob("Zajszűrés", params.denoise) { params = params.copy(denoise = it) }
            Knob("Kockásság csökkentése (JPEG)", params.deblock) { params = params.copy(deblock = it) }
        }
        Section("Fény") {
            Knob("Automatikus kontraszt", params.levels) { params = params.copy(levels = it) }
            Knob("Árnyékok világosítása", params.shadows) { params = params.copy(shadows = it) }
            Knob("Csúcsfények visszafogása", params.highlights) { params = params.copy(highlights = it) }
            Knob("Részletkiemelés (HDR)", params.detail) { params = params.copy(detail = it) }
        }
        Section("Szín") {
            Knob("Fehéregyensúly (automatikus)", params.whiteBalance) { params = params.copy(whiteBalance = it) }
            Knob("Élénkség", params.vibrance) { params = params.copy(vibrance = it) }
        }
        Section("Méret") {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("2× nagyítás", color = cs.onSurface)
                    Text("Mentéskor kétszer akkora lesz a kép (a Részlet nézetben előre látod).",
                        color = cs.onSurfaceVariant, fontSize = 12.sp)
                }
                Switch(checked = upscale, onCheckedChange = { upscale = it },
                    colors = SwitchDefaults.colors(checkedTrackColor = cs.primary))
            }
        }

        Button(
            onClick = { save() }, enabled = !saving,
            modifier = Modifier.fillMaxWidth().height(56.dp),
        ) {
            if (saving) {
                CircularProgressIndicator(Modifier.size(22.dp), color = cs.onPrimary, strokeWidth = 2.dp)
                Spacer(Modifier.width(10.dp))
                Text("Feldolgozás…", fontWeight = FontWeight.Bold)
            } else {
                Text("Mentés a galériába", fontWeight = FontWeight.Black, fontSize = 16.sp)
            }
        }
        Text("Az eredeti kép megmarad, a javított új fájlként kerül a Képek/Kepjavito mappába.",
            color = cs.onSurfaceVariant, fontSize = 12.sp)
        Spacer(Modifier.height(8.dp))
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun ViewChip(label: String, selected: Boolean, onClick: () -> Unit) {
    val cs = MaterialTheme.colorScheme
    FilterChip(
        selected = selected, onClick = onClick, label = { Text(label) },
        colors = FilterChipDefaults.filterChipColors(
            selectedContainerColor = cs.secondaryContainer, selectedLabelColor = cs.primary,
            labelColor = cs.onSurfaceVariant,
        ),
    )
}

@Composable
private fun Section(title: String, content: @Composable () -> Unit) {
    val cs = MaterialTheme.colorScheme
    Surface(Modifier.fillMaxWidth(), shape = RoundedCornerShape(16.dp), color = cs.surface) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(title.uppercase(), color = cs.onSurfaceVariant, fontSize = 12.sp, letterSpacing = 1.5.sp,
                fontWeight = FontWeight.Bold)
            content()
        }
    }
}

@Composable
private fun Knob(label: String, value: Float, onChange: (Float) -> Unit) {
    val cs = MaterialTheme.colorScheme
    Column {
        Row(Modifier.fillMaxWidth()) {
            Text(label, color = cs.onSurface, modifier = Modifier.weight(1f), fontSize = 14.sp)
            Text("${(value * 100).toInt()}%", color = if (value > 0.01f) cs.primary else cs.onSurfaceVariant, fontSize = 14.sp)
        }
        Slider(
            value = value, onValueChange = onChange, valueRange = 0f..1f,
            colors = SliderDefaults.colors(thumbColor = cs.primary, activeTrackColor = cs.primary),
        )
    }
}

/** Előtte/utána összehasonlítás: a csúszkától balra a javított, jobbra az eredeti. */
@Composable
private fun Compare(before: Bitmap, after: Bitmap) {
    var split by remember { mutableFloatStateOf(0.5f) }
    val ratio = before.width.toFloat() / before.height.toFloat()
    Box(
        Modifier.fillMaxWidth().aspectRatio(ratio.coerceIn(0.4f, 2.5f)).clip(RoundedCornerShape(12.dp))
            .pointerInput(Unit) {
                detectHorizontalDragGestures { change, _ ->
                    split = (change.position.x / size.width).coerceIn(0f, 1f)
                }
            }
            .pointerInput(Unit) {
                detectTapGestures { pos -> split = (pos.x / size.width).coerceIn(0f, 1f) }
            }
    ) {
        Image(before.asImageBitmap(), contentDescription = "Eredeti", modifier = Modifier.fillMaxSize(),
            contentScale = ContentScale.FillBounds)
        Image(
            after.asImageBitmap(), contentDescription = "Javított",
            modifier = Modifier.fillMaxSize().drawWithContent {
                clipRect(right = size.width * split) { this@drawWithContent.drawContent() }
            },
            contentScale = ContentScale.FillBounds,
        )
        Canvas(Modifier.fillMaxSize()) {
            val x = size.width * split
            drawLine(Color.White, Offset(x, 0f), Offset(x, size.height), strokeWidth = 4f)
            drawCircle(Color.White, radius = 18f, center = Offset(x, size.height / 2f))
            drawCircle(Color(0xFF0E1114), radius = 12f, center = Offset(x, size.height / 2f))
        }
        Text("JAVÍTOTT", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold,
            modifier = Modifier.align(Alignment.TopStart).padding(8.dp)
                .background(Color(0x99000000), RoundedCornerShape(6.dp)).padding(horizontal = 6.dp, vertical = 2.dp))
        Text("EREDETI", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold,
            modifier = Modifier.align(Alignment.TopEnd).padding(8.dp)
                .background(Color(0x99000000), RoundedCornerShape(6.dp)).padding(horizontal = 6.dp, vertical = 2.dp))
    }
}
