package com.zhenghaotian.closereading

import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

internal val Primary = Color(0xFF3B7BF6)
internal val PrimaryBright = Color(0xFF4A86F7)
internal val PrimaryDeep = Color(0xFF2F6AE0)
internal val OnPrimary = Color(0xFFFFFFFF)
internal val PrimaryContainer = Color(0xFFDCE8FF)
internal val OnPrimaryContainer = Color(0xFF1A3F9A)
internal val Secondary = Color(0xFF6B7280)
internal val OnSecondary = Color(0xFFFFFFFF)
internal val SecondaryContainer = Color(0xFFF5F8FF)
internal val OnSecondaryContainer = Color(0xFF1A2138)
internal val Tertiary = Color(0xFFF6CD58)
internal val OnTertiary = Color(0xFF1A2138)
internal val TertiaryContainer = Color(0xFFFFF4D6)
internal val OnTertiaryContainer = Color(0xFF7A5A10)
internal val Mint = Color(0xFF7EC69B)
internal val Error = Color(0xFFB33A22)
internal val OnError = Color(0xFFFFFFFF)
internal val ErrorContainer = Color(0xFFFCECE8)
internal val OnErrorContainer = Color(0xFF7E2715)
internal val Background = Color(0xFFF7F9FC)
internal val OnBackground = Color(0xFF1A2138)
internal val Surface = Color(0xFFF7F9FC)
internal val OnSurface = Color(0xFF1A2138)
internal val SurfaceVariant = Color(0xFFF5F8FF)
internal val OnSurfaceVariant = Color(0xFF6B7280)
internal val SurfaceContainerLowest = Color(0xFFFFFFFF)
internal val SurfaceContainerLow = Color(0xFFF7F9FC)
internal val SurfaceContainer = Color(0xFFF5F8FF)
internal val SurfaceContainerHigh = Color(0xFFE8EEF8)
internal val Outline = Color(0xFFC5CEDD)
internal val OutlineVariant = Color(0xFFD7DEEA)
internal val Divider = Color(0xFFE6ECF5)
internal val InkTranslation = Color(0xFF3F4758)
internal val InkFaint = Color(0xFF8B93A3)
internal val SavedWordHighlight = Color(0xFFDCE8FF)
internal val NoteAccent = Color(0xFF7EC69B)
internal val Scrim = Color(0xFF1A2138)

internal val ReadingSerif = FontFamily.SansSerif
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
    fontWeight = FontWeight.SemiBold,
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
    fontWeight = FontWeight.SemiBold,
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
    fontWeight = FontWeight.SemiBold,
    lineHeight = 28.sp,
    color = OnSurface,
)
internal val TitleMediumStyle = TextStyle(
    fontFamily = UiSans,
    fontSize = 16.sp,
    fontWeight = FontWeight.SemiBold,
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
internal val RadiusLg = 20.dp
internal val RadiusXl = 28.dp
internal val ScreenHorizontal = 16.dp
internal val TouchTarget = 48.dp
internal val ListBottomSpacer = 24.dp
internal val SentenceGap = 12.dp
internal val ParagraphGap = 22.dp
