@file:OptIn(ExperimentalMaterial3Api::class)

package hu.taky.gtanaplo

import android.content.ActivityNotFoundException
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AddPhotoAlternate
import androidx.compose.material.icons.filled.CameraAlt
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.core.content.FileProvider
import coil.compose.AsyncImage
import java.io.File
import java.util.UUID

@Composable
fun PhotosScreen() {
    val ctx = LocalContext.current
    val store = remember { PhotoStore(ctx) }
    var photos by remember { mutableStateOf(store.load()) }
    var filter by rememberSaveable { mutableStateOf<String?>(null) }
    var editingId by rememberSaveable { mutableStateOf<String?>(null) }
    var camPath by rememberSaveable { mutableStateOf<String?>(null) }

    fun update(list: List<Photo>) {
        photos = list
        store.save(list)
    }

    fun add(f: File) {
        val p = Photo(UUID.randomUUID().toString(), f.name, "Egyéb", "", System.currentTimeMillis())
        update(listOf(p) + photos)
        editingId = p.id
    }

    val camLauncher = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val path = camPath
        camPath = null
        if (path != null) {
            val f = File(path)
            if (ok && f.exists() && f.length() > 0) add(f) else f.delete()
        }
    }
    val pickLauncher = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri != null) {
            val f = store.importUri(uri)
            if (f != null) add(f) else Toast.makeText(ctx, "Nem sikerült betölteni a képet.", Toast.LENGTH_SHORT).show()
        }
    }

    fun openCamera() {
        val f = store.newFile()
        camPath = f.absolutePath
        val uri = FileProvider.getUriForFile(ctx, "${ctx.packageName}.files", f)
        try {
            camLauncher.launch(uri)
        } catch (e: ActivityNotFoundException) {
            camPath = null
            Toast.makeText(ctx, "Nem találtam kamera alkalmazást.", Toast.LENGTH_SHORT).show()
        }
    }

    val cs = MaterialTheme.colorScheme
    val shown = if (filter == null) photos else photos.filter { it.tag == filter }

    Column(Modifier.fillMaxSize()) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Button(
                onClick = { openCamera() },
                modifier = Modifier.weight(1f),
                colors = ButtonDefaults.buttonColors(containerColor = cs.primary),
            ) {
                Icon(Icons.Filled.CameraAlt, contentDescription = null, modifier = Modifier.size(18.dp))
                Spacer(Modifier.width(8.dp))
                Text("Fotó a TV-ről")
            }
            OutlinedButton(
                onClick = {
                    pickLauncher.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                },
                modifier = Modifier.weight(1f),
            ) {
                Icon(Icons.Filled.AddPhotoAlternate, contentDescription = null, modifier = Modifier.size(18.dp), tint = cs.secondary)
                Spacer(Modifier.width(8.dp))
                Text("Galériából", color = cs.secondary)
            }
        }

        Row(
            Modifier.horizontalScroll(rememberScrollState()).padding(horizontal = 16.dp, vertical = 10.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            TagChip("Mind (${photos.size})", filter == null) { filter = null }
            TAGS.forEach { t ->
                val n = photos.count { it.tag == t }
                TagChip("$t ($n)", filter == t) { filter = if (filter == t) null else t }
            }
        }

        if (shown.isEmpty()) {
            Box(Modifier.fillMaxSize().padding(32.dp), contentAlignment = Alignment.Center) {
                Text(
                    if (photos.isEmpty())
                        "Még nincs fotód.\n\nLátsz valami jót a játékban? Egy titkos helyet, egy menő autót vagy egy vicces jelenetet? Fotózd le a TV-t, és címkézd fel, hogy később megtaláld."
                    else "Ebben a kategóriában még nincs fotó.",
                    color = cs.onSurfaceVariant,
                    textAlign = TextAlign.Center,
                )
            }
        } else {
            LazyVerticalGrid(
                columns = GridCells.Fixed(3),
                contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                items(shown, key = { it.id }) { p ->
                    Box(
                        Modifier.aspectRatio(1f).clip(RoundedCornerShape(10.dp))
                            .background(cs.surfaceVariant)
                            .clickable { editingId = p.id }
                    ) {
                        AsyncImage(
                            model = store.fileOf(p),
                            contentDescription = p.note.ifBlank { p.tag },
                            contentScale = ContentScale.Crop,
                            modifier = Modifier.fillMaxSize(),
                        )
                        Text(
                            p.tag,
                            style = MaterialTheme.typography.labelSmall,
                            color = Color.White,
                            modifier = Modifier.align(Alignment.BottomStart)
                                .padding(5.dp)
                                .background(Color(0xCC07040F), RoundedCornerShape(4.dp))
                                .padding(horizontal = 6.dp, vertical = 2.dp),
                        )
                    }
                }
            }
        }
    }

    val editing = photos.firstOrNull { it.id == editingId }
    if (editing != null) {
        PhotoDialog(
            photo = editing,
            file = store.fileOf(editing),
            onSave = { tag, note ->
                update(photos.map { if (it.id == editing.id) it.copy(tag = tag, note = note) else it })
                editingId = null
            },
            onDelete = {
                store.fileOf(editing).delete()
                update(photos.filterNot { it.id == editing.id })
                editingId = null
            },
            onDismiss = { editingId = null },
        )
    }
}

@Composable
private fun TagChip(label: String, selected: Boolean, onClick: () -> Unit) {
    val cs = MaterialTheme.colorScheme
    FilterChip(
        selected = selected,
        onClick = onClick,
        label = { Text(label) },
        colors = FilterChipDefaults.filterChipColors(
            selectedContainerColor = cs.secondaryContainer,
            selectedLabelColor = cs.secondary,
            labelColor = cs.onSurfaceVariant,
        ),
    )
}

@Composable
private fun PhotoDialog(
    photo: Photo,
    file: File,
    onSave: (String, String) -> Unit,
    onDelete: () -> Unit,
    onDismiss: () -> Unit,
) {
    var tag by remember(photo.id) { mutableStateOf(photo.tag) }
    var note by remember(photo.id) { mutableStateOf(photo.note) }
    var confirmDelete by remember(photo.id) { mutableStateOf(false) }
    val cs = MaterialTheme.colorScheme

    Dialog(onDismissRequest = onDismiss, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        Surface(
            modifier = Modifier.fillMaxWidth(0.94f),
            shape = RoundedCornerShape(16.dp),
            color = cs.surface,
        ) {
            Column(
                Modifier.verticalScroll(rememberScrollState()).padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                AsyncImage(
                    model = file,
                    contentDescription = null,
                    contentScale = ContentScale.Fit,
                    modifier = Modifier.fillMaxWidth().heightIn(max = 380.dp).clip(RoundedCornerShape(10.dp)),
                )
                Text(fmtDateTime(photo.time), style = MaterialTheme.typography.labelMedium, color = cs.onSurfaceVariant)
                Row(
                    Modifier.horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    TAGS.forEach { t -> TagChip(t, tag == t) { tag = t } }
                }
                OutlinedTextField(
                    value = note,
                    onValueChange = { note = it },
                    label = { Text("Jegyzet (pl. hol van, mit kell itt csinálni)") },
                    modifier = Modifier.fillMaxWidth(),
                    minLines = 2,
                )
                Row(verticalAlignment = Alignment.CenterVertically) {
                    TextButton(onClick = { if (confirmDelete) onDelete() else confirmDelete = true }) {
                        Text(if (confirmDelete) "Biztos? Törlés" else "Törlés", color = cs.primary)
                    }
                    Spacer(Modifier.weight(1f))
                    TextButton(onClick = onDismiss) { Text("Mégse", color = cs.onSurfaceVariant) }
                    Button(onClick = { onSave(tag, note.trim()) }) { Text("Mentés") }
                }
            }
        }
    }
}
