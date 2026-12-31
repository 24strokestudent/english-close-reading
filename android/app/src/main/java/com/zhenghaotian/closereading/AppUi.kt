package com.zhenghaotian.closereading

import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.MenuBook
import androidx.compose.material.icons.outlined.Book
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject

private val Paper = Color(0xFFFBF7F0)
private val Ink = Color(0xFF1D1A16)
private val Muted = Color(0xFF5E574E)
private val Faint = Color(0xFF8A8176)
private val Accent = Color(0xFF1D4A3C)
private val WarnBg = Color(0xFFF8EBE3)
private val WarnInk = Color(0xFF8A3B24)
private val InfoBg = Color(0xFFE7F0EA)
private val Soft = Color(0xFFF3ECDF)

private enum class Tab { Read, Vocab, Settings }

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CloseReadingApp(store: SettingsStore) {
    var tab by remember { mutableStateOf(Tab.Read) }
    var article by remember { mutableStateOf("") }
    var settings by remember { mutableStateOf(store.load()) }
    var result by remember { mutableStateOf<CloseReadResult?>(null) }
    var banner by remember { mutableStateOf<Pair<Boolean, String>?>(null) }
    var busy by remember { mutableStateOf(false) }
    var vocabState by remember { mutableStateOf(parseVocabState(NativeBridge.loadVocab())) }
    var vocab by remember { mutableStateOf(vocabState.entries) }
    var lookup by remember { mutableStateOf<LookupResult?>(null) }
    var lookupToken by remember { mutableStateOf("") }
    var status by remember { mutableStateOf("正在读取本机词库…") }
    val scope = rememberCoroutineScope()
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val focusManager = LocalFocusManager.current
    val keyboard = LocalSoftwareKeyboardController.current

    fun reloadVocab() {
        vocabState = parseVocabState(NativeBridge.loadVocab())
        vocab = vocabState.entries
    }

    fun applyVocabPayload(raw: String): Boolean {
        return try {
            val obj = JSONObject(raw)
            if (obj.has("ok") && !obj.optBoolean("ok")) {
                banner = false to obj.optString("message").ifBlank { "生词本没有更新。" }
                false
            } else {
                reloadVocab()
                true
            }
        } catch (_: Exception) {
            reloadVocab()
            true
        }
    }

    fun refreshStatus() {
        val raw = NativeBridge.readiness(settings.toJson())
        val obj = JSONObject(raw)
        status = when {
            obj.optBoolean("ai_mock") -> "本地演练模式"
            obj.optBoolean("ai_ready") -> "模型已配置：${obj.optString("model").ifBlank { "已填写" }}"
            else -> "模型未配置"
        }
    }

    LaunchedEffect(settings) { refreshStatus() }

    Scaffold(
        containerColor = Color(0xFFE7E0D4),
        bottomBar = {
            NavigationBar(containerColor = Paper) {
                NavigationBarItem(
                    selected = tab == Tab.Read,
                    onClick = { tab = Tab.Read },
                    icon = { Icon(Icons.AutoMirrored.Outlined.MenuBook, contentDescription = "精读") },
                    label = { Text("精读") },
                )
                NavigationBarItem(
                    selected = tab == Tab.Vocab,
                    onClick = { tab = Tab.Vocab },
                    icon = { Icon(Icons.Outlined.Book, contentDescription = "生词本") },
                    label = { Text("生词本 ${vocab.size}") },
                )
                NavigationBarItem(
                    selected = tab == Tab.Settings,
                    onClick = { tab = Tab.Settings },
                    icon = { Icon(Icons.Outlined.Settings, contentDescription = "设置") },
                    label = { Text("设置") },
                )
            }
        }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .imePadding()
                .padding(horizontal = 16.dp, vertical = 12.dp)
        ) {
            Text("郑皓天 · 本地精读", color = Accent, fontSize = 13.sp, letterSpacing = 1.sp)
            Text("英文精读", fontFamily = FontFamily.Serif, fontSize = 32.sp, fontWeight = FontWeight.SemiBold, color = Ink)
            Text(status, color = Muted, fontSize = 13.sp, modifier = Modifier.padding(top = 4.dp, bottom = 12.dp))
            banner?.let { (info, text) ->
                Text(
                    text,
                    color = if (info) Accent else WarnInk,
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(bottom = 12.dp)
                        .background(if (info) InfoBg else WarnBg, RoundedCornerShape(14.dp))
                        .padding(12.dp),
                )
            }
            Column(Modifier.weight(1f).fillMaxWidth()) {
            when (tab) {
                Tab.Read -> ReadPane(
                    article = article,
                    onArticle = { article = it },
                    result = result,
                    busy = busy,
                    onSample = {
                        article = NativeBridge.sampleArticle()
                        result = null
                        banner = true to "已载入示例。点「开始精读」即可。"
                    },
                    onClear = {
                        article = ""
                        result = null
                        banner = null
                    },
                    onRead = {
                        keyboard?.hide()
                        focusManager.clearFocus()
                        if (article.isBlank()) {
                            banner = false to "文章是空的。请先粘贴英语文章，或点「载入示例」。"
                            return@ReadPane
                        }
                        busy = true
                        banner = null
                        scope.launch {
                            val parsed = withContext(Dispatchers.IO) {
                                parseCloseRead(NativeBridge.closeRead(article, settings.toJson()))
                            }
                            result = parsed
                            banner = when {
                                !parsed.ok -> false to parsed.message.ifBlank { "精读没有完成。请看上面的说明后重试。" }
                                parsed.mock -> true to parsed.message.ifBlank { "当前是本地演练，译文不是模型生成的。" }
                                else -> null
                            }
                            busy = false
                        }
                    },
                    onWord = { token ->
                        lookupToken = token
                        lookup = LookupResult(true, token, "", false, "", "", emptyList(), "", "", "", "正在查询…")
                        scope.launch {
                            lookup = withContext(Dispatchers.IO) {
                                parseLookup(NativeBridge.lookup(token, settings.toJson()))
                            }
                        }
                    },
                )
                Tab.Vocab -> VocabPane(
                    vocab = vocab,
                    warning = vocabState.warning,
                    onRemove = { lemma ->
                        applyVocabPayload(NativeBridge.removeVocab(lemma))
                    },
                    onClear = {
                        applyVocabPayload(NativeBridge.clearVocab())
                    },
                )
                Tab.Settings -> SettingsPane(
                    settings = settings,
                    onSave = { next ->
                        val problem = cleartextProblem(next.aiBaseUrl)
                        if (problem != null) {
                            banner = false to problem
                            false
                        } else {
                            settings = next
                            store.save(next)
                            banner = true to "设置已保存。"
                            refreshStatus()
                            true
                        }
                    },
                )
            }
            }
        }
    }

    lookup?.let { data ->
        ModalBottomSheet(
            onDismissRequest = { lookup = null },
            sheetState = sheetState,
            containerColor = Paper,
        ) {
            DictionarySheet(
                token = lookupToken,
                data = data,
                saved = vocab.any { it.lemma == data.lemma },
                onClose = { lookup = null },
                onToggle = {
                    if (!data.found || data.lemma.isBlank()) return@DictionarySheet
                    if (vocab.any { it.lemma == data.lemma }) {
                        applyVocabPayload(NativeBridge.removeVocab(data.lemma))
                    } else {
                        applyVocabPayload(
                            NativeBridge.addVocab(
                                vocabToJson(
                                    VocabEntry(
                                        lemma = data.lemma,
                                        surface = lookupToken,
                                        ipa = data.ipa,
                                        pos = data.pos,
                                        senses = data.senses,
                                        example = data.example,
                                        exampleZh = data.exampleZh,
                                    )
                                )
                            )
                        )
                    }
                },
            )
        }
    }
}

@Composable
private fun ReadPane(
    article: String,
    onArticle: (String) -> Unit,
    result: CloseReadResult?,
    busy: Boolean,
    onSample: () -> Unit,
    onClear: () -> Unit,
    onRead: () -> Unit,
    onWord: (String) -> Unit,
) {
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(bottom = 32.dp)
    ) {
        Text("把文章拆成句子，逐句看译文和结构。点开单词可以查意思，并收进生词本。", color = Muted, fontSize = 14.sp)
        Spacer(Modifier.height(12.dp))
        Column(
            Modifier
                .fillMaxWidth()
                .background(Paper, RoundedCornerShape(22.dp))
                .padding(16.dp)
        ) {
            Text("英语文章", color = Ink, fontSize = 14.sp)
            OutlinedTextField(
                value = article,
                onValueChange = onArticle,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(180.dp)
                    .padding(top = 8.dp),
                placeholder = { Text("把英语文章贴在这里。段落之间空一行。也可以先载入示例。") },
            )
            Row(
                Modifier
                    .fillMaxWidth()
                    .padding(top = 12.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                Button(onClick = onRead, enabled = !busy, colors = ButtonDefaults.buttonColors(containerColor = Accent)) {
                    Text(if (busy) "正在精读…" else "开始精读")
                }
                OutlinedButton(onClick = onSample, enabled = !busy) { Text("载入示例") }
                TextButton(onClick = onClear, enabled = !busy) { Text("清空") }
            }
            Text("原文　译文　结构说明", color = Faint, fontSize = 12.sp, modifier = Modifier.padding(top = 10.dp))
        }
        Column(
            Modifier
                .fillMaxWidth()
                .padding(top = 12.dp, bottom = 24.dp)
                .background(Paper, RoundedCornerShape(22.dp))
                .padding(16.dp)
        ) {
            val paragraphs = result?.paragraphs.orEmpty()
            if (paragraphs.isEmpty()) {
                Text("还没有精读结果。贴上文章，或先载入示例，然后点「开始精读」。", color = Faint)
            } else {
                Text("共 ${result?.sentenceCount ?: 0} 句", color = Faint, fontSize = 13.sp)
                paragraphs.forEachIndexed { index, paragraph ->
                    Text("第 ${index + 1} 段", color = Faint, fontSize = 12.sp, modifier = Modifier.padding(top = 14.dp))
                    paragraph.sentences.forEach { sentence ->
                        SentenceCard(sentence, onWord)
                    }
                }
            }
        }
        Text(
            "文章只会发给你在设置里填写的模型。词义和生词本留在这台设备上。作者：郑皓天。",
            color = Muted,
            fontSize = 12.sp,
            modifier = Modifier.padding(bottom = 16.dp),
        )
    }
}

@Composable
private fun SentenceCard(sentence: PackedSentence, onWord: (String) -> Unit) {
    Row(Modifier.padding(top = 12.dp)) {
        Text("${sentence.id + 1}", color = Faint, modifier = Modifier.width(28.dp), fontSize = 13.sp)
        Column(Modifier.weight(1f)) {
            val annotated = buildAnnotatedString {
                sentence.tokens.forEach { token ->
                    if (token.word) {
                        pushStringAnnotation("word", token.text)
                        withStyle(
                            SpanStyle(
                                color = Ink,
                                fontFamily = FontFamily.Serif,
                                fontWeight = FontWeight.Bold,
                                fontSize = 18.sp,
                                textDecoration = TextDecoration.Underline,
                            )
                        ) { append(token.text) }
                        pop()
                    } else {
                        withStyle(
                            SpanStyle(
                                color = Ink,
                                fontFamily = FontFamily.Serif,
                                fontWeight = FontWeight.Bold,
                                fontSize = 18.sp,
                            )
                        ) { append(token.text) }
                    }
                }
            }
            var layout by remember { mutableStateOf<TextLayoutResult?>(null) }
            Text(
                text = annotated,
                onTextLayout = { layout = it },
                modifier = Modifier.pointerInput(annotated) {
                    detectTapGestures { position ->
                        val offset = layout?.getOffsetForPosition(position) ?: return@detectTapGestures
                        annotated.getStringAnnotations("word", offset, offset).firstOrNull()?.let {
                            onWord(it.item)
                        }
                    }
                },
            )
            Text(
                sentence.translation.ifBlank { "译文未生成" },
                color = if (sentence.translation.isBlank()) Faint else Muted,
                fontFamily = FontFamily.Serif,
                fontSize = 16.sp,
                modifier = Modifier.padding(top = 6.dp),
            )
            if (sentence.note.isNotBlank()) {
                Text(sentence.note, color = Faint, fontSize = 13.sp, modifier = Modifier.padding(top = 4.dp))
            }
        }
    }
}

@Composable
private fun VocabPane(
    vocab: List<VocabEntry>,
    warning: String,
    onRemove: (String) -> Unit,
    onClear: () -> Unit,
) {
    var confirm by remember { mutableStateOf(false) }
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(bottom = 32.dp)
    ) {
        Text("生词本保存在这台设备上。清除应用数据后会消失。", color = Muted, fontSize = 14.sp)
        if (warning.isNotBlank()) {
            Text(
                warning,
                color = WarnInk,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 12.dp)
                    .background(WarnBg, RoundedCornerShape(14.dp))
                    .padding(12.dp),
            )
        }
        Spacer(Modifier.height(12.dp))
        Column(
            Modifier
                .fillMaxWidth()
                .background(Paper, RoundedCornerShape(22.dp))
                .padding(16.dp)
        ) {
            if (vocab.isEmpty()) {
                Text("还没有生词。读文章时点开单词，再点「加入生词本」。", color = Faint)
            } else {
                vocab.forEach { entry ->
                    Column(Modifier.padding(vertical = 10.dp)) {
                        Text(entry.surface.ifBlank { entry.lemma }, fontFamily = FontFamily.Serif, fontSize = 20.sp, fontWeight = FontWeight.SemiBold)
                        val meta = listOf(
                            if (entry.lemma.isNotBlank() && entry.lemma != entry.surface.lowercase()) "原形 ${entry.lemma}" else "",
                            entry.ipa,
                            entry.pos,
                        ).filter { it.isNotBlank() }.joinToString(" · ")
                        if (meta.isNotBlank()) Text(meta, color = Muted, fontSize = 13.sp)
                        entry.senses.forEach { Text("· $it", color = Ink, modifier = Modifier.padding(top = 2.dp)) }
                        if (entry.example.isNotBlank()) Text(entry.example, color = Muted, fontSize = 13.sp, modifier = Modifier.padding(top = 4.dp))
                        TextButton(onClick = { onRemove(entry.lemma) }) { Text("移出") }
                    }
                }
                OutlinedButton(onClick = { confirm = true }) { Text("清空生词本") }
            }
        }
    }
    if (confirm) {
        AlertDialog(
            onDismissRequest = { confirm = false },
            title = { Text("清空生词本") },
            text = { Text("确定清空生词本？这些词只存在这台设备里。") },
            confirmButton = {
                TextButton(onClick = {
                    onClear()
                    confirm = false
                }) { Text("清空") }
            },
            dismissButton = { TextButton(onClick = { confirm = false }) { Text("取消") } },
        )
    }
}

@Composable
private fun SettingsPane(settings: AppSettings, onSave: (AppSettings) -> Boolean) {
    var baseUrl by remember(settings) { mutableStateOf(settings.aiBaseUrl) }
    var apiKey by remember(settings) { mutableStateOf(settings.aiApiKey) }
    var model by remember(settings) { mutableStateOf(settings.aiModel) }
    var timeout by remember(settings) { mutableStateOf(settings.aiTimeout.toInt().toString()) }
    var mock by remember(settings) { mutableStateOf(settings.aiMock) }
    var online by remember(settings) { mutableStateOf(settings.dictOnlineEnabled) }
    var saved by remember { mutableIntStateOf(0) }

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(bottom = 32.dp)
    ) {
        Text("模型使用 OpenAI 兼容接口。密钥加密保存在这台设备上，不会写进安装包。", color = Muted, fontSize = 14.sp)
        Spacer(Modifier.height(12.dp))
        Column(
            Modifier
                .fillMaxWidth()
                .background(Paper, RoundedCornerShape(22.dp))
                .padding(16.dp)
        ) {
            OutlinedTextField(
                value = baseUrl,
                onValueChange = { baseUrl = it },
                modifier = Modifier.fillMaxWidth(),
                label = { Text("接口地址") },
                placeholder = { Text("https://api.openai.com/v1") },
            )
            OutlinedTextField(
                value = apiKey,
                onValueChange = { apiKey = it },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 10.dp),
                label = { Text("API 密钥") },
                visualTransformation = PasswordVisualTransformation(),
                keyboardOptions = KeyboardOptions(
                    capitalization = KeyboardCapitalization.None,
                    autoCorrect = false,
                    keyboardType = KeyboardType.Password,
                ),
            )
            OutlinedTextField(
                value = model,
                onValueChange = { model = it },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 10.dp),
                label = { Text("模型名") },
                placeholder = { Text("gpt-4o-mini") },
            )
            OutlinedTextField(
                value = timeout,
                onValueChange = { timeout = it.filter { ch -> ch.isDigit() }.take(3) },
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 10.dp),
                label = { Text("等待秒数") },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
            )
            Text(
                "公网接口请用 https://。明文 HTTP 只允许本机或局域网，例如 http://127.0.0.1:11434/v1 或 http://192.168.1.8:11434/v1，密钥可填 ollama。手机上的 127.0.0.1 是手机自己；模拟器访问电脑可用 http://10.0.2.2:11434/v1。不要把密钥发到公网 HTTP。",
                color = Muted,
                fontSize = 13.sp,
                modifier = Modifier.padding(top = 10.dp),
            )
            Row(Modifier.fillMaxWidth().padding(top = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                Text("本地演练（不调用模型）", modifier = Modifier.weight(1f))
                Switch(checked = mock, onCheckedChange = { mock = it })
            }
            Row(Modifier.fillMaxWidth().padding(top = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                Text("本地没有的词再查在线词典", modifier = Modifier.weight(1f))
                Switch(checked = online, onCheckedChange = { online = it })
            }
            Button(
                onClick = {
                    val accepted = onSave(
                        AppSettings(
                            aiBaseUrl = baseUrl,
                            aiApiKey = apiKey,
                            aiModel = model,
                            aiTimeout = timeout.toDoubleOrNull() ?: 90.0,
                            aiMock = mock,
                            dictOnlineEnabled = online,
                        )
                    )
                    if (accepted) saved += 1
                },
                modifier = Modifier.padding(top = 12.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Accent),
            ) { Text("保存设置") }
            if (saved > 0) {
                Text("设置已保存。", color = Accent, modifier = Modifier.padding(top = 8.dp))
            }
            Text(
                "没有配置模型时，分句和查词仍然可用。开始精读时会说明需要先填写接口。",
                color = Faint,
                fontSize = 13.sp,
                modifier = Modifier.padding(top = 12.dp),
            )
        }
        Spacer(Modifier.height(48.dp))
    }
}

@Composable
private fun DictionarySheet(
    token: String,
    data: LookupResult,
    saved: Boolean,
    onClose: () -> Unit,
    onToggle: () -> Unit,
) {
    Column(Modifier.padding(horizontal = 20.dp, vertical = 8.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
            Text(token, fontFamily = FontFamily.Serif, fontSize = 26.sp, fontWeight = FontWeight.SemiBold)
            TextButton(onClick = onClose) { Text("关闭") }
        }
        if (!data.ok) {
            Text(data.message.ifBlank { "这个词暂时查不到。" }, color = Muted, modifier = Modifier.padding(top = 8.dp, bottom = 24.dp))
            return
        }
        if (data.lemma.isNotBlank() && !sameWord(token, data.lemma)) {
            Text("原形 ${data.lemma}", color = Muted, modifier = Modifier.padding(top = 6.dp))
        }
        if (data.ipa.isNotBlank()) Text(data.ipa, fontFamily = FontFamily.Serif, modifier = Modifier.padding(top = 6.dp))
        if (data.pos.isNotBlank()) {
            Text(
                data.pos,
                modifier = Modifier
                    .padding(top = 8.dp)
                    .background(Soft, RoundedCornerShape(999.dp))
                    .padding(horizontal = 8.dp, vertical = 2.dp),
                fontSize = 12.sp,
            )
        }
        data.senses.forEach { Text("· $it", modifier = Modifier.padding(top = 4.dp)) }
        if (data.example.isNotBlank()) Text(data.example, fontFamily = FontFamily.Serif, modifier = Modifier.padding(top = 10.dp))
        if (data.exampleZh.isNotBlank()) Text(data.exampleZh, color = Muted, modifier = Modifier.padding(top = 4.dp))
        if (data.message.isNotBlank()) Text(data.message, color = Muted, modifier = Modifier.padding(top = 8.dp))
        if (data.source == "local" || data.source == "online") {
            Text(if (data.source == "online") "来源：在线词典" else "来源：本地词库", color = Faint, fontSize = 12.sp, modifier = Modifier.padding(top = 8.dp))
        }
        val enabled = data.found && data.lemma.isNotBlank()
        Button(
            onClick = onToggle,
            enabled = enabled,
            modifier = Modifier.padding(top = 12.dp, bottom = 28.dp),
            colors = ButtonDefaults.buttonColors(containerColor = Accent),
        ) {
            Text(
                when {
                    !enabled -> "未收录，不能加入"
                    saved -> "移出生词本"
                    else -> "加入生词本"
                }
            )
        }
    }
}

private fun sameWord(token: String, lemma: String): Boolean {
    val normalized = token.lowercase().replace('’', '\'').replace('‘', '\'').trim('.')
    return normalized == lemma.lowercase()
}

private fun cleartextProblem(url: String): String? {
    val trimmed = url.trim()
    if (trimmed.isEmpty()) return null
    val lower = trimmed.lowercase()
    if (!lower.startsWith("http://")) return null
    val host = hostFromHttpUrl(trimmed)
    return if (host.isNotBlank() && isLocalOrLanHost(host)) {
        null
    } else {
        "明文 HTTP 只允许本机或局域网地址。公网接口请使用 https://，避免把密钥发到明文连接。"
    }
}

private fun hostFromHttpUrl(url: String): String {
    val authority = url.substringAfter("://").substringBefore("/").substringBefore("?")
    return if (authority.startsWith("[")) {
        authority.substringAfter("[").substringBefore("]")
    } else {
        authority.substringBefore(":")
    }
}

private fun isLocalOrLanHost(host: String): Boolean {
    val value = host.lowercase().trim('[', ']')
    if (value == "localhost" || value.endsWith(".localhost") || value.endsWith(".local")) return true
    val parts = value.split('.')
    if (parts.size == 4 && parts.all { it.toIntOrNull() != null }) {
        val nums = parts.map { it.toInt() }
        if (nums.any { it !in 0..255 }) return false
        return nums[0] == 10 ||
            nums[0] == 127 ||
            (nums[0] == 192 && nums[1] == 168) ||
            (nums[0] == 172 && nums[1] in 16..31) ||
            (nums[0] == 169 && nums[1] == 254)
    }
    if (value == "::1") return true
    val firstHextet = value.substringBefore(':')
    return firstHextet.startsWith("fc") || firstHextet.startsWith("fd") || value.startsWith("fe80:")
}
