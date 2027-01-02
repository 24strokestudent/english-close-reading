import { pasteboard } from '@kit.BasicServicesKit';
import {
  API_MODE_RELAY,
  AppSettings,
  RELAY_BASE_URL,
  RELAY_REDEEM_PAGE,
  RelayBalance,
  parseRelayBalance,
  parseRelayRedeem
} from '../model/Types';
import { relayBalance, relayRedeem } from '../model/NativeClient';

const PRIMARY = '#1D4E40';
const ON_PRIMARY = '#FFFFFF';
const ON_SURFACE = '#1E1B18';
const ON_SURFACE_VARIANT = '#5F5950';
const SURFACE_LOWEST = '#FFFFFF';
const BACKGROUND = '#FBF8F3';
const OUTLINE = '#8C8478';
const DIVIDER = '#E8E2D7';
const INK_FAINT = '#7A736A';

@Component
export struct AccountPane {
  @Prop settings: AppSettings;
  @Prop balance: RelayBalance;
  @Prop busy: boolean;
  onBusy: (busy: boolean) => void = () => {};
  onBalance: (balance: RelayBalance) => void = () => {};
  onSettings: (settings: AppSettings) => void = () => {};
  onBanner: (info: boolean, text: string) => void = () => {};
  @State tab: number = 0;
  @State username: string = '';
  @State code: string = '';
  @State token: string = '';

  aboutToAppear(): void {
    this.username = this.settings.relayUsername;
    this.tab = this.settings.relayToken.length === 0 ? 0 : 1;
    this.refreshBalance();
  }

  private async refreshBalance(): Promise<void> {
    if (this.settings.relayToken.length === 0) {
      return;
    }
    this.onBusy(true);
    const parsed = parseRelayBalance(await relayBalance(this.settings.relayToken, RELAY_BASE_URL));
    this.onBusy(false);
    if (parsed.ok) {
      this.onBalance(parsed);
    } else {
      this.onBanner(false, parsed.message.length > 0 ? parsed.message : '余额没有刷新。请稍后重试。');
    }
  }

  private async copyToken(): Promise<void> {
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.settings.relayToken);
      await pasteboard.getSystemPasteboard().setData(data);
      this.onBanner(true, '密钥已复制。换设备时可以在「已有密钥」里粘贴登录。');
    } catch (err) {
      this.onBanner(false, '密钥没有复制成功。请长按后手动复制。');
    }
  }

  build() {
    Scroll() {
      Column() {
        Column() {
          Text('当前方式')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(ON_SURFACE)
          Text(this.settings.usingRelay() ? '内置账户：用兑换码开户或续费后即可精读。' : '自定义 API：正在使用你在设置里填写的接口。')
            .fontSize(14)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 8 })
          if (this.settings.usingRelay() && this.settings.relayToken.length > 0) {
            Text(`用户名  ${this.settings.relayUsername.length > 0 ? this.settings.relayUsername : this.balance.username}`)
              .fontSize(16)
              .fontColor(ON_SURFACE)
              .margin({ top: 8 })
            Text(`剩余次数  ${this.balance.ok ? this.balance.remainingCredits : '—'}`)
              .fontSize(16)
              .fontColor(ON_SURFACE)
              .margin({ top: 4 })
            Text(`已用 ${this.balance.ok ? this.balance.usedCredits : '—'} · 合计 ${this.balance.ok ? this.balance.totalCredits : '—'}`)
              .fontSize(14)
              .fontColor(ON_SURFACE_VARIANT)
              .margin({ top: 4 })
            Row() {
              Button(this.busy ? '正在刷新…' : '刷新余额')
                .height(40)
                .backgroundColor('#DCE9E1')
                .fontColor('#143A2F')
                .enabled(!this.busy)
                .onClick(() => {
                  this.refreshBalance();
                })
              Button('复制密钥')
                .height(40)
                .margin({ left: 8 })
                .backgroundColor(SURFACE_LOWEST)
                .fontColor(PRIMARY)
                .border({ width: 1, color: PRIMARY })
                .onClick(() => {
                  this.copyToken();
                })
            }
            .margin({ top: 12 })
          } else if (this.settings.usingRelay()) {
            Text('还没有登录。新用户可以开户并兑换，每张 5 元充值卡含 300 次。')
              .fontSize(14)
              .fontColor(ON_SURFACE_VARIANT)
              .margin({ top: 8 })
          }
        }
        .width('100%')
        .padding(16)
        .backgroundColor(SURFACE_LOWEST)
        .border({ width: 1, color: DIVIDER })
        .borderRadius(16)
        .alignItems(HorizontalAlign.Start)

        Column() {
          Text('兑换充值卡')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(ON_SURFACE)
          Text('充值卡 5 元，含 300 次精读。兑换码形如 RDM-XXXX-XXXX-XXXX。')
            .fontSize(12)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 6 })
          Row() {
            this.ModeButton('新用户开户', 0)
            this.ModeButton('老用户续费', 1)
            this.ModeButton('已有密钥', 2)
          }
          .margin({ top: 12 })
          if (this.tab !== 2) {
            Text('用户名')
              .fontSize(12)
              .fontColor(ON_SURFACE_VARIANT)
              .margin({ top: 12 })
            TextInput({ text: this.username, placeholder: '2 到 32 个字，可用中文' })
              .width('100%')
              .height(44)
              .margin({ top: 6 })
              .fontColor(ON_SURFACE)
              .placeholderColor(INK_FAINT)
              .backgroundColor(BACKGROUND)
              .border({ width: 1, color: OUTLINE })
              .borderRadius(8)
              .onChange((value: string) => {
                this.username = value;
              })
            Text('兑换码')
              .fontSize(12)
              .fontColor(ON_SURFACE_VARIANT)
              .margin({ top: 12 })
            TextInput({ text: this.code, placeholder: 'RDM-XXXX-XXXX-XXXX' })
              .width('100%')
              .height(44)
              .margin({ top: 6 })
              .fontColor(ON_SURFACE)
              .placeholderColor(INK_FAINT)
              .backgroundColor(BACKGROUND)
              .border({ width: 1, color: OUTLINE })
              .borderRadius(8)
              .onChange((value: string) => {
                this.code = value;
              })
            Button(this.busy ? '正在提交…' : (this.tab === 0 ? '开户并兑换' : '续费充值'))
              .width('100%')
              .height(44)
              .margin({ top: 16 })
              .backgroundColor(PRIMARY)
              .fontColor(ON_PRIMARY)
              .enabled(!this.busy)
              .onClick(() => {
                this.submitRedeem();
              })
          } else {
            Text('rd_ 密钥')
              .fontSize(12)
              .fontColor(ON_SURFACE_VARIANT)
              .margin({ top: 12 })
            TextInput({ text: this.token, placeholder: 'rd_...' })
              .width('100%')
              .height(44)
              .margin({ top: 6 })
              .type(InputType.Password)
              .fontColor(ON_SURFACE)
              .placeholderColor(INK_FAINT)
              .backgroundColor(BACKGROUND)
              .border({ width: 1, color: OUTLINE })
              .borderRadius(8)
              .onChange((value: string) => {
                this.token = value;
              })
            Button(this.busy ? '正在验证…' : '验证并登录')
              .width('100%')
              .height(44)
              .margin({ top: 16 })
              .backgroundColor(PRIMARY)
              .fontColor(ON_PRIMARY)
              .enabled(!this.busy)
              .onClick(() => {
                this.loginWithToken();
              })
          }
        }
        .width('100%')
        .padding(16)
        .margin({ top: 12 })
        .backgroundColor(SURFACE_LOWEST)
        .border({ width: 1, color: DIVIDER })
        .borderRadius(16)
        .alignItems(HorizontalAlign.Start)

        Text(`也可以打开网页兑换：${RELAY_REDEEM_PAGE} 。密钥只保存在这台设备上。`)
          .fontSize(12)
          .fontColor(ON_SURFACE_VARIANT)
          .margin({ top: 12 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  ModeButton(label: string, index: number) {
    Button(label)
      .height(36)
      .margin({ right: 8 })
      .fontSize(12)
      .backgroundColor(this.tab === index ? '#DCE9E1' : BACKGROUND)
      .fontColor(this.tab === index ? '#143A2F' : ON_SURFACE_VARIANT)
      .onClick(() => {
        this.tab = index;
      })
  }

  private async submitRedeem(): Promise<void> {
    const mode = this.tab === 0 ? 'register' : 'topup';
    this.onBusy(true);
    const payload = JSON.stringify({
      mode: mode,
      username: this.username.trim(),
      code: this.code.trim(),
      base_url: RELAY_BASE_URL
    });
    const parsed = parseRelayRedeem(await relayRedeem(payload));
    this.onBusy(false);
    if (!parsed.ok) {
      this.onBanner(false, parsed.message.length > 0 ? parsed.message : '兑换没有完成。请检查用户名和兑换码。');
      return;
    }
    this.code = '';
    const next = new AppSettings();
    next.aiBaseUrl = this.settings.aiBaseUrl;
    next.aiApiKey = this.settings.aiApiKey;
    next.aiModel = this.settings.aiModel;
    next.aiTimeout = this.settings.aiTimeout;
    next.aiMock = this.settings.aiMock;
    next.dictOnlineEnabled = this.settings.dictOnlineEnabled;
    next.apiMode = API_MODE_RELAY;
    next.relayUsername = this.username.trim();
    next.relayToken = mode === 'register' ? parsed.token : this.settings.relayToken;
    this.onSettings(next);
    const balance = new RelayBalance();
    balance.ok = true;
    balance.username = next.relayUsername;
    balance.remainingCredits = parsed.remainingCredits;
    balance.enabled = true;
    this.onBalance(balance);
    this.onBanner(true, parsed.message.length > 0 ? parsed.message : (mode === 'register' ? '开户成功。可以马上开始精读。请复制保存 rd_ 密钥。' : `充值成功。剩余 ${parsed.remainingCredits} 次。`));
  }

  private async loginWithToken(): Promise<void> {
    this.onBusy(true);
    const parsed = parseRelayBalance(await relayBalance(this.token.trim(), RELAY_BASE_URL));
    this.onBusy(false);
    if (!parsed.ok) {
      this.onBanner(false, parsed.message.length > 0 ? parsed.message : '密钥没有通过验证。请检查是否复制完整。');
      return;
    }
    const next = new AppSettings();
    next.aiBaseUrl = this.settings.aiBaseUrl;
    next.aiApiKey = this.settings.aiApiKey;
    next.aiModel = this.settings.aiModel;
    next.aiTimeout = this.settings.aiTimeout;
    next.aiMock = this.settings.aiMock;
    next.dictOnlineEnabled = this.settings.dictOnlineEnabled;
    next.apiMode = API_MODE_RELAY;
    next.relayUsername = parsed.username;
    next.relayToken = this.token.trim();
    this.token = '';
    this.onSettings(next);
    this.onBalance(parsed);
    this.onBanner(true, `已登录 ${parsed.username}。可以马上开始精读。`);
  }
}
