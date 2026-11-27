@file:OptIn(ExperimentalMaterial3Api::class)

package hu.taky.gtanaplo

import android.Manifest
import android.os.Build
import android.widget.Toast
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import java.time.DayOfWeek
import java.time.LocalDate

@Composable
fun TimeScreen() {
    val ctx = LocalContext.current
    val store = remember { TimeStore(ctx) }
    var start by remember { mutableLongStateOf(store.runningStart) }
    var sessions by remember { mutableStateOf(store.sessions()) }
    var limit by remember { mutableIntStateOf(store.limitMin) }
    var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
    var deleting by remember { mutableStateOf<Session?>(null) }

    LaunchedEffect(start) {
        now = System.currentTimeMillis()
        while (start != 0L) {
            delay(1000)
            now = System.currentTimeMillis()
        }
    }

    val notifLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (!granted) Toast.makeText(ctx, "Értesítési engedély nélkül nem tudok szólni.", Toast.LENGTH_LONG).show()
    }

    fun toggle() {
        val t = System.currentTimeMillis()
        if (start == 0L) {
            start = t
            store.runningStart = t
            if (limit > 0) Reminder.schedule(ctx, t + limit * 60_000L)
        } else {
            if (t - start >= 60_000L) {
                store.add(Session(start, t))
                sessions = store.sessions()
            } else {
                Toast.makeText(ctx, "1 percnél rövidebb, nem mentettem.", Toast.LENGTH_SHORT).show()
            }
            start = 0L
            store.runningStart = 0L
            Reminder.cancel(ctx)
        }
    }

    fun setLimit(m: Int) {
        limit = m
        store.limitMin = m
        Reminder.cancel(ctx)
        if (m > 0) {
            if (Build.VERSION.SDK_INT >= 33 && !Reminder.canNotify(ctx)) {
                notifLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
            }
            if (start != 0L) {
                val at = start + m * 60_000L
                if (at > System.currentTimeMillis()) Reminder.schedule(ctx, at)
            }
        }
    }

    val running = start != 0L
    val all = if (running) sessions + Session(start, now) else sessions
    val today = LocalDate.now()
    val weekStart = today.with(DayOfWeek.MONDAY)
    val todayMs = all.filter { dayOf(it.start) == today }.sumOf { it.dur }
    val weekMs = all.filter { !dayOf(it.start).isBefore(weekStart) }.sumOf { it.dur }
    val days = (6 downTo 0).map { today.minusDays(it.toLong()) }
    val perDay = days.map { d -> all.filter { dayOf(it.start) == d }.sumOf { it.dur } }
    val maxDay = perDay.maxOrNull() ?: 0L
    val cs = MaterialTheme.colorScheme

    Column(
        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp, vertical = 4.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        // Stopper
        Panel {
            Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    if (running) "JÁTÉK FOLYAMATBAN" else "INDULHAT A JÁTÉK?",
                    color = if (running) cs.secondary else cs.onSurfaceVariant,
                    style = MaterialTheme.typography.labelLarge,
                    letterSpacing = 2.sp,
                )
                Spacer(Modifier.height(6.dp))
                Text(
                    fmtClock(if (running) now - start else 0L),
                    fontFamily = FontFamily.Monospace,
                    fontWeight = FontWeight.Bold,
                    fontSize = 52.sp,
                    color = if (running) Color.White else cs.onSurfaceVariant,
                )
                if (running) {
                    Text("Kezdés: ${fmtDateTime(start)}", color = cs.onSurfaceVariant, style = MaterialTheme.typography.bodySmall)
                }
                Spacer(Modifier.height(14.dp))
                Button(
                    onClick = { toggle() },
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = if (running) cs.primary else cs.secondary,
                        contentColor = if (running) Color.White else cs.onSecondary,
                    ),
                ) {
                    Text(if (running) "BEFEJEZÉS" else "JÁTÉK INDÍTÁSA", fontWeight = FontWeight.Black, letterSpacing = 1.sp)
                }
                Spacer(Modifier.height(6.dp))
                Text(
                    "Bezárhatod az appot, a mérés közben is megy tovább.",
                    color = cs.onSurfaceVariant,
                    style = MaterialTheme.typography.bodySmall,
                    textAlign = TextAlign.Center,
                )
            }
        }

        // Összesítők
        Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            Panel(Modifier.weight(1f)) { Stat("MA", fmtDur(todayMs)) }
            Panel(Modifier.weight(1f)) { Stat("EZEN A HÉTEN", fmtDur(weekMs)) }
        }

        // Grafikon
        Panel {
            Text("UTOLSÓ 7 NAP", style = MaterialTheme.typography.labelLarge, color = cs.onSurfaceVariant, letterSpacing = 1.sp)
            Spacer(Modifier.height(12.dp))
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                days.forEachIndexed { i, d ->
                    val ms = perDay[i]
                    val frac = if (maxDay == 0L || ms == 0L) 0f else (ms.toFloat() / maxDay).coerceAtLeast(0.04f)
                    Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(
                            if (ms == 0L) "–" else String.format(java.util.Locale.ROOT, "%.1f", ms / 3_600_000f).replace('.', ','),
                            style = MaterialTheme.typography.labelSmall,
                            color = cs.onSurfaceVariant,
                        )
                        Spacer(Modifier.height(4.dp))
                        Box(Modifier.height(110.dp).fillMaxWidth(), contentAlignment = Alignment.BottomCenter) {
                            Box(
                                Modifier.fillMaxWidth(0.7f).fillMaxHeight(frac)
                                    .background(
                                        if (d == today) cs.primary else cs.secondary,
                                        RoundedCornerShape(topStart = 6.dp, topEnd = 6.dp),
                                    )
                            )
                        }
                        Spacer(Modifier.height(6.dp))
                        Text(
                            DAY_SHORT[d.dayOfWeek.value - 1],
                            style = MaterialTheme.typography.labelMedium,
                            color = if (d == today) cs.primary else cs.onSurface,
                            fontWeight = if (d == today) FontWeight.Bold else FontWeight.Normal,
                        )
                    }
                }
            }
            Spacer(Modifier.height(4.dp))
            Text("óra / nap", style = MaterialTheme.typography.labelSmall, color = cs.onSurfaceVariant)
        }

        // Emlékeztető
        Panel {
            Text("SZÜNET-EMLÉKEZTETŐ", style = MaterialTheme.typography.labelLarge, color = cs.onSurfaceVariant, letterSpacing = 1.sp)
            Spacer(Modifier.height(4.dp))
            Text(
                "Értesítést kapsz, ha egyhuzamban ennyi ideje játszol.",
                style = MaterialTheme.typography.bodySmall,
                color = cs.onSurfaceVariant,
            )
            Spacer(Modifier.height(10.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(0 to "Ki", 60 to "1 óra", 120 to "2 óra", 180 to "3 óra").forEach { (m, label) ->
                    FilterChip(
                        selected = limit == m,
                        onClick = { setLimit(m) },
                        label = { Text(label) },
                        colors = FilterChipDefaults.filterChipColors(
                            selectedContainerColor = cs.secondaryContainer,
                            selectedLabelColor = cs.secondary,
                            labelColor = cs.onSurfaceVariant,
                        ),
                    )
                }
            }
        }

        // Előzmények
        Panel {
            Text("LEGUTÓBBI JÁTÉKOK", style = MaterialTheme.typography.labelLarge, color = cs.onSurfaceVariant, letterSpacing = 1.sp)
            Spacer(Modifier.height(8.dp))
            val recent = sessions.sortedByDescending { it.start }.take(15)
            if (recent.isEmpty()) {
                Text("Még nincs mentett játék. Nyomd meg a Játék indítása gombot, amikor leülsz játszani.", color = cs.onSurfaceVariant, style = MaterialTheme.typography.bodyMedium)
            }
            recent.forEach { s ->
                Row(
                    Modifier.fillMaxWidth().padding(vertical = 2.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(fmtDateTime(s.start), modifier = Modifier.weight(1f), color = cs.onSurface)
                    Text(fmtDur(s.dur), fontWeight = FontWeight.Bold, color = cs.secondary)
                    TextButton(onClick = { deleting = s }) { Text("✕", color = cs.onSurfaceVariant) }
                }
            }
        }
        Spacer(Modifier.height(8.dp))
    }

    val del = deleting
    if (del != null) {
        androidx.compose.material3.AlertDialog(
            onDismissRequest = { deleting = null },
            title = { Text("Törlöd ezt a játékot?") },
            text = { Text("${fmtDateTime(del.start)} – ${fmtDur(del.dur)}") },
            confirmButton = {
                TextButton(onClick = {
                    store.remove(del)
                    sessions = store.sessions()
                    deleting = null
                }) { Text("Törlés", color = cs.primary) }
            },
            dismissButton = { TextButton(onClick = { deleting = null }) { Text("Mégse") } },
            containerColor = cs.surface,
        )
    }
}

@Composable
private fun Panel(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        color = MaterialTheme.colorScheme.surface,
    ) {
        Column(Modifier.padding(16.dp)) { content() }
    }
}

@Composable
private fun Stat(label: String, value: String) {
    Text(label, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.onSurfaceVariant, letterSpacing = 1.sp)
    Spacer(Modifier.height(4.dp))
    Text(value, fontSize = 24.sp, fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.onSurface)
}
