package hu.taky.gtanaplo

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

val Pink = Color(0xFFFF2E97)
val Cyan = Color(0xFF2EF6FF)
val Gold = Color(0xFFFFD23F)

private val Colors = darkColorScheme(
    primary = Pink,
    onPrimary = Color.White,
    secondary = Cyan,
    onSecondary = Color(0xFF07040F),
    background = Color(0xFF0B0716),
    onBackground = Color(0xFFF4ECFF),
    surface = Color(0xFF161026),
    onSurface = Color(0xFFF4ECFF),
    surfaceVariant = Color(0xFF231A3A),
    onSurfaceVariant = Color(0xFFB9AED6),
    secondaryContainer = Color(0xFF3A1F5C),
    onSecondaryContainer = Color.White,
    surfaceContainer = Color(0xFF161026),
    outline = Color(0xFF4A3D6B),
)

@Composable
fun AppTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = Colors, content = content)
}
