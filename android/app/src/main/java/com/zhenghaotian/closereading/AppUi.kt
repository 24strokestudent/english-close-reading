package com.zhenghaotian.closereading

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.IntrinsicSize
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.MenuBook
import androidx.compose.material.icons.automirrored.outlined.MenuBook
import androidx.compose.material.icons.filled.AccountCircle
import androidx.compose.material.icons.filled.Book
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.outlined.AccountCircle
import androidx.compose.material.icons.outlined.Book
import androidx.compose.material.icons.outlined.Close
import androidx.compose.material.icons.outlined.Delete
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material.icons.outlined.Visibility
import androidx.compose.material.icons.outlined.VisibilityOff
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.activity.compose.BackHandler
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.focus.onFocusEvent
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject

private enum class Tab { Read, Vocab, Account, Settings }

private val NavigationBarMinHeight = 80.dp

private data class ActiveWord(val sentenceId: Int, val tokenIndex: Int)

private data class WordRange(val tokenIndex: Int, val start: Int, val end: Int, val text: String)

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
    var editing by remember { mutableStateOf(true) }
    var confirmClearVocab by remember { mutableStateOf(false) }
    var showVocabImport by remember { mutableStateOf(false) }
    var vocabImportText by rememberSaveable { mutableStateOf("") }
    var vocabImportBusy by remember { mutableStateOf(false) }
    var reviewSession by remember { mutableStateOf<VocabReviewSession?>(null) }
    var reviewTick by remember { mutableIntStateOf(0) }
    var activeWord by remember { mutableStateOf<ActiveWord?>(null) }
    var tapHintVisible by remember { mutableStateOf(true) }
    var showTranslation by rememberSaveable { mutableStateOf(true) }
    var showNote by rememberSaveable { mutableStateOf(true) }
    var relayBalance by remember { mutableStateOf<RelayBalance?>(null) }
    var accountBusy by remember { mutableStateOf(false) }
    var quotaPrompt by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val importSheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val focusManager = LocalFocusManager.current
    val keyboard = LocalSoftwareKeyboardController.current
    val context = LocalContext.current
    val pickWordList = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri: Uri? ->
        if (uri == null) return@rememberLauncherForActivityResult
        scope.launch {
            val decoded = withContext(Dispatchers.IO) {
                runCatching {
                    context.contentResolver.openInputStream(uri)?.use { stream ->
                        decodeImportedWordList(stream.readBytes())
                    } ?: throw IllegalArgumentException("这个文件读不出来。")
                }
            }
            decoded.onSuccess { text ->
                vocabImportText = text
                banner = true to "已载入文件，确认后点「导入」。"
            }.onFailure { error ->
                banner = false to (error.message ?: "这个文件读不出来。")
            }
        }
    }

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
            settings.usingRelay() && settings.relayToken.isNotBlank() && relayBalance?.ok == true ->
                "剩余 ${relayBalance?.remainingCredits ?: 0} 次"
            obj.optBoolean("ai_ready") && settings.usingRelay() -> "内置账户已登录"
            obj.optBoolean("ai_ready") -> "模型已配置：${obj.optString("model").ifBlank { "已填写" }}"
            else -> "模型未配置"
        }
    }

    fun persist(next: AppSettings) {
        settings = next
        store.save(next)
        refreshStatus()
    }

    fun refreshRelayBalance() {
        if (!settings.usingRelay() || settings.relayToken.isBlank()) {
            relayBalance = null
            refreshStatus()
            return
        }
        scope.launch {
            val parsed = withContext(Dispatchers.IO) {
                parseRelayBalance(NativeBridge.relayBalance(settings.relayToken, RELAY_BASE_URL))
            }
            if (parsed.ok) {
                relayBalance = parsed
                if (parsed.username.isNotBlank() && parsed.username != settings.relayUsername) {
                    persist(settings.copy(relayUsername = parsed.username))
                } else {
                    refreshStatus()
                }
            }
        }
    }

    fun dismissKeyboard() {
        keyboard?.hide()
        focusManager.clearFocus()
    }

    fun clearVocabByRemoval() {
        vocab.map { it.lemma }.forEach { lemma ->
            applyVocabPayload(NativeBridge.removeVocab(lemma))
        }
        reloadVocab()
        reviewSession = null
    }

    fun startVocabReview() {
        val started = VocabReviewSession.start(vocab)
        if (started == null) {
            banner = false to "还没有生词，先去精读收几个词再抽背。"
            reviewSession = null
            return
        }
        banner = null
        reviewSession = started
        reviewTick += 1
    }

    fun bumpReview() {
        reviewTick += 1
    }

    LaunchedEffect(settings) { refreshStatus() }
    LaunchedEffect(settings.relayToken, settings.apiMode) { refreshRelayBalance() }

    val reviewing = tab == Tab.Vocab && reviewSession != null
    BackHandler(enabled = reviewing) {
        reviewSession = null
    }

    val readingMode = result?.ok == true && !editing
    val density = LocalDensity.current
    val layoutDirection = LocalLayoutDirection.current
    var bottomBarHeightPx by remember { mutableIntStateOf(0) }
    val navigationBarsBottom = WindowInsets.navigationBars.getBottom(density)

    Scaffold(
        containerColor = Background,
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = when (tab) {
                            Tab.Read -> "精读"
                            Tab.Vocab -> if (reviewing) "抽背" else "生词本 · ${vocab.size} 个"
                            Tab.Account -> "账户与充值"
                            Tab.Settings -> "设置"
                        },
                        style = TopAppBarTitleStyle,
                    )
                },
                actions = {
                    when (tab) {
                        Tab.Read, Tab.Account, Tab.Settings -> StatusPill(
                            status = status,
                            modifier = Modifier.padding(end = 12.dp),
                        )
                        Tab.Vocab -> if (reviewing) {
                            TextButton(
                                onClick = { reviewSession = null },
                                modifier = Modifier.defaultMinSize(minHeight = TouchTarget),
                            ) { Text("返回", style = LabelLargeStyle, color = Primary) }
                        } else {
                            TextButton(
                                onClick = { showVocabImport = true },
                                modifier = Modifier.defaultMinSize(minHeight = TouchTarget),
                            ) { Text("导入", style = LabelLargeStyle, color = Primary) }
                            if (vocab.isNotEmpty()) {
                                IconButton(
                                    onClick = { confirmClearVocab = true },
                                    modifier = Modifier.size(TouchTarget),
                                ) {
                                    Icon(Icons.Outlined.Delete, contentDescription = "清空生词本")
                                }
                            }
                        }
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = Surface,
                    titleContentColor = OnSurface,
                    actionIconContentColor = OnSurfaceVariant,
                ),
            )
        },
        bottomBar = {
            NavigationBar(
                modifier = Modifier.onSizeChanged { bottomBarHeightPx = it.height },
                containerColor = SurfaceContainer,
            ) {
                NavigationBarItem(
                    selected = tab == Tab.Read,
                    onClick = { tab = Tab.Read },
                    icon = {
                        Icon(
                            if (tab == Tab.Read) Icons.AutoMirrored.Filled.MenuBook else Icons.AutoMirrored.Outlined.MenuBook,
                            contentDescription = "精读",
                        )
                    },
                    label = { Text("精读") },
                    colors = navigationColors(),
                )
                NavigationBarItem(
                    selected = tab == Tab.Vocab,
                    onClick = { tab = Tab.Vocab },
                    icon = {
                        BadgedBox(
                            badge = {
                                if (vocab.isNotEmpty()) {
                                    Badge { Text(vocab.size.toString()) }
                                }
                            },
                        ) {
                            Icon(
                                if (tab == Tab.Vocab) Icons.Filled.Book else Icons.Outlined.Book,
                                contentDescription = "生词本",
                            )
                        }
                    },
                    label = { Text("生词本") },
                    colors = navigationColors(),
                )
                NavigationBarItem(
                    selected = tab == Tab.Account,
                    onClick = { tab = Tab.Account },
                    icon = {
                        Icon(
                            if (tab == Tab.Account) Icons.Filled.AccountCircle else Icons.Outlined.AccountCircle,
                            contentDescription = "账户与充值",
                        )
                    },
                    label = { Text("账户") },
                    colors = navigationColors(),
                )
                NavigationBarItem(
                    selected = tab == Tab.Settings,
                    onClick = { tab = Tab.Settings },
                    icon = {
                        Icon(
                            if (tab == Tab.Settings) Icons.Filled.Settings else Icons.Outlined.Settings,
                            contentDescription = "设置",
                        )
                    },
                    label = { Text("设置") },
                    colors = navigationColors(),
                )
            }
        },
    ) { padding ->
        // Scaffold measures the body across the full window and draws the bottom
        // bar on top of it. The three pages share this slot, so each scroll
        // viewport has to stop at the bar's top edge. Use the larger of Scaffold's
        // padding, the measured NavigationBar height, and the 80.dp bar plus the
        // system navigation inset. Consume that reserved height before imePadding
        // so opening the keyboard does not add the bar a second time.
        val measuredBottomBar = with(density) { bottomBarHeightPx.toDp() }
        val minimumBottomBar = NavigationBarMinHeight + with(density) { navigationBarsBottom.toDp() }
        val contentPadding = PaddingValues(
            start = padding.calculateLeftPadding(layoutDirection),
            top = padding.calculateTopPadding(),
            end = padding.calculateRightPadding(layoutDirection),
            bottom = maxOf(
                padding.calculateBottomPadding(),
                measuredBottomBar,
                minimumBottomBar,
            ),
        )
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(contentPadding)
                .consumeWindowInsets(contentPadding)
                .imePadding()
                .clipToBounds()
                .pointerInput(Unit) {
                    detectTapGestures(onTap = { dismissKeyboard() })
                },
        ) {
            banner?.let { (info, text) ->
                val kind = when {
                    !info -> BannerKind.Warning
                    result?.mock == true || text.contains("演练") -> BannerKind.Mock
                    else -> BannerKind.Info
                }
                val showRechargeAction = quotaPrompt || text.contains("剩余次数不足") || text.contains("充值")
                val showAccountAction = !info && (status == "模型未配置" || text.contains("账户") || showRechargeAction)
                val showSettingsAction = !info && !showAccountAction && text.contains("设置")
                Box(Modifier.padding(horizontal = ScreenHorizontal, vertical = 8.dp)) {
                    MessageBanner(
                        text = text,
                        kind = kind,
                        actionLabel = when {
                            showRechargeAction || showAccountAction -> "去充值"
                            showSettingsAction -> "去设置"
                            else -> null
                        },
                        onAction = when {
                            showRechargeAction || showAccountAction -> {
                                { tab = Tab.Account }
                            }
                            showSettingsAction -> {
                                { tab = Tab.Settings }
                            }
                            else -> null
                        },
                    )
                }
            }
            Box(
                Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .clipToBounds(),
            ) {
                when (tab) {
                    Tab.Read -> ReadPane(
                        article = article,
                        onArticle = { article = it },
                        result = result,
                        busy = busy,
                        editing = editing,
                        readingMode = readingMode,
                        vocab = vocab,
                        activeWord = activeWord,
                        showTranslation = showTranslation,
                        showNote = showNote,
                        tapHintVisible = tapHintVisible,
                        onShowTranslation = { showTranslation = it },
                        onShowNote = { showNote = it },
                        onSample = {
                            article = NativeBridge.sampleArticle()
                            result = null
                            editing = true
                            banner = true to "已载入示例。点「开始精读」即可。"
                        },
                        onClear = {
                            article = ""
                            result = null
                            editing = true
                            banner = null
                            activeWord = null
                        },
                        onEdit = { editing = true },
                        onReturnReading = { editing = false },
                        onRead = {
                            dismissKeyboard()
                            if (article.isBlank()) {
                                banner = false to "文章是空的。请先粘贴英语文章，或点「载入示例」。"
                                return@ReadPane
                            }
                            busy = true
                            banner = null
                            quotaPrompt = false
                            scope.launch {
                                val parsed = withContext(Dispatchers.IO) {
                                    parseCloseRead(NativeBridge.closeRead(article, settings.toJson()))
                                }
                                result = parsed
                                editing = !parsed.ok
                                banner = when {
                                    !parsed.ok -> false to parsed.message.ifBlank { "精读没有完成。请看上面的说明后重试。" }
                                    parsed.mock -> true to parsed.message.ifBlank { "当前是本地演练，译文不是模型生成的。" }
                                    else -> null
                                }
                                quotaPrompt = !parsed.ok && quotaExhausted(parsed)
                                busy = false
                                if (parsed.ok && !parsed.mock) {
                                    refreshRelayBalance()
                                } else if (quotaPrompt) {
                                    refreshRelayBalance()
                                }
                            }
                        },
                        onWord = { sentenceId, tokenIndex, token ->
                            tapHintVisible = false
                            activeWord = ActiveWord(sentenceId, tokenIndex)
                            lookupToken = token
                            lookup = LookupResult(true, token, "", false, "", "", emptyList(), "", "", "", "正在查询…")
                            scope.launch {
                                lookup = withContext(Dispatchers.IO) {
                                    parseLookup(NativeBridge.lookup(token, settings.toJson()))
                                }
                            }
                        },
                    )
                    Tab.Vocab -> {
                        val session = reviewSession
                        if (session != null) {
                            VocabReviewPane(
                                session = session,
                                tick = reviewTick,
                                onFlip = {
                                    session.flip()
                                    bumpReview()
                                },
                                onRemembered = {
                                    session.markRemembered()
                                    bumpReview()
                                },
                                onForgot = {
                                    session.markNotRemembered()
                                    bumpReview()
                                },
                                onAgain = { startVocabReview() },
                                onExit = { reviewSession = null },
                            )
                        } else {
                            VocabPane(
                                vocab = vocab,
                                warning = vocabState.warning,
                                onRemove = { lemma -> applyVocabPayload(NativeBridge.removeVocab(lemma)) },
                                onGoRead = { tab = Tab.Read },
                                onReview = { startVocabReview() },
                                onImport = { showVocabImport = true },
                            )
                        }
                    }
                    Tab.Account -> AccountPane(
                        settings = settings,
                        balance = relayBalance,
                        busy = accountBusy,
                        onBusy = { accountBusy = it },
                        onBalance = { relayBalance = it },
                        onSettings = { next ->
                            persist(next)
                            quotaPrompt = false
                        },
                        onBanner = { info, text -> banner = info to text },
                    )
                    Tab.Settings -> SettingsPane(
                        settings = settings,
                        onOpenAccount = { tab = Tab.Account },
                        onSave = { next ->
                            val problem = if (next.usingRelay()) null else cleartextProblem(next.aiBaseUrl)
                            if (problem != null) {
                                banner = false to problem
                                false
                            } else {
                                persist(next)
                                banner = true to "设置已保存。"
                                true
                            }
                        },
                    )
                }
            }
        }
    }

    if (confirmClearVocab) {
        AlertDialog(
            onDismissRequest = { confirmClearVocab = false },
            title = { Text("清空生词本") },
            text = { Text("确定清空生词本？这些词只存在这台设备里。") },
            confirmButton = {
                TextButton(onClick = {
                    clearVocabByRemoval()
                    confirmClearVocab = false
                }) { Text("清空") }
            },
            dismissButton = { TextButton(onClick = { confirmClearVocab = false }) { Text("取消") } },
        )
    }

    if (showVocabImport) {
        ModalBottomSheet(
            onDismissRequest = { if (!vocabImportBusy) showVocabImport = false },
            sheetState = importSheetState,
            containerColor = SurfaceContainerLowest,
            scrimColor = Scrim.copy(alpha = 0.32f),
            shape = RoundedCornerShape(topStart = RadiusXl, topEnd = RadiusXl),
        ) {
            VocabImportSheet(
                text = vocabImportText,
                busy = vocabImportBusy,
                onText = { vocabImportText = it },
                onPickFile = {
                    pickWordList.launch(arrayOf("text/plain", "text/*", "application/octet-stream", "*/*"))
                },
                onImport = {
                    if (vocabImportText.isBlank()) {
                        banner = false to "请先选择文本文件，或粘贴词表。"
                        return@VocabImportSheet
                    }
                    vocabImportBusy = true
                    scope.launch {
                        val parsed = withContext(Dispatchers.IO) {
                            parseVocabImport(NativeBridge.importVocab(vocabImportText))
                        }
                        vocabImportBusy = false
                        if (parsed.ok) {
                            reloadVocab()
                            showVocabImport = false
                            vocabImportText = ""
                            banner = true to parsed.message.ifBlank { "导入完成。" }
                        } else {
                            banner = false to parsed.message.ifBlank { "生词本没有更新。" }
                        }
                    }
                },
                onCancel = { if (!vocabImportBusy) showVocabImport = false },
            )
        }
    }

    lookup?.let { data ->
        ModalBottomSheet(
            onDismissRequest = {
                lookup = null
                activeWord = null
            },
            sheetState = sheetState,
            containerColor = SurfaceContainerLowest,
            scrimColor = Scrim.copy(alpha = 0.32f),
            shape = RoundedCornerShape(topStart = RadiusXl, topEnd = RadiusXl),
        ) {
            DictionarySheet(
                token = lookupToken,
                data = data,
                saved = vocab.any { it.lemma == data.lemma },
                onClose = {
                    lookup = null
                    activeWord = null
                },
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
                                    ),
                                ),
                            ),
                        )
                    }
                },
            )
        }
    }
}

@Composable
private fun navigationColors() = NavigationBarItemDefaults.colors(
    selectedIconColor = OnPrimaryContainer,
    selectedTextColor = OnSurface,
    indicatorColor = PrimaryContainer,
    unselectedIconColor = OnSurfaceVariant,
    unselectedTextColor = OnSurfaceVariant,
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun ReadPane(
    article: String,
    onArticle: (String) -> Unit,
    result: CloseReadResult?,
    busy: Boolean,
    editing: Boolean,
    readingMode: Boolean,
    vocab: List<VocabEntry>,
    activeWord: ActiveWord?,
    showTranslation: Boolean,
    showNote: Boolean,
    tapHintVisible: Boolean,
    onShowTranslation: (Boolean) -> Unit,
    onShowNote: (Boolean) -> Unit,
    onSample: () -> Unit,
    onClear: () -> Unit,
    onEdit: () -> Unit,
    onReturnReading: () -> Unit,
    onRead: () -> Unit,
    onWord: (Int, Int, String) -> Unit,
) {
    val paragraphs = result?.paragraphs.orEmpty()
    Column(
        Modifier
            .fillMaxSize()
            .clipToBounds()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = ScreenHorizontal),
    ) {
        AnimatedVisibility(
            visible = readingMode,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            CollapsedArticleBar(
                article = article,
                sentenceCount = result?.sentenceCount ?: 0,
                paragraphCount = paragraphs.size,
                onEdit = onEdit,
            )
        }
        AnimatedVisibility(
            visible = !readingMode,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            Column {
                ArticleInputCard(
                    article = article,
                    onArticle = onArticle,
                    busy = busy,
                    canReturnReading = result?.ok == true && editing,
                    onRead = onRead,
                    onSample = onSample,
                    onClear = onClear,
                    onReturnReading = onReturnReading,
                )
                Spacer(Modifier.height(16.dp))
                HowToUseCard()
            }
        }
        if (paragraphs.isNotEmpty()) {
            Spacer(Modifier.height(16.dp))
            DisplayChips(
                showTranslation = showTranslation,
                showNote = showNote,
                tapHintVisible = tapHintVisible && readingMode,
                onShowTranslation = onShowTranslation,
                onShowNote = onShowNote,
            )
            Spacer(Modifier.height(12.dp))
            paragraphs.forEachIndexed { index, paragraph ->
                Text(
                    "第 ${index + 1} 段",
                    style = ParagraphLabelStyle,
                    modifier = Modifier.padding(top = if (index == 0) 0.dp else ParagraphGap, bottom = 8.dp),
                )
                paragraph.sentences.forEachIndexed { sentenceIndex, sentence ->
                    SentenceBlock(
                        sentence = sentence,
                        vocab = vocab,
                        showTranslation = showTranslation,
                        showNote = showNote,
                        activeTokenIndex = activeWord?.takeIf { it.sentenceId == sentence.id }?.tokenIndex,
                        onWord = { tokenIndex, token -> onWord(sentence.id, tokenIndex, token) },
                    )
                    if (sentenceIndex != paragraph.sentences.lastIndex) {
                        Spacer(Modifier.height(SentenceGap))
                        Box(
                            Modifier
                                .fillMaxWidth()
                                .height(1.dp)
                                .background(Divider),
                        )
                        Spacer(Modifier.height(SentenceGap))
                    }
                }
            }
        } else if (!readingMode) {
            Spacer(Modifier.height(16.dp))
            Text("还没有精读结果。贴上文章，或先载入示例，然后点「开始精读」。", color = InkFaint, style = BodyMediumStyle)
        }
        if (!readingMode) {
            Text(
                "文章只会发给你在设置里填写的模型。词义和生词本留在这台设备上。作者：郑皓天。",
                color = OnSurfaceVariant,
                style = BodySmallStyle,
                modifier = Modifier.padding(top = 16.dp),
            )
        }
        Spacer(Modifier.height(ListBottomSpacer))
    }
}

@Composable
private fun CollapsedArticleBar(
    article: String,
    sentenceCount: Int,
    paragraphCount: Int,
    onEdit: () -> Unit,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .background(SurfaceContainer, RoundedCornerShape(RadiusLg))
            .padding(12.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Icon(
            Icons.AutoMirrored.Outlined.MenuBook,
            contentDescription = null,
            tint = OnSurfaceVariant,
        )
        Column(Modifier.weight(1f)) {
            Text("共 $sentenceCount 句 · $paragraphCount 段", style = LabelLargeStyle, color = OnSurface)
            Text(
                article.replace('\n', ' ').trim(),
                style = BodySmallStyle,
                color = OnSurfaceVariant,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }
        TonalActionButton(text = "编辑文章", onClick = onEdit)
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun ArticleInputCard(
    article: String,
    onArticle: (String) -> Unit,
    busy: Boolean,
    canReturnReading: Boolean,
    onRead: () -> Unit,
    onSample: () -> Unit,
    onClear: () -> Unit,
    onReturnReading: () -> Unit,
) {
    val bringIntoView = remember { BringIntoViewRequester() }
    val scope = rememberCoroutineScope()
    WhiteCard {
        Column {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text("英语文章", style = TitleMediumStyle, color = OnSurface)
                Text("段落之间空一行", style = BodySmallStyle, color = InkFaint)
            }
            OutlinedTextField(
                value = article,
                onValueChange = onArticle,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(180.dp)
                    .padding(top = 8.dp)
                    .bringIntoViewRequester(bringIntoView)
                    .onFocusEvent { state ->
                        if (state.isFocused) {
                            scope.launch { bringIntoView.bringIntoView() }
                        }
                    },
                placeholder = { Text("把英语文章贴在这里。段落之间空一行。也可以先载入示例。", color = InkFaint) },
                textStyle = InputEnglishStyle,
                colors = fieldColors(),
            )
            Row(
                Modifier
                    .fillMaxWidth()
                    .padding(top = 12.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                PrimaryActionButton(text = if (busy) "正在精读…" else "开始精读", onClick = onRead, enabled = !busy)
                OutlinedActionButton(text = "载入示例", onClick = onSample, enabled = !busy)
                Spacer(Modifier.weight(1f))
                TextButton(
                    onClick = onClear,
                    enabled = !busy,
                    modifier = Modifier.defaultMinSize(minHeight = TouchTarget),
                ) { Text("清空", style = LabelLargeStyle, color = Primary) }
            }
            if (canReturnReading) {
                TextButton(
                    onClick = onReturnReading,
                    enabled = !busy,
                    modifier = Modifier.defaultMinSize(minHeight = TouchTarget),
                ) { Text("返回阅读", style = LabelLargeStyle, color = Primary) }
            }
        }
    }
}

@Composable
private fun HowToUseCard() {
    WhiteCard {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text("怎么用", style = TitleMediumStyle, color = OnSurface)
            Text("1. 打开「账户」，用兑换码开户或登录。也可以在设置里填写自己的接口。", style = BodyMediumStyle, color = OnSurfaceVariant)
            Text("2. 贴上英语文章，或先载入示例。", style = BodyMediumStyle, color = OnSurfaceVariant)
            Text("3. 点「开始精读」，按句查看译文和结构说明。", style = BodyMediumStyle, color = OnSurfaceVariant)
            Text("4. 轻点单词查意思，需要时收进生词本。", style = BodyMediumStyle, color = OnSurfaceVariant)
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun DisplayChips(
    showTranslation: Boolean,
    showNote: Boolean,
    tapHintVisible: Boolean,
    onShowTranslation: (Boolean) -> Unit,
    onShowNote: (Boolean) -> Unit,
) {
    Row(
        Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        FilterChip(
            selected = true,
            onClick = {},
            enabled = false,
            label = { Text("原文", style = LabelMediumStyle) },
            leadingIcon = { Text("✓", style = LabelMediumStyle) },
            colors = FilterChipDefaults.filterChipColors(
                disabledContainerColor = SurfaceContainer,
                disabledLabelColor = OnSurfaceVariant,
                disabledLeadingIconColor = OnSurfaceVariant,
                disabledSelectedContainerColor = SurfaceContainer,
            ),
            border = FilterChipDefaults.filterChipBorder(
                enabled = false,
                selected = true,
                borderColor = Color.Transparent,
                disabledBorderColor = Color.Transparent,
            ),
        )
        FilterChip(
            selected = showTranslation,
            onClick = { onShowTranslation(!showTranslation) },
            label = { Text("译文", style = LabelMediumStyle) },
            colors = chipColors(),
        )
        FilterChip(
            selected = showNote,
            onClick = { onShowNote(!showNote) },
            label = { Text("结构说明", style = LabelMediumStyle) },
            colors = chipColors(),
        )
        if (tapHintVisible) {
            Text("轻点单词查词", style = BodySmallStyle, color = InkFaint, modifier = Modifier.padding(start = 4.dp))
        }
    }
}

@Composable
private fun chipColors() = FilterChipDefaults.filterChipColors(
    containerColor = Color.Transparent,
    labelColor = OnSurfaceVariant,
    selectedContainerColor = PrimaryContainer,
    selectedLabelColor = OnPrimaryContainer,
)

@Composable
private fun SentenceBlock(
    sentence: PackedSentence,
    vocab: List<VocabEntry>,
    showTranslation: Boolean,
    showNote: Boolean,
    activeTokenIndex: Int?,
    onWord: (Int, String) -> Unit,
) {
    Row(Modifier.fillMaxWidth()) {
        Text(
            "${sentence.id + 1}",
            style = SentenceIndexStyle,
            modifier = Modifier.width(24.dp).padding(top = 6.dp),
        )
        Column(Modifier.weight(1f)) {
            ClickableEnglish(
                sentence = sentence,
                vocab = vocab,
                activeTokenIndex = activeTokenIndex,
                onWord = onWord,
            )
            if (showTranslation) {
                Text(
                    sentence.translation.ifBlank { "译文未生成" },
                    style = ReadingTranslationStyle.copy(
                        color = if (sentence.translation.isBlank()) InkFaint else InkTranslation,
                    ),
                    modifier = Modifier.padding(top = 6.dp),
                )
            }
            if (showNote && sentence.note.isNotBlank()) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 8.dp)
                        .height(IntrinsicSize.Min)
                        .background(SurfaceContainer, RoundedCornerShape(RadiusSm)),
                ) {
                    Box(
                        Modifier
                            .width(3.dp)
                            .fillMaxHeight()
                            .background(NoteAccent),
                    )
                    Column(Modifier.padding(horizontal = 10.dp, vertical = 8.dp)) {
                        Text("结构", style = LabelMediumStyle, color = OnSurfaceVariant)
                        Text(sentence.note, style = ReadingNoteStyle, modifier = Modifier.padding(top = 2.dp))
                    }
                }
            }
        }
    }
}

@Composable
private fun ClickableEnglish(
    sentence: PackedSentence,
    vocab: List<VocabEntry>,
    activeTokenIndex: Int?,
    onWord: (Int, String) -> Unit,
) {
    val ranges = remember(sentence) {
        val items = mutableListOf<WordRange>()
        var cursor = 0
        sentence.tokens.forEachIndexed { index, token ->
            val start = cursor
            cursor += token.text.length
            if (token.word) {
                items += WordRange(index, start, cursor, token.text)
            }
        }
        items
    }
    val annotated = remember(sentence, activeTokenIndex) {
        buildAnnotatedString {
            sentence.tokens.forEachIndexed { index, token ->
                if (token.word) {
                    pushStringAnnotation("token", index.toString())
                    withStyle(
                        SpanStyle(
                            color = if (activeTokenIndex == index) OnPrimary else OnSurface,
                            fontFamily = ReadingSerif,
                            fontWeight = FontWeight.Normal,
                            fontSize = ReadingEnglishStyle.fontSize,
                        ),
                    ) { append(token.text) }
                    pop()
                } else {
                    withStyle(
                        SpanStyle(
                            color = OnSurface,
                            fontFamily = ReadingSerif,
                            fontWeight = FontWeight.Normal,
                            fontSize = ReadingEnglishStyle.fontSize,
                        ),
                    ) { append(token.text) }
                }
            }
        }
    }
    var layout by remember { mutableStateOf<TextLayoutResult?>(null) }
    Text(
        text = annotated,
        style = ReadingEnglishStyle,
        onTextLayout = { layout = it },
        modifier = Modifier
            .fillMaxWidth()
            .drawBehind {
                val textLayout = layout ?: return@drawBehind
                ranges.forEach { range ->
                    val rects = highlightRects(textLayout, range.start, range.end)
                    val active = activeTokenIndex == range.tokenIndex
                    val saved = vocab.any { tokenMatchesVocab(range.text, it) }
                    rects.forEach { rect ->
                        if (active) {
                            drawRoundRect(
                                color = Primary,
                                topLeft = Offset(rect.left - 1.dp.toPx(), rect.top),
                                size = Size(rect.width + 2.dp.toPx(), rect.height),
                                cornerRadius = CornerRadius(RadiusXs.toPx(), RadiusXs.toPx()),
                            )
                        } else if (saved) {
                            val barHeight = 3.dp.toPx()
                            val top = rect.bottom - rect.height * 0.20f
                            drawRect(
                                color = SavedWordHighlight,
                                topLeft = Offset(rect.left, top),
                                size = Size(rect.width, barHeight.coerceAtMost(rect.height * 0.20f).coerceAtLeast(barHeight)),
                            )
                        }
                    }
                }
            }
            .pointerInput(annotated) {
                detectTapGestures { position ->
                    val offset = layout?.getOffsetForPosition(position) ?: return@detectTapGestures
                    annotated.getStringAnnotations("token", offset, offset).firstOrNull()?.let { annotation ->
                        val index = annotation.item.toIntOrNull() ?: return@detectTapGestures
                        val token = sentence.tokens.getOrNull(index) ?: return@detectTapGestures
                        onWord(index, token.text)
                    }
                }
            },
    )
}

private fun highlightRects(layout: TextLayoutResult, start: Int, end: Int): List<Rect> {
    if (start >= end || start >= layout.layoutInput.text.length) return emptyList()
    val last = (end - 1).coerceAtMost(layout.layoutInput.text.length - 1)
    val firstLine = layout.getLineForOffset(start)
    val lastLine = layout.getLineForOffset(last)
    val rects = mutableListOf<Rect>()
    for (line in firstLine..lastLine) {
        val lineStart = maxOf(start, layout.getLineStart(line))
        val lineEnd = minOf(end, layout.getLineEnd(line, visibleEnd = true))
        if (lineStart >= lineEnd) continue
        val left = layout.getBoundingBox(lineStart).left
        val right = layout.getBoundingBox(lineEnd - 1).right
        rects += Rect(left, layout.getLineTop(line), right, layout.getLineBottom(line))
    }
    return rects
}

@Composable
private fun VocabPane(
    vocab: List<VocabEntry>,
    warning: String,
    onRemove: (String) -> Unit,
    onGoRead: () -> Unit,
    onReview: () -> Unit,
    onImport: () -> Unit,
) {
    LazyColumn(
        Modifier
            .fillMaxSize()
            .clipToBounds()
            .padding(horizontal = ScreenHorizontal),
    ) {
        item {
            Text("生词本保存在这台设备上。清除应用数据后会消失。", color = OnSurfaceVariant, style = BodyMediumStyle)
            if (warning.isNotBlank()) {
                Spacer(Modifier.height(12.dp))
                MessageBanner(text = warning, kind = BannerKind.Warning)
            }
            Spacer(Modifier.height(12.dp))
            Row(
                Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                PrimaryActionButton(text = "抽背", onClick = onReview)
                OutlinedActionButton(text = "导入", onClick = onImport)
            }
            Spacer(Modifier.height(12.dp))
        }
        if (vocab.isEmpty()) {
            item {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 48.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Box(
                        modifier = Modifier
                            .size(72.dp)
                            .background(SurfaceContainer, CircleShape),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(Icons.Outlined.Book, contentDescription = null, tint = OnSurfaceVariant, modifier = Modifier.size(32.dp))
                    }
                    Text("还没有生词", style = TitleMediumStyle, color = OnSurface, modifier = Modifier.padding(top = 16.dp))
                    Text(
                        "读文章时点开单词，再点「加入生词本」，或点「导入」收进一整份词表。",
                        style = BodyMediumStyle,
                        color = OnSurfaceVariant,
                        modifier = Modifier.padding(top = 8.dp, start = 24.dp, end = 24.dp),
                    )
                    Row(
                        modifier = Modifier.padding(top = 16.dp),
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                    ) {
                        TonalActionButton(text = "去精读", onClick = onGoRead)
                        OutlinedActionButton(text = "导入", onClick = onImport)
                    }
                }
            }
        } else {
            items(vocab, key = { it.lemma }) { entry ->
                VocabCard(entry = entry, onRemove = { onRemove(entry.lemma) })
                Spacer(Modifier.height(12.dp))
            }
        }
        item { Spacer(Modifier.height(ListBottomSpacer)) }
    }
}

@Composable
private fun VocabImportSheet(
    text: String,
    busy: Boolean,
    onText: (String) -> Unit,
    onPickFile: () -> Unit,
    onImport: () -> Unit,
    onCancel: () -> Unit,
) {
    Column(
        Modifier
            .padding(horizontal = 20.dp, vertical = 8.dp)
            .navigationBarsPadding()
            .imePadding(),
    ) {
        Text("导入生词", style = TitleMediumStyle, color = OnSurface)
        Text(
            "可选文本文件，或直接粘贴。一行一个单词；也可以用逗号、分号或 Tab 分隔。单词后面可以写中文意思。本地词库里有的词会补上音标、词性和例句。",
            style = BodyMediumStyle,
            color = OnSurfaceVariant,
            modifier = Modifier.padding(top = 8.dp),
        )
        OutlinedActionButton(
            text = "选择文本文件",
            onClick = onPickFile,
            enabled = !busy,
            modifier = Modifier.padding(top = 12.dp),
        )
        OutlinedTextField(
            value = text,
            onValueChange = onText,
            modifier = Modifier
                .fillMaxWidth()
                .height(180.dp)
                .padding(top = 12.dp),
            placeholder = { Text("把词表贴在这里。", color = InkFaint) },
            textStyle = InputEnglishStyle,
            colors = fieldColors(),
            enabled = !busy,
        )
        Row(
            Modifier
                .fillMaxWidth()
                .padding(top = 16.dp, bottom = 20.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            OutlinedActionButton(
                text = "取消",
                onClick = onCancel,
                enabled = !busy,
                modifier = Modifier.weight(1f),
            )
            PrimaryActionButton(
                text = if (busy) "正在导入…" else "导入",
                onClick = onImport,
                enabled = !busy,
                modifier = Modifier.weight(1f),
            )
        }
    }
}

@Composable
private fun VocabCard(entry: VocabEntry, onRemove: () -> Unit) {
    WhiteCard {
        Row(verticalAlignment = Alignment.Top) {
            Column(Modifier.weight(1f)) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Text(entry.surface.ifBlank { entry.lemma }, style = VocabWordStyle)
                    if (entry.ipa.isNotBlank()) {
                        Text(entry.ipa, style = BodyMediumStyle, color = OnSurfaceVariant)
                    }
                    if (entry.pos.isNotBlank()) {
                        PosChip(entry.pos)
                    }
                }
                if (entry.lemma.isNotBlank() && entry.surface.isNotBlank() && !sameWord(entry.surface, entry.lemma)) {
                    PillLabel(
                        text = "原形 ${entry.lemma}",
                        background = SurfaceContainer,
                        foreground = OnSurfaceVariant,
                        modifier = Modifier.padding(top = 8.dp),
                    )
                }
                if (entry.senses.isNotEmpty()) {
                    Text(
                        entry.senses.joinToString("；"),
                        style = BodyMediumStyle,
                        color = OnSurface,
                        modifier = Modifier.padding(top = 8.dp),
                    )
                }
                if (entry.example.isNotBlank()) {
                    Text(
                        entry.example,
                        style = BodySmallStyle.copy(fontFamily = ReadingSerif, color = OnSurfaceVariant),
                        modifier = Modifier.padding(top = 6.dp),
                    )
                }
            }
            IconButton(onClick = onRemove, modifier = Modifier.size(TouchTarget)) {
                Icon(Icons.Outlined.Close, contentDescription = "移出", tint = OnSurfaceVariant)
            }
        }
    }
}

@Composable
private fun SettingsPane(settings: AppSettings, onOpenAccount: () -> Unit, onSave: (AppSettings) -> Boolean) {
    var baseUrl by remember(settings) { mutableStateOf(settings.aiBaseUrl) }
    var apiKey by remember(settings) { mutableStateOf(settings.aiApiKey) }
    var model by remember(settings) { mutableStateOf(settings.aiModel) }
    var timeout by remember(settings) { mutableStateOf(settings.aiTimeout.toInt().toString()) }
    var mock by remember(settings) { mutableStateOf(settings.aiMock) }
    var online by remember(settings) { mutableStateOf(settings.dictOnlineEnabled) }
    var customMode by remember(settings) { mutableStateOf(!settings.usingRelay()) }
    var saved by remember { mutableIntStateOf(0) }
    var keyVisible by remember { mutableStateOf(false) }

    Column(
        Modifier
            .fillMaxSize()
            .clipToBounds()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = ScreenHorizontal),
    ) {
        WhiteCard {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("账户与充值", style = TitleMediumStyle, color = OnSurface)
                Text(
                    if (settings.usingRelay()) {
                        if (settings.relayUsername.isNotBlank()) "当前使用内置账户：${settings.relayUsername}"
                        else "当前使用内置账户。还没有登录时，请先兑换充值卡。"
                    } else {
                        "当前使用自定义 API。日常使用可以改回内置账户。"
                    },
                    style = BodyMediumStyle,
                    color = OnSurfaceVariant,
                )
                PrimaryActionButton(text = "打开账户与充值", onClick = onOpenAccount)
            }
        }
        Spacer(Modifier.height(12.dp))
        WhiteCard {
            Column {
                Text("高级：自定义 API", style = TitleMediumStyle, color = OnSurface)
                SettingSwitchRow(
                    title = "使用自己的接口",
                    subtitle = "打开后使用下面的地址、密钥和模型名。关掉则回到内置账户。",
                    checked = customMode,
                    onCheckedChange = { customMode = it },
                )
                SettingsField(
                    value = baseUrl,
                    onValueChange = { baseUrl = it },
                    label = "接口地址",
                    placeholder = "https://api.openai.com/v1",
                    modifier = Modifier.padding(top = 12.dp),
                )
                SettingsField(
                    value = apiKey,
                    onValueChange = { apiKey = it },
                    label = "API 密钥",
                    modifier = Modifier.padding(top = 10.dp),
                    visualTransformation = if (keyVisible) VisualTransformation.None else PasswordVisualTransformation(),
                    keyboardOptions = KeyboardOptions(
                        capitalization = KeyboardCapitalization.None,
                        autoCorrect = false,
                        keyboardType = KeyboardType.Password,
                    ),
                    trailing = {
                        IconButton(onClick = { keyVisible = !keyVisible }, modifier = Modifier.size(TouchTarget)) {
                            Icon(
                                if (keyVisible) Icons.Outlined.VisibilityOff else Icons.Outlined.Visibility,
                                contentDescription = if (keyVisible) "隐藏密钥" else "显示密钥",
                            )
                        }
                    },
                )
                SettingsField(
                    value = model,
                    onValueChange = { model = it },
                    label = "模型名",
                    placeholder = "gpt-4o-mini",
                    modifier = Modifier.padding(top = 10.dp),
                )
                SettingsField(
                    value = timeout,
                    onValueChange = { timeout = it.filter { ch -> ch.isDigit() }.take(3) },
                    label = "等待秒数",
                    modifier = Modifier.padding(top = 10.dp),
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                    suffix = { Text("秒", color = OnSurfaceVariant) },
                )
                Text(
                    "模型使用 OpenAI 兼容接口。密钥加密保存在这台设备上，不会写进安装包。",
                    color = OnSurfaceVariant,
                    style = BodySmallStyle,
                    modifier = Modifier.padding(top = 12.dp),
                )
            }
        }
        Spacer(Modifier.height(12.dp))
        WhiteCard {
            Column {
                Text("本地与词典选项", style = TitleMediumStyle, color = OnSurface)
                SettingSwitchRow(
                    title = "本地演练（不调用模型）",
                    subtitle = "打开后不请求模型，只显示带「演练」字样的占位译文。",
                    checked = mock,
                    onCheckedChange = { mock = it },
                )
                SettingSwitchRow(
                    title = "本地没有的词再查在线词典",
                    subtitle = "本地词库没有的词，再向在线词典查询。",
                    checked = online,
                    onCheckedChange = { online = it },
                )
            }
        }
        PrimaryActionButton(
            text = "保存设置",
            onClick = {
                val accepted = onSave(
                    settings.copy(
                        aiBaseUrl = baseUrl,
                        aiApiKey = apiKey,
                        aiModel = model,
                        aiTimeout = timeout.toDoubleOrNull() ?: 90.0,
                        aiMock = mock,
                        dictOnlineEnabled = online,
                        apiMode = if (customMode) API_MODE_CUSTOM else API_MODE_RELAY,
                    ),
                )
                if (accepted) saved += 1
            },
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = 16.dp),
        )
        if (saved > 0) {
            Text("设置已保存。", color = Primary, style = BodyMediumStyle, modifier = Modifier.padding(top = 8.dp))
        }
        Text(
            "公网接口请用 https://。明文 HTTP 只允许本机或局域网，例如 http://127.0.0.1:11434/v1 或 http://192.168.1.8:11434/v1，密钥可填 ollama。手机上的 127.0.0.1 是手机自己；模拟器访问电脑可用 http://10.0.2.2:11434/v1。不要把密钥发到公网 HTTP。",
            color = OnSurfaceVariant,
            style = BodySmallStyle,
            modifier = Modifier.padding(top = 12.dp),
        )
        Text(
            "没有配置模型时，分句和查词仍然可用。开始精读时会说明需要先填写接口。",
            color = InkFaint,
            style = BodySmallStyle,
            modifier = Modifier.padding(top = 12.dp),
        )
        Spacer(Modifier.height(ListBottomSpacer))
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun SettingsField(
    value: String,
    onValueChange: (String) -> Unit,
    label: String,
    modifier: Modifier = Modifier,
    placeholder: String = "",
    visualTransformation: VisualTransformation = VisualTransformation.None,
    keyboardOptions: KeyboardOptions = KeyboardOptions.Default,
    trailing: (@Composable () -> Unit)? = null,
    suffix: (@Composable () -> Unit)? = null,
) {
    val bringIntoView = remember { BringIntoViewRequester() }
    val scope = rememberCoroutineScope()
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        modifier = modifier
            .fillMaxWidth()
            .bringIntoViewRequester(bringIntoView)
            .onFocusEvent { state ->
                if (state.isFocused) {
                    scope.launch { bringIntoView.bringIntoView() }
                }
            },
        label = { Text(label) },
        placeholder = if (placeholder.isNotBlank()) {
            { Text(placeholder, color = InkFaint) }
        } else {
            null
        },
        visualTransformation = visualTransformation,
        keyboardOptions = keyboardOptions,
        trailingIcon = trailing,
        suffix = suffix,
        colors = fieldColors(),
        singleLine = true,
    )
}

@Composable
private fun SettingSwitchRow(
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
) {
    Row(
        Modifier
            .fillMaxWidth()
            .padding(top = 12.dp)
            .defaultMinSize(minHeight = TouchTarget),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f).padding(end = 12.dp)) {
            Text(title, style = BodyLargeStyle, color = OnSurface)
            Text(subtitle, style = BodySmallStyle, color = OnSurfaceVariant, modifier = Modifier.padding(top = 2.dp))
        }
        Switch(
            checked = checked,
            onCheckedChange = onCheckedChange,
            colors = SwitchDefaults.colors(
                checkedThumbColor = OnPrimary,
                checkedTrackColor = Primary,
                uncheckedTrackColor = SurfaceContainerHigh,
                uncheckedBorderColor = Outline,
            ),
        )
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
    Column(
        Modifier
            .padding(horizontal = 20.dp, vertical = 8.dp)
            .navigationBarsPadding(),
    ) {
        Row(
            Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                modifier = Modifier.weight(1f),
            ) {
                Text(token, style = SheetWordStyle)
                if (data.lemma.isNotBlank() && !sameWord(token, data.lemma)) {
                    PillLabel(
                        text = "原形 ${data.lemma}",
                        background = SurfaceContainer,
                        foreground = OnSurfaceVariant,
                    )
                }
            }
            IconButton(onClick = onClose, modifier = Modifier.size(TouchTarget)) {
                Icon(Icons.Outlined.Close, contentDescription = "关闭")
            }
        }
        if (!data.ok) {
            Text(
                data.message.ifBlank { "这个词暂时查不到。" },
                color = OnSurfaceVariant,
                style = BodyMediumStyle,
                modifier = Modifier.padding(top = 8.dp, bottom = 24.dp),
            )
            return
        }
        if (data.message == "正在查询…" && data.ipa.isBlank() && data.senses.isEmpty()) {
            Text("正在查询…", color = OnSurfaceVariant, style = BodyMediumStyle, modifier = Modifier.padding(top = 8.dp, bottom = 24.dp))
            return
        }
        Row(
            modifier = Modifier.padding(top = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            if (data.ipa.isNotBlank()) Text(data.ipa, style = SheetIpaStyle)
            if (data.pos.isNotBlank()) PosChip(data.pos)
        }
        data.senses.forEachIndexed { index, sense ->
            Text("${index + 1}. $sense", style = BodyLargeStyle, color = OnSurface, modifier = Modifier.padding(top = 6.dp))
        }
        if (data.example.isNotBlank() || data.exampleZh.isNotBlank()) {
            Column(
                Modifier
                    .fillMaxWidth()
                    .padding(top = 12.dp)
                    .background(SurfaceContainer, RoundedCornerShape(RadiusMd))
                    .padding(12.dp),
            ) {
                Text("例句", style = LabelMediumStyle, color = OnSurfaceVariant)
                if (data.example.isNotBlank()) {
                    Text(data.example, style = BodyLargeStyle.copy(fontFamily = ReadingSerif), modifier = Modifier.padding(top = 6.dp))
                }
                if (data.exampleZh.isNotBlank()) {
                    Text(data.exampleZh, style = BodyMediumStyle, color = OnSurfaceVariant, modifier = Modifier.padding(top = 4.dp))
                }
            }
        }
        if (data.message.isNotBlank()) {
            Text(data.message, color = OnSurfaceVariant, style = BodyMediumStyle, modifier = Modifier.padding(top = 8.dp))
        }
        if (data.source == "local" || data.source == "online") {
            Text(
                if (data.source == "online") "来源：在线词典" else "来源：本地词库",
                color = InkFaint,
                style = BodySmallStyle,
                modifier = Modifier.padding(top = 8.dp),
            )
        }
        val enabled = data.found && data.lemma.isNotBlank()
        if (!enabled) {
            PrimaryActionButton(
                text = "未收录，不能加入",
                onClick = {},
                enabled = false,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 16.dp, bottom = 20.dp),
            )
        } else if (saved) {
            TonalActionButton(
                text = "移出生词本",
                onClick = onToggle,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 16.dp, bottom = 20.dp),
            )
        } else {
            PrimaryActionButton(
                text = "加入生词本",
                onClick = onToggle,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(top = 16.dp, bottom = 20.dp),
            )
        }
    }
}

@Composable
private fun fieldColors() = OutlinedTextFieldDefaults.colors(
    focusedBorderColor = Primary,
    unfocusedBorderColor = Outline,
    focusedLabelColor = Primary,
    unfocusedLabelColor = OnSurfaceVariant,
    cursorColor = Primary,
    focusedTextColor = OnSurface,
    unfocusedTextColor = OnSurface,
)

internal fun sameWord(token: String, lemma: String): Boolean {
    val normalized = token.lowercase().replace('’', '\'').replace('‘', '\'').trim('.')
    return normalized == lemma.lowercase()
}

internal fun tokenMatchesVocab(token: String, entry: VocabEntry): Boolean {
    return sameWord(token, entry.surface) || sameWord(token, entry.lemma)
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
