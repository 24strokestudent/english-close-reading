package com.zhenghaotian.closereading

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject

private enum class RedeemTab { Register, Topup, Token }

@Composable
internal fun AccountPane(
    settings: AppSettings,
    balance: RelayBalance?,
    busy: Boolean,
    onBusy: (Boolean) -> Unit,
    onBalance: (RelayBalance?) -> Unit,
    onSettings: (AppSettings) -> Unit,
    onBanner: (Boolean, String) -> Unit,
) {
    var tab by remember { mutableStateOf(if (settings.relayToken.isBlank()) RedeemTab.Register else RedeemTab.Topup) }
    var username by remember(settings.relayUsername) { mutableStateOf(settings.relayUsername) }
    var code by remember { mutableStateOf("") }
    var token by remember { mutableStateOf("") }
    var lastToken by remember { mutableStateOf(settings.relayToken) }
    val scope = rememberCoroutineScope()
    val context = LocalContext.current

    fun refreshBalance(tokenValue: String = settings.relayToken) {
        if (tokenValue.isBlank()) {
            onBalance(null)
            return
        }
        onBusy(true)
        scope.launch {
            val parsed = withContext(Dispatchers.IO) {
                parseRelayBalance(NativeBridge.relayBalance(tokenValue, RELAY_BASE_URL))
            }
            onBusy(false)
            if (parsed.ok) {
                onBalance(parsed)
                if (parsed.username.isNotBlank() && parsed.username != settings.relayUsername) {
                    onSettings(settings.copy(relayUsername = parsed.username, apiMode = API_MODE_RELAY, relayToken = tokenValue))
                }
            } else {
                onBanner(false, parsed.message.ifBlank { "余额没有刷新。请稍后重试。" })
            }
        }
    }

    LaunchedEffect(settings.relayToken, settings.apiMode) {
        lastToken = settings.relayToken
        if (settings.relayToken.isNotBlank()) {
            refreshBalance(settings.relayToken)
        }
    }

    Column(
        Modifier
            .fillMaxSize()
            .clipToBounds()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = ScreenHorizontal),
    ) {
        WhiteCard {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("当前方式", style = TitleMediumStyle, color = OnSurface)
                Text(
                    if (settings.usingRelay()) "内置账户：用兑换码开户或续费后即可精读。"
                    else "自定义 API：正在使用你在设置里填写的接口。",
                    style = BodyMediumStyle,
                    color = OnSurfaceVariant,
                )
                if (settings.usingRelay() && settings.relayToken.isNotBlank()) {
                    Text("用户名  ${settings.relayUsername.ifBlank { balance?.username.orEmpty().ifBlank { "已登录" } }}", style = BodyLargeStyle, color = OnSurface)
                    Text("剩余次数  ${balance?.remainingCredits ?: "—"}", style = BodyLargeStyle, color = OnSurface)
                    Text(
                        "已用 ${balance?.usedCredits ?: "—"} · 合计 ${balance?.totalCredits ?: "—"}",
                        style = BodyMediumStyle,
                        color = OnSurfaceVariant,
                    )
                    if (balance?.enabled == false) {
                        Text("这个账户已停用。请兑换新的充值卡，或联系发卡的人。", style = BodyMediumStyle, color = OnErrorContainer)
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.padding(top = 4.dp)) {
                        TonalActionButton(text = if (busy) "正在刷新…" else "刷新余额", onClick = { refreshBalance() }, enabled = !busy)
                        OutlinedActionButton(
                            text = "复制密钥",
                            onClick = {
                                copyText(context, settings.relayToken)
                                onBanner(true, "密钥已复制。换设备时可以在「已有密钥」里粘贴登录。")
                            },
                            enabled = settings.relayToken.isNotBlank(),
                        )
                    }
                } else if (settings.usingRelay()) {
                    Text("还没有登录。新用户可以开户并兑换，每张 5 元充值卡含 300 次。", style = BodyMediumStyle, color = OnSurfaceVariant)
                }
            }
        }
        Spacer(Modifier.height(12.dp))
        WhiteCard {
            Column {
                Text("兑换充值卡", style = TitleMediumStyle, color = OnSurface)
                Text("充值卡 5 元，含 300 次精读。兑换码形如 RDM-XXXX-XXXX-XXXX。", style = BodySmallStyle, color = OnSurfaceVariant, modifier = Modifier.padding(top = 6.dp))
                Row(
                    Modifier
                        .fillMaxWidth()
                        .padding(top = 12.dp),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    ModeChip("新用户开户", tab == RedeemTab.Register) { tab = RedeemTab.Register }
                    ModeChip("老用户续费", tab == RedeemTab.Topup) { tab = RedeemTab.Topup }
                    ModeChip("已有密钥", tab == RedeemTab.Token) { tab = RedeemTab.Token }
                }
                if (tab != RedeemTab.Token) {
                    AccountField(
                        value = username,
                        onValueChange = { username = it },
                        label = "用户名",
                        placeholder = "2 到 32 个字，可用中文",
                        modifier = Modifier.padding(top = 12.dp),
                    )
                    AccountField(
                        value = code,
                        onValueChange = { code = it },
                        label = "兑换码",
                        placeholder = "RDM-XXXX-XXXX-XXXX",
                        modifier = Modifier.padding(top = 10.dp),
                    )
                    PrimaryActionButton(
                        text = if (busy) "正在提交…" else if (tab == RedeemTab.Register) "开户并兑换" else "续费充值",
                        onClick = {
                            val mode = if (tab == RedeemTab.Register) "register" else "topup"
                            onBusy(true)
                            scope.launch {
                                val payload = JSONObject()
                                    .put("mode", mode)
                                    .put("username", username.trim())
                                    .put("code", code.trim())
                                    .put("base_url", RELAY_BASE_URL)
                                    .toString()
                                val parsed = withContext(Dispatchers.IO) {
                                    parseRelayRedeem(NativeBridge.relayRedeem(payload))
                                }
                                onBusy(false)
                                if (!parsed.ok) {
                                    onBanner(false, parsed.message.ifBlank { "兑换没有完成。请检查用户名和兑换码。" })
                                    return@launch
                                }
                                code = ""
                                if (mode == "register") {
                                    val next = settings.copy(
                                        apiMode = API_MODE_RELAY,
                                        relayUsername = username.trim(),
                                        relayToken = parsed.token,
                                    )
                                    lastToken = parsed.token
                                    onSettings(next)
                                    onBanner(true, parsed.message.ifBlank { "开户成功。可以马上开始精读。" } + " 请复制保存 rd_ 密钥，页面不会再次完整展示给别人。")
                                } else {
                                    onSettings(settings.copy(apiMode = API_MODE_RELAY, relayUsername = username.trim()))
                                    val extra = if (settings.relayToken.isBlank()) " 这台设备还没有密钥，请到「已有密钥」登录后再精读。" else ""
                                    onBanner(true, parsed.message.ifBlank { "充值成功。剩余 ${parsed.remainingCredits} 次。" } + extra)
                                }
                                onBalance(
                                    RelayBalance(
                                        ok = true,
                                        username = username.trim(),
                                        remainingCredits = parsed.remainingCredits,
                                        usedCredits = balance?.usedCredits ?: 0,
                                        totalCredits = maxOf(balance?.totalCredits ?: 0, parsed.remainingCredits),
                                        enabled = true,
                                        message = "",
                                        errorCode = "",
                                    ),
                                )
                                val tokenToCheck = if (mode == "register") parsed.token else settings.relayToken
                                if (tokenToCheck.isNotBlank()) refreshBalance(tokenToCheck)
                            }
                        },
                        enabled = !busy,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(top = 16.dp),
                    )
                } else {
                    AccountField(
                        value = token,
                        onValueChange = { token = it },
                        label = "rd_ 密钥",
                        placeholder = "rd_...",
                        password = true,
                        modifier = Modifier.padding(top = 12.dp),
                    )
                    PrimaryActionButton(
                        text = if (busy) "正在验证…" else "验证并登录",
                        onClick = {
                            onBusy(true)
                            scope.launch {
                                val parsed = withContext(Dispatchers.IO) {
                                    parseRelayBalance(NativeBridge.relayBalance(token.trim(), RELAY_BASE_URL))
                                }
                                onBusy(false)
                                if (!parsed.ok) {
                                    onBanner(false, parsed.message.ifBlank { "密钥没有通过验证。请检查是否复制完整。" })
                                    return@launch
                                }
                                val next = settings.copy(
                                    apiMode = API_MODE_RELAY,
                                    relayUsername = parsed.username,
                                    relayToken = token.trim(),
                                )
                                lastToken = token.trim()
                                onSettings(next)
                                onBalance(parsed)
                                token = ""
                                onBanner(true, "已登录 ${parsed.username}。可以马上开始精读。")
                            }
                        },
                        enabled = !busy,
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(top = 16.dp),
                    )
                }
                if (lastToken.startsWith("rd_") && tab == RedeemTab.Register && settings.relayToken.isNotBlank()) {
                    Text("当前密钥  ${settings.relayToken}", style = BodySmallStyle, color = OnSurfaceVariant, modifier = Modifier.padding(top = 10.dp))
                }
            }
        }
        Spacer(Modifier.height(12.dp))
        Text(
            "也可以打开网页兑换：$RELAY_REDEEM_PAGE 。密钥只保存在这台设备上，不会写进安装包。",
            style = BodySmallStyle,
            color = OnSurfaceVariant,
        )
        Spacer(Modifier.height(ListBottomSpacer))
    }
}

@Composable
private fun ModeChip(text: String, selected: Boolean, onClick: () -> Unit) {
    FilterChip(
        selected = selected,
        onClick = onClick,
        label = { Text(text, style = LabelMediumStyle) },
        colors = FilterChipDefaults.filterChipColors(
            selectedContainerColor = PrimaryContainer,
            selectedLabelColor = OnPrimaryContainer,
        ),
    )
}

@Composable
private fun AccountField(
    value: String,
    onValueChange: (String) -> Unit,
    label: String,
    placeholder: String,
    modifier: Modifier = Modifier,
    password: Boolean = false,
) {
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        modifier = modifier.fillMaxWidth(),
        label = { Text(label) },
        placeholder = { Text(placeholder, color = InkFaint) },
        singleLine = true,
        visualTransformation = if (password) PasswordVisualTransformation() else androidx.compose.ui.text.input.VisualTransformation.None,
        keyboardOptions = KeyboardOptions(
            capitalization = KeyboardCapitalization.None,
            autoCorrect = false,
        ),
    )
}

private fun copyText(context: Context, value: String) {
    val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
    clipboard.setPrimaryClip(ClipData.newPlainText("relay-token", value))
}
