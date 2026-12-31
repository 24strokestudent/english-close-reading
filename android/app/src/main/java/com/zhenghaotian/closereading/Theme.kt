package com.zhenghaotian.closereading

import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

internal val Primary = Color(0xFF1D4E40)
internal val OnPrimary = Color(0xFFFFFFFF)
internal val PrimaryContainer = Color(0xFFDCE9E1)
internal val OnPrimaryContainer = Color(0xFF143A2F)
internal val Secondary = Color(0xFF5F5950)
internal val OnSecondary = Color(0xFFFFFFFF)
internal val SecondaryContainer = Color(0xFFF3EFE7)
internal val OnSecondaryContainer = Color(0xFF1E1B18)
internal val Tertiary = Color(0xFFB4690E)
internal val OnTertiary = Color(0xFFFFFFFF)
internal val TertiaryContainer = Color(0xFFFEF3DC)
internal val OnTertiaryContainer = Color(0xFF6B3E06)
internal val Error = Color(0xFFB33A22)
internal val OnError = Color(0xFFFFFFFF)
internal val ErrorContainer = Color(0xFFFCECE8)
internal val OnErrorContainer = Color(0xFF7E2715)
internal val Background = Color(0xFFFBF8F3)
internal val OnBackground = Color(0xFF1E1B18)
internal val Surface = Color(0xFFFBF8F3)
internal val OnSurface = Color(0xFF1E1B18)
internal val SurfaceVariant = Color(0xFFF3EFE7)
internal val OnSurfaceVariant = Color(0xFF5F5950)
internal val SurfaceContainerLowest = Color(0xFFFFFFFF)
internal val SurfaceContainerLow = Color(0xFFFBF8F3)
internal val SurfaceContainer = Color(0xFFF3EFE7)
internal val SurfaceContainerHigh = Color(0xFFEAE4D8)
internal val Outline = Color(0xFF8C8478)
internal val OutlineVariant = Color(0xFFD9D2C5)
internal val Divider = Color(0xFFE8E2D7)
internal val InkTranslation = Color(0xFF4A453E)
internal val InkFaint = Color(0xFF7A736A)
internal val SavedWordHighlight = Color(0xFFFBE3B3)
internal val NoteAccent = Color(0xFFB9CDBF)
internal val Scrim = Color(0xFF1E1B18)

internal val ReadingSerif = FontFamily.Serif
internal val UiSans = FontFamily.SansSerif

internal val CloseReadingColorScheme = lightColorScheme(
    primary = Primary,
    onPrimary = OnPrimary,
    primaryContainer = PrimaryContainer,
    onPrimaryContainer = OnPrimaryContainer,
    secondary = Secondary,
    onSecondary = OnSecondary,
    secondaryContainer = SecondaryContainer,
    onSecondaryContainer = OnSecondaryContainer,
    tertiary = Tertiary,
    onTertiary = OnTertiary,
    tertiaryContainer = TertiaryContainer,
    onTertiaryContainer = OnTertiaryContainer,
    error = Error,
    onError = OnError,
    errorContainer = ErrorContainer,
    onErrorContainer = OnErrorContainer,
    background = Background,
    onBackground = OnBackground,
    surface = Surface,
    onSurface = OnSurface,
    surfaceVariant = SurfaceVariant,
    onSurfaceVariant = OnSurfaceVariant,
    outline = Outline,
    outlineVariant = OutlineVariant,
    scrim = Scrim,
    surfaceContainerLowest = SurfaceContainerLowest,
    surfaceContainerLow = SurfaceContainerLow,
    surfaceContainer = SurfaceContainer,
    surfaceContainerHigh = SurfaceContainerHigh,
)

internal val TopAppBarTitleStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 22.sp,
    fontWeight = FontWeight.Medium,
    lineHeight = 28.sp,
)
internal val ReadingEnglishStyle = TextStyle(
    fontFamily = ReadingSerif,
    fontSize = 18.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 30.6.sp,
    color = OnSurface,
)
internal val ReadingTranslationStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 15.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 24.sp,
    color = InkTranslation,
)
internal val ReadingNoteStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 13.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 20.15.sp,
    color = OnSurfaceVariant,
)
internal val SentenceIndexStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 12.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 18.sp,
    color = InkFaint,
    fontFeatureSettings = "tnum",
)
internal val ParagraphLabelStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 12.sp,
    fontWeight = FontWeight.Medium,
    lineHeight = 16.sp,
    letterSpacing = 0.6.sp,
    color = OnSurfaceVariant,
)
internal val InputEnglishStyle = TextStyle(
    fontFamily = ReadingSerif,
    fontSize = 16.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 27.2.sp,
    color = OnSurface,
)
internal val SheetWordStyle = TextStyle(
    fontFamily = ReadingSerif,
    fontSize = 32.sp,
    fontWeight = FontWeight.Medium,
    lineHeight = 40.sp,
    color = OnSurface,
)
internal val SheetIpaStyle = TextStyle(
    fontFamily = ReadingSerif,
    fontSize = 17.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 24.sp,
    color = OnSurface,
)
internal val VocabWordStyle = TextStyle(
    fontFamily = ReadingSerif,
    fontSize = 22.sp,
    fontWeight = FontWeight.Medium,
    lineHeight = 28.sp,
    color = OnSurface,
)
internal val TitleMediumStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 16.sp,
    fontWeight = FontWeight.Medium,
    lineHeight = 24.sp,
)
internal val BodyLargeStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 16.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 24.sp,
)
internal val BodyMediumStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 14.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 20.sp,
)
internal val BodySmallStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 12.sp,
    fontWeight = FontWeight.Normal,
    lineHeight = 18.sp,
)
internal val LabelLargeStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 14.sp,
    fontWeight = FontWeight.Medium,
    lineHeight = 20.sp,
)
internal val LabelMediumStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 12.sp,
    fontWeight = FontWeight.Medium,
    lineHeight = 16.sp,
)

internal val RadiusXs = 4.dp
internal val RadiusSm = 8.dp
internal val RadiusMd = 12.dp
internal val RadiusLg = 16.dp
internal val RadiusXl = 28.dp
internal val ScreenHorizontal = 16.dp
internal val TouchTarget = 48.dp
internal val ListBottomSpacer = 24.dp
internal val SentenceGap = 12.dp
internal val ParagraphGap = 22.dp
