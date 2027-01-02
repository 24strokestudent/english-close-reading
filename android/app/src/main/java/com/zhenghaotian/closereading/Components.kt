package com.zhenghaotian.closereading

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.Warning
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp

internal enum class BannerKind { Info, Warning, Mock }

internal fun statusPillStyle(status: String): Triple<Color, Color, String> {
    return when {
        status.startsWith("模型已配置：") -> Triple(
            PrimaryContainer,
            OnPrimaryContainer,
            "已配置 · ${status.removePrefix("模型已配置：")}",
        )
        status.startsWith("剩余 ") || status == "内置账户已登录" -> Triple(
            PrimaryContainer,
            OnPrimaryContainer,
            status,
        )
        status == "本地演练模式" -> Triple(TertiaryContainer, OnTertiaryContainer, "本地演练模式")
        status == "模型未配置" -> Triple(ErrorContainer, OnErrorContainer, "模型未配置")
        else -> Triple(SurfaceContainer, OnSurfaceVariant, status)
    }
}

@Composable
internal fun StatusPill(status: String, modifier: Modifier = Modifier) {
    val (background, foreground, label) = statusPillStyle(status)
    Box(
        modifier = modifier
            .height(32.dp)
            .background(background, RoundedCornerShape(RadiusSm))
            .padding(horizontal = 10.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = label,
            color = foreground,
            style = LabelMediumStyle,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

@Composable
internal fun MessageBanner(
    text: String,
    kind: BannerKind,
    actionLabel: String? = null,
    onAction: (() -> Unit)? = null,
) {
    val background = when (kind) {
        BannerKind.Info -> PrimaryContainer
        BannerKind.Warning -> ErrorContainer
        BannerKind.Mock -> TertiaryContainer
    }
    val foreground = when (kind) {
        BannerKind.Info -> OnPrimaryContainer
        BannerKind.Warning -> OnErrorContainer
        BannerKind.Mock -> OnTertiaryContainer
    }
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .background(background, RoundedCornerShape(RadiusMd))
            .padding(12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        if (kind == BannerKind.Warning) {
            Icon(
                imageVector = Icons.Outlined.Warning,
                contentDescription = null,
                tint = foreground,
                modifier = Modifier.size(18.dp),
            )
        }
        Text(
            text = text,
            color = foreground,
            style = BodyMediumStyle,
            modifier = Modifier.weight(1f),
        )
        if (actionLabel != null && onAction != null) {
            TextButton(onClick = onAction, modifier = Modifier.defaultMinSize(minHeight = TouchTarget)) {
                Text(actionLabel, color = foreground, style = LabelLargeStyle)
            }
        }
    }
}

@Composable
internal fun PrimaryActionButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
) {
    Button(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.height(40.dp),
        shape = RoundedCornerShape(999.dp),
        colors = ButtonDefaults.buttonColors(
            containerColor = Primary,
            contentColor = OnPrimary,
            disabledContainerColor = SurfaceContainerHigh,
            disabledContentColor = OnSurfaceVariant,
        ),
    ) {
        Text(text, style = LabelLargeStyle)
    }
}

@Composable
internal fun OutlinedActionButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
) {
    OutlinedButton(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.height(40.dp),
        shape = RoundedCornerShape(999.dp),
        colors = ButtonDefaults.outlinedButtonColors(contentColor = Primary),
    ) {
        Text(text, style = LabelLargeStyle)
    }
}

@Composable
internal fun TonalActionButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
) {
    Button(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.height(40.dp),
        shape = RoundedCornerShape(999.dp),
        colors = ButtonDefaults.buttonColors(
            containerColor = PrimaryContainer,
            contentColor = OnPrimaryContainer,
        ),
    ) {
        Text(text, style = LabelLargeStyle)
    }
}

@Composable
internal fun PillLabel(
    text: String,
    background: Color,
    foreground: Color,
    modifier: Modifier = Modifier,
    height: androidx.compose.ui.unit.Dp = 26.dp,
) {
    Box(
        modifier = modifier
            .height(height)
            .background(background, RoundedCornerShape(999.dp))
            .padding(horizontal = 8.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(text, color = foreground, style = LabelMediumStyle, maxLines = 1)
    }
}

@Composable
internal fun PosChip(text: String) {
    Box(
        modifier = Modifier
            .height(24.dp)
            .background(PrimaryContainer, RoundedCornerShape(RadiusSm))
            .padding(horizontal = 8.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(text, color = OnPrimaryContainer, style = LabelMediumStyle, maxLines = 1)
    }
}

@Composable
internal fun WhiteCard(
    modifier: Modifier = Modifier,
    content: @Composable () -> Unit,
) {
    Box(
        modifier = modifier
            .fillMaxWidth()
            .background(SurfaceContainerLowest, RoundedCornerShape(RadiusLg))
            .border(1.dp, Divider, RoundedCornerShape(RadiusLg))
            .padding(16.dp),
    ) {
        content()
    }
}
