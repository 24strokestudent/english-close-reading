package com.zhenghaotian.closereading

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp

@Composable
internal fun VocabReviewPane(
    session: VocabReviewSession,
    tick: Int,
    onFlip: () -> Unit,
    onRemembered: () -> Unit,
    onForgot: () -> Unit,
    onAgain: () -> Unit,
    onExit: () -> Unit,
) {
    // tick forces recomposition after the mutable session changes.
    @Suppress("UNUSED_VARIABLE")
    val observedTick = tick
    Column(
        Modifier
            .fillMaxSize()
            .clipToBounds()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = ScreenHorizontal),
    ) {
        if (session.finished) {
            ReviewFinishedCard(
                rememberedCount = session.rememberedCount,
                totalCount = session.totalCount,
                firstPassRememberedCount = session.firstPassRememberedCount,
                onAgain = onAgain,
                onExit = onExit,
            )
        } else {
            val card = session.current
            Text(
                "还剩 ${session.remainingCount} 张 · 已记住 ${session.rememberedCount} / ${session.totalCount}",
                style = BodyMediumStyle,
                color = OnSurfaceVariant,
            )
            Spacer(Modifier.height(12.dp))
            if (card != null) {
                ReviewFlashCard(
                    entry = card,
                    flipped = session.flipped,
                    onFlip = onFlip,
                )
                Spacer(Modifier.height(16.dp))
                if (session.flipped) {
                    Row(
                        Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        OutlinedActionButton(
                            text = "还没记住",
                            onClick = onForgot,
                            modifier = Modifier.weight(1f),
                        )
                        PrimaryActionButton(
                            text = "记住了",
                            onClick = onRemembered,
                            modifier = Modifier.weight(1f),
                        )
                    }
                } else {
                    Text(
                        "点卡片看释义。",
                        style = BodyMediumStyle,
                        color = InkFaint,
                        modifier = Modifier.fillMaxWidth(),
                        textAlign = TextAlign.Center,
                    )
                }
            }
        }
        Spacer(Modifier.height(ListBottomSpacer))
    }
}

@Composable
private fun ReviewFlashCard(
    entry: VocabEntry,
    flipped: Boolean,
    onFlip: () -> Unit,
) {
    val rotation by animateFloatAsState(
        targetValue = if (flipped) 180f else 0f,
        label = "review-card-flip",
    )
    val density = LocalDensity.current.density
    val showBack = rotation > 90f
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .defaultMinSize(minHeight = 280.dp)
            .graphicsLayer {
                rotationY = rotation
                cameraDistance = 12f * density
            }
            .background(SurfaceContainerLowest, RoundedCornerShape(RadiusLg))
            .border(1.dp, Divider, RoundedCornerShape(RadiusLg))
            .clickable(enabled = !flipped, onClick = onFlip)
            .padding(20.dp),
        contentAlignment = Alignment.Center,
    ) {
        if (showBack) {
            Box(Modifier.graphicsLayer { rotationY = 180f }) {
                ReviewCardBack(entry)
            }
        } else {
            ReviewCardFront(entry)
        }
    }
}

@Composable
private fun ReviewCardFront(entry: VocabEntry) {
    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(10.dp),
        modifier = Modifier.fillMaxWidth(),
    ) {
        Text(
            entry.surface.ifBlank { entry.lemma },
            style = SheetWordStyle,
            textAlign = TextAlign.Center,
        )
        if (entry.ipa.isNotBlank()) {
            Text(entry.ipa, style = SheetIpaStyle, color = OnSurfaceVariant, textAlign = TextAlign.Center)
        }
        if (entry.lemma.isNotBlank() && entry.surface.isNotBlank() && !sameWord(entry.surface, entry.lemma)) {
            PillLabel(
                text = "原形 ${entry.lemma}",
                background = SurfaceContainer,
                foreground = OnSurfaceVariant,
            )
        }
    }
}

@Composable
private fun ReviewCardBack(entry: VocabEntry) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Text(entry.surface.ifBlank { entry.lemma }, style = VocabWordStyle)
        if (entry.pos.isNotBlank()) {
            PosChip(entry.pos)
        }
        if (entry.senses.isNotEmpty()) {
            entry.senses.forEachIndexed { index, sense ->
                Text("${index + 1}. $sense", style = BodyLargeStyle, color = OnSurface)
            }
        }
        if (entry.example.isNotBlank() || entry.exampleZh.isNotBlank()) {
            Column(
                Modifier
                    .fillMaxWidth()
                    .padding(top = 4.dp)
                    .background(SurfaceContainer, RoundedCornerShape(RadiusMd))
                    .padding(12.dp),
            ) {
                Text("例句", style = LabelMediumStyle, color = OnSurfaceVariant)
                if (entry.example.isNotBlank()) {
                    Text(
                        entry.example,
                        style = BodyLargeStyle.copy(fontFamily = ReadingSerif),
                        modifier = Modifier.padding(top = 6.dp),
                    )
                }
                if (entry.exampleZh.isNotBlank()) {
                    Text(
                        entry.exampleZh,
                        style = BodyMediumStyle,
                        color = OnSurfaceVariant,
                        modifier = Modifier.padding(top = 4.dp),
                    )
                }
            }
        }
        if (entry.pos.isBlank() && entry.senses.isEmpty() && entry.example.isBlank() && entry.exampleZh.isBlank()) {
            Text("这个词还没有记下释义。", style = BodyMediumStyle, color = OnSurfaceVariant)
        }
    }
}

@Composable
private fun ReviewFinishedCard(
    rememberedCount: Int,
    totalCount: Int,
    firstPassRememberedCount: Int,
    onAgain: () -> Unit,
    onExit: () -> Unit,
) {
    WhiteCard {
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text("本轮结束", style = TitleMediumStyle, color = OnSurface)
            Text(
                "记住了 $rememberedCount 个词",
                style = TitleMediumStyle,
                color = OnSurface,
                modifier = Modifier.padding(top = 12.dp),
                textAlign = TextAlign.Center,
            )
            Text(
                if (firstPassRememberedCount == totalCount) {
                    "这 $totalCount 个词都是一次记住的。"
                } else {
                    "其中 $firstPassRememberedCount 个一次就记住了，其余的后来也记住了。"
                },
                style = BodyMediumStyle,
                color = OnSurfaceVariant,
                modifier = Modifier.padding(top = 8.dp),
                textAlign = TextAlign.Center,
            )
            Row(
                Modifier
                    .fillMaxWidth()
                    .padding(top = 16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                OutlinedActionButton(
                    text = "返回生词本",
                    onClick = onExit,
                    modifier = Modifier.weight(1f),
                )
                PrimaryActionButton(
                    text = "再抽一轮",
                    onClick = onAgain,
                    modifier = Modifier.weight(1f),
                )
            }
        }
    }
}
