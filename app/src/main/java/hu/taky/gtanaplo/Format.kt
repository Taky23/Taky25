package hu.taky.gtanaplo

import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale

private val HU: Locale = Locale.forLanguageTag("hu")
private val dateTime: DateTimeFormatter = DateTimeFormatter.ofPattern("MMM d., HH:mm", HU)

fun fmtDateTime(ms: Long): String =
    Instant.ofEpochMilli(ms).atZone(ZoneId.systemDefault()).format(dateTime)

fun dayOf(ms: Long): LocalDate =
    Instant.ofEpochMilli(ms).atZone(ZoneId.systemDefault()).toLocalDate()

fun fmtDur(ms: Long): String {
    val totalMin = ms / 60_000
    val h = totalMin / 60
    val m = totalMin % 60
    return if (h > 0) "$h ó $m p" else "$m p"
}

fun fmtClock(ms: Long): String {
    val s = ms / 1000
    return String.format(Locale.ROOT, "%02d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
}

val DAY_SHORT = listOf("H", "K", "Sze", "Cs", "P", "Szo", "V")
