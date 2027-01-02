import { common } from '@kit.AbilityKit';
import { inputMethod } from '@kit.IMEKit';
import {
  AppSettings,
  CloseReadResult,
  LookupResult,
  PackedParagraph,
  PackedSentence,
  TokenSpan,
  VocabEntry,
  VocabLoad,
  API_MODE_CUSTOM,
  API_MODE_RELAY,
  RelayBalance,
  cleartextProblem,
  initSucceeded,
  parseCloseRead,
  parseLookup,
  parseReadiness,
  parseRelayBalance,
  parseVocabState,
  payloadFailed,
  quotaExhausted,
  sameWord,
  tokenMatchesVocab,
  vocabToJson
} from '../model/Types';
import { AccountPane } from './AccountPane';
import {
  addVocab,
  clearVocab,
  closeRead,
  initCore,
  loadVocab,
  lookupWord,
  readiness,
  relayBalance,
  removeVocab,
  sampleArticle
} from '../model/NativeClient';
import { loadSettings, saveSettings } from '../model/SettingsStore';

const PRIMARY = '#1D4E40';
const ON_PRIMARY = '#FFFFFF';
const PRIMARY_CONTAINER = '#DCE9E1';
const ON_PRIMARY_CONTAINER = '#143A2F';
const TERTIARY_CONTAINER = '#FEF3DC';
const ON_TERTIARY_CONTAINER = '#6B3E06';
const ERROR_CONTAINER = '#FCECE8';
const ON_ERROR_CONTAINER = '#7E2715';
const BACKGROUND = '#FBF8F3';
const ON_SURFACE = '#1E1B18';
const ON_SURFACE_VARIANT = '#5F5950';
const SURFACE_LOWEST = '#FFFFFF';
const SURFACE_CONTAINER = '#F3EFE7';
const SURFACE_HIGH = '#EAE4D8';
const OUTLINE = '#8C8478';
const DIVIDER = '#E8E2D7';
const INK_TRANSLATION = '#4A453E';
const INK_FAINT = '#7A736A';
const SAVED_WORD = '#FBE3B3';
const NOTE_ACCENT = '#B9CDBF';

@Entry
@Component
struct Index {
  @State currentTab: number = 0;
  @State article: string = '';
  @State editing: boolean = true;
  @State busy: boolean = false;
  @State hasResult: boolean = false;
  @State result: CloseReadResult = new CloseReadResult();
  @State bannerText: string = '';
  @State bannerInfo: boolean = true;
  @State status: string = '正在读取本机词库…';
  @State vocab: VocabEntry[] = [];
  @State vocabWarning: string = '';
  @State showTranslation: boolean = true;
  @State showNote: boolean = true;
  @State tapHintVisible: boolean = true;
  @State activeSentenceId: number = -1;
  @State activeTokenIndex: number = -1;
  @State sheetOpen: boolean = false;
  @State lookupToken: string = '';
  @State lookup: LookupResult = new LookupResult();
  @State confirmClear: boolean = false;
  @State settings: AppSettings = new AppSettings();
  @State baseUrl: string = '';
  @State apiKey: string = '';
  @State modelName: string = '';
  @State timeoutText: string = '90';
  @State mock: boolean = false;
  @State online: boolean = false;
  @State customMode: boolean = false;
  @State keyVisible: boolean = false;
  @State savedHint: boolean = false;
  @State bootError: string = '';
  @State relayBalanceState: RelayBalance = new RelayBalance();
  @State accountBusy: boolean = false;
  @State quotaPrompt: boolean = false;
  private abilityContext: common.UIAbilityContext | null = null;

  aboutToAppear(): void {
    this.boot();
  }

  private async boot(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      this.abilityContext = context;
      const loaded = await loadSettings(context);
      this.settings = loaded;
      this.syncSettingsFields(loaded);
      await this.refreshRelayBalance();
      const initRaw = await initCore(context.filesDir);
      if (!initSucceeded(initRaw)) {
        this.bootError = '本机词库没有打开。';
      }
      await this.reloadVocab();
      await this.refreshStatus();
    } catch (err) {
      this.bootError = '应用启动没有完成。请重新打开后再试。';
      this.status = '模型未配置';
    }
  }

  private syncSettingsFields(settings: AppSettings): void {
    this.baseUrl = settings.aiBaseUrl;
    this.apiKey = settings.aiApiKey;
    this.modelName = settings.aiModel;
    this.timeoutText = `${settings.aiTimeout}`;
    this.mock = settings.aiMock;
    this.online = settings.dictOnlineEnabled;
    this.customMode = !settings.usingRelay();
  }

  private async persistSettings(next: AppSettings): Promise<void> {
    if (this.abilityContext === null) {
      this.showBanner(false, '设置还没有准备好。');
      return;
    }
    await saveSettings(this.abilityContext, next);
    this.settings = next;
    this.syncSettingsFields(next);
    await this.refreshStatus();
  }

  private async refreshRelayBalance(): Promise<void> {
    if (!this.settings.usingRelay() || this.settings.relayToken.length === 0) {
      this.relayBalanceState = new RelayBalance();
      await this.refreshStatus();
      return;
    }
    const parsed = parseRelayBalance(await relayBalance(this.settings.relayToken, 'https://47-111-75-60.sslip.io/reading/v1'));
    if (parsed.ok) {
      this.relayBalanceState = parsed;
      if (parsed.username.length > 0 && parsed.username !== this.settings.relayUsername) {
        const next = this.settings;
        next.relayUsername = parsed.username;
        await this.persistSettings(next);
        return;
      }
    }
    await this.refreshStatus();
  }

  private async reloadVocab(): Promise<void> {
    const load: VocabLoad = parseVocabState(await loadVocab());
    this.vocab = load.entries;
    this.vocabWarning = load.warning;
  }

  private async applyVocabPayload(raw: string): Promise<boolean> {
    const failed = payloadFailed(raw);
    if (failed.length > 0) {
      this.showBanner(false, failed);
      return false;
    }
    await this.reloadVocab();
    return true;
  }

  private async refreshStatus(): Promise<void> {
    const ready = parseReadiness(await readiness(this.settings.toJson()));
    if (ready.aiMock) {
      this.status = '本地演练模式';
    } else if (this.settings.usingRelay() && this.relayBalanceState.ok) {
      this.status = `剩余 ${this.relayBalanceState.remainingCredits} 次`;
    } else if (ready.aiReady && this.settings.usingRelay()) {
      this.status = '内置账户已登录';
    } else if (ready.aiReady) {
      this.status = `模型已配置：${ready.model.length > 0 ? ready.model : '已填写'}`;
    } else {
      this.status = '模型未配置';
    }
  }

  private showBanner(info: boolean, text: string): void {
    this.bannerInfo = info;
    this.bannerText = text;
  }

  private readingMode(): boolean {
    return this.hasResult && this.result.ok && !this.editing;
  }

  private statusLabel(): string {
    if (this.status.startsWith('模型已配置：')) {
      return `已配置 · ${this.status.substring('模型已配置：'.length)}`;
    }
    return this.status;
  }

  private statusBackground(): string {
    if (this.status.startsWith('模型已配置：') || this.status.startsWith('剩余 ') || this.status === '内置账户已登录') {
      return PRIMARY_CONTAINER;
    }
    if (this.status === '本地演练模式') {
      return TERTIARY_CONTAINER;
    }
    if (this.status === '模型未配置') {
      return ERROR_CONTAINER;
    }
    return SURFACE_CONTAINER;
  }

  private statusForeground(): string {
    if (this.status.startsWith('模型已配置：') || this.status.startsWith('剩余 ') || this.status === '内置账户已登录') {
      return ON_PRIMARY_CONTAINER;
    }
    if (this.status === '本地演练模式') {
      return ON_TERTIARY_CONTAINER;
    }
    if (this.status === '模型未配置') {
      return ON_ERROR_CONTAINER;
    }
    return ON_SURFACE_VARIANT;
  }

  private bannerBackground(): string {
    if (!this.bannerInfo) {
      return ERROR_CONTAINER;
    }
    if (this.result.mock || this.bannerText.indexOf('演练') >= 0) {
      return TERTIARY_CONTAINER;
    }
    return PRIMARY_CONTAINER;
  }

  private bannerForeground(): string {
    if (!this.bannerInfo) {
      return ON_ERROR_CONTAINER;
    }
    if (this.result.mock || this.bannerText.indexOf('演练') >= 0) {
      return ON_TERTIARY_CONTAINER;
    }
    return ON_PRIMARY_CONTAINER;
  }

  private showRechargeAction(): boolean {
    return this.quotaPrompt || this.bannerText.indexOf('剩余次数不足') >= 0 || this.bannerText.indexOf('充值') >= 0 || this.status === '模型未配置' || this.bannerText.indexOf('账户') >= 0;
  }

  private showSettingsAction(): boolean {
    return !this.bannerInfo && !this.showRechargeAction() && this.bannerText.indexOf('设置') >= 0;
  }

  private parseTimeout(text: string): number {
    if (text.length === 0) {
      return 90;
    }
    let value = 0;
    for (let i = 0; i < text.length; i++) {
      const code = text.charCodeAt(i);
      if (code < 48 || code > 57) {
        return 90;
      }
      value = value * 10 + (code - 48);
    }
    return value;
  }

  private titleText(): string {
    if (this.currentTab === 1) {
      return `生词本 · ${this.vocab.length} 个`;
    }
    if (this.currentTab === 2) {
      return '账户与充值';
    }
    if (this.currentTab === 3) {
      return '设置';
    }
    return '精读';
  }

  private wordSaved(token: string): boolean {
    for (let i = 0; i < this.vocab.length; i++) {
      if (tokenMatchesVocab(token, this.vocab[i])) {
        return true;
      }
    }
    return false;
  }

  private lemmaSaved(lemma: string): boolean {
    for (let i = 0; i < this.vocab.length; i++) {
      if (this.vocab[i].lemma === lemma) {
        return true;
      }
    }
    return false;
  }

  private hideKeyboard(): void {
    try {
      this.getUIContext().getFocusController().clearFocus();
    } catch (err) {
      // Focus may already be gone. The input method call below still hides the keyboard.
    }
    try {
      inputMethod.getController().stopInputSession();
    } catch (err) {
      // Some devices reject the session stop if the keyboard is already closed.
    }
  }

  private async startRead(): Promise<void> {
    this.hideKeyboard();
    if (this.article.trim().length === 0) {
      this.showBanner(false, '文章是空的。请先粘贴英语文章，或点「载入示例」。');
      return;
    }
    this.busy = true;
    this.bannerText = '';
    this.quotaPrompt = false;
    try {
      const parsed = parseCloseRead(await closeRead(this.article, this.settings.toJson()));
      this.result = parsed;
      this.hasResult = true;
      this.editing = !parsed.ok;
      if (!parsed.ok) {
        this.showBanner(false, parsed.message.length > 0 ? parsed.message : '精读没有完成。请看上面的说明后重试。');
      } else if (parsed.mock) {
        this.showBanner(true, parsed.message.length > 0 ? parsed.message : '当前是本地演练，译文不是模型生成的。');
      }
      this.quotaPrompt = !parsed.ok && quotaExhausted(parsed);
      if ((parsed.ok && !parsed.mock) || this.quotaPrompt) {
        await this.refreshRelayBalance();
      }
    } catch (err) {
      this.showBanner(false, '精读没有完成。请看上面的说明后重试。');
    }
    this.busy = false;
  }

  private async openWord(sentenceId: number, tokenIndex: number, token: string): Promise<void> {
    this.tapHintVisible = false;
    this.activeSentenceId = sentenceId;
    this.activeTokenIndex = tokenIndex;
    this.lookupToken = token;
    const pending = new LookupResult();
    pending.ok = true;
    pending.word = token;
    pending.message = '正在查询…';
    this.lookup = pending;
    this.sheetOpen = true;
    try {
      this.lookup = parseLookup(await lookupWord(token, this.settings.toJson()));
    } catch (err) {
      const failed = new LookupResult();
      failed.message = '这个词暂时查不到。';
      this.lookup = failed;
    }
  }

  private async toggleVocab(): Promise<void> {
    if (!this.lookup.found || this.lookup.lemma.length === 0) {
      return;
    }
    if (this.lemmaSaved(this.lookup.lemma)) {
      await this.applyVocabPayload(await removeVocab(this.lookup.lemma));
      return;
    }
    const entry = new VocabEntry();
    entry.lemma = this.lookup.lemma;
    entry.surface = this.lookupToken;
    entry.ipa = this.lookup.ipa;
    entry.pos = this.lookup.pos;
    entry.senses = this.lookup.senses;
    entry.example = this.lookup.example;
    entry.exampleZh = this.lookup.exampleZh;
    await this.applyVocabPayload(await addVocab(vocabToJson(entry)));
  }

  private async saveCurrentSettings(): Promise<void> {
    const problem = this.customMode ? cleartextProblem(this.baseUrl) : '';
    if (problem.length > 0) {
      this.showBanner(false, problem);
      this.savedHint = false;
      return;
    }
    const next = new AppSettings();
    next.aiBaseUrl = this.baseUrl;
    next.aiApiKey = this.apiKey;
    next.aiModel = this.modelName;
    const timeout = this.parseTimeout(this.timeoutText);
    next.aiTimeout = timeout;
    next.aiMock = this.mock;
    next.dictOnlineEnabled = this.online;
    next.apiMode = this.customMode ? API_MODE_CUSTOM : API_MODE_RELAY;
    next.relayUsername = this.settings.relayUsername;
    next.relayToken = this.settings.relayToken;
    if (this.abilityContext === null) {
      this.showBanner(false, '设置还没有准备好。');
      return;
    }
    try {
      await saveSettings(this.abilityContext, next);
      this.settings = next;
      this.savedHint = true;
      this.showBanner(true, '设置已保存。');
      await this.refreshStatus();
    } catch (err) {
      this.savedHint = false;
      this.showBanner(false, '设置没有保存。密钥需要写入本机安全存储。');
    }
  }

  build() {
    Column() {
      this.TopBar()
      if (this.bootError.length > 0) {
        Text(this.bootError)
          .fontSize(14)
          .fontColor(ON_ERROR_CONTAINER)
          .width('100%')
          .padding(12)
          .backgroundColor(ERROR_CONTAINER)
      }
      if (this.bannerText.length > 0) {
        Row() {
          Text(this.bannerText)
            .fontSize(14)
            .fontColor(this.bannerForeground())
            .layoutWeight(1)
          if (this.showRechargeAction() && !this.bannerInfo) {
            Text('去充值')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.bannerForeground())
              .padding({ left: 8, right: 4, top: 8, bottom: 8 })
              .onClick(() => {
                this.currentTab = 2;
              })
          } else if (this.showSettingsAction()) {
            Text('去设置')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.bannerForeground())
              .padding({ left: 8, right: 4, top: 8, bottom: 8 })
              .onClick(() => {
                this.currentTab = 3;
              })
          }
        }
        .width('100%')
        .padding(12)
        .margin({ left: 16, right: 16, top: 8, bottom: 4 })
        .backgroundColor(this.bannerBackground())
        .borderRadius(12)
      }
      Tabs({ barPosition: BarPosition.End, index: this.currentTab }) {
        TabContent() {
          this.ReadPane()
        }.tabBar(this.TabLabel('精读', 0))
        TabContent() {
          this.VocabPane()
        }.tabBar(this.TabLabel(this.vocab.length > 0 ? `生词本 ${this.vocab.length}` : '生词本', 1))
        TabContent() {
          AccountPane({
            settings: this.settings,
            balance: this.relayBalanceState,
            busy: this.accountBusy,
            onBusy: (busy: boolean) => {
              this.accountBusy = busy;
            },
            onBalance: (balance: RelayBalance) => {
              this.relayBalanceState = balance;
            },
            onSettings: (next: AppSettings) => {
              this.persistSettings(next);
              this.quotaPrompt = false;
            },
            onBanner: (info: boolean, text: string) => {
              this.showBanner(info, text);
            }
          })
        }.tabBar(this.TabLabel('账户', 2))
        TabContent() {
          this.SettingsPane()
        }.tabBar(this.TabLabel('设置', 3))
      }
      .barMode(BarMode.Fixed)
      .barBackgroundColor(SURFACE_CONTAINER)
      .onChange((index: number) => {
        this.currentTab = index;
      })
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(BACKGROUND)
    .bindSheet($$this.sheetOpen, this.DictionarySheet(), {
      height: SheetSize.MEDIUM,
      backgroundColor: SURFACE_LOWEST,
      onDisappear: () => {
        this.sheetOpen = false;
        this.activeSentenceId = -1;
        this.activeTokenIndex = -1;
      }
    })
    .bindContentCover($$this.confirmClear, this.ClearDialog(), {
      modalTransition: ModalTransition.NONE
    })
  }

  @Builder
  TopBar() {
    Row() {
      Text(this.titleText())
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .fontColor(ON_SURFACE)
        .layoutWeight(1)
      if (this.currentTab === 1 && this.vocab.length > 0) {
        Text('清空')
          .fontSize(14)
          .fontColor(ON_SURFACE_VARIANT)
          .padding(12)
          .onClick(() => {
            this.confirmClear = true;
          })
      } else if (this.currentTab !== 1) {
        Text(this.statusLabel())
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.statusForeground())
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .backgroundColor(this.statusBackground())
          .borderRadius(8)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .constraintSize({ maxWidth: 180 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 12, top: 12, bottom: 12 })
    .backgroundColor(BACKGROUND)
  }

  @Builder
  TabLabel(title: string, index: number) {
    Column() {
      Text(title)
        .fontSize(12)
        .fontWeight(this.currentTab === index ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.currentTab === index ? ON_PRIMARY_CONTAINER : ON_SURFACE_VARIANT)
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor(this.currentTab === index ? PRIMARY_CONTAINER : SURFACE_CONTAINER)
        .borderRadius(16)
    }
    .justifyContent(FlexAlign.Center)
    .height(56)
  }

  @Builder
  ReadPane() {
    Scroll() {
      Column() {
        if (this.readingMode()) {
          this.CollapsedArticle()
        } else {
          this.ArticleCard()
          this.HowToCard()
        }
        if (this.result.paragraphs.length > 0) {
          this.DisplayChips()
          ForEach(this.result.paragraphs, (paragraph: PackedParagraph, pIndex: number) => {
            Text(`第 ${pIndex + 1} 段`)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(ON_SURFACE_VARIANT)
              .width('100%')
              .margin({ top: pIndex === 0 ? 4 : 18, bottom: 8 })
            ForEach(paragraph.sentences, (sentence: PackedSentence, sIndex: number) => {
              this.SentenceBlock(sentence)
              if (sIndex !== paragraph.sentences.length - 1) {
                Divider().color(DIVIDER).margin({ top: 12, bottom: 12 })
              }
            }, (sentence: PackedSentence) => `${sentence.id}`)
          }, (paragraph: PackedParagraph, pIndex: number) => `p-${pIndex}-${paragraph.sentences.length}`)
        } else if (!this.readingMode()) {
          Text('还没有精读结果。贴上文章，或先载入示例，然后点「开始精读」。')
            .fontSize(14)
            .fontColor(INK_FAINT)
            .width('100%')
            .margin({ top: 16 })
        }
        if (!this.readingMode()) {
          Text('文章只会发给你在设置里填写的模型。词义和生词本留在这台设备上。作者：郑皓天。')
            .fontSize(12)
            .fontColor(ON_SURFACE_VARIANT)
            .width('100%')
            .margin({ top: 16 })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .align(Alignment.TopStart)
  }

  @Builder
  CollapsedArticle() {
    Row() {
      Column() {
        Text(`共 ${this.result.sentenceCount} 句 · ${this.result.paragraphs.length} 段`)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(ON_SURFACE)
        Text(this.article.replace(/\n/g, ' ').trim())
          .fontSize(12)
          .fontColor(ON_SURFACE_VARIANT)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ top: 2 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Text('编辑文章')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(ON_PRIMARY_CONTAINER)
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .backgroundColor(PRIMARY_CONTAINER)
        .borderRadius(20)
        .onClick(() => {
          this.editing = true;
        })
    }
    .width('100%')
    .padding(12)
    .margin({ top: 8, bottom: 8 })
    .backgroundColor(SURFACE_CONTAINER)
    .borderRadius(16)
  }

  @Builder
  ArticleCard() {
    Column() {
      Row() {
        Text('英语文章')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(ON_SURFACE)
        Blank()
        Text('段落之间空一行')
          .fontSize(12)
          .fontColor(INK_FAINT)
      }
      .width('100%')
      TextArea({
        text: this.article,
        placeholder: '把英语文章贴在这里。段落之间空一行。也可以先载入示例。'
      })
        .width('100%')
        .height(180)
        .margin({ top: 8 })
        .fontSize(16)
        .fontFamily('serif')
        .fontColor(ON_SURFACE)
        .placeholderColor(INK_FAINT)
        .backgroundColor(SURFACE_LOWEST)
        .onChange((value: string) => {
          this.article = value;
        })
      Row() {
        Button(this.busy ? '正在精读…' : '开始精读')
          .enabled(!this.busy)
          .backgroundColor(PRIMARY)
          .fontColor(ON_PRIMARY)
          .height(40)
          .onClick(() => {
            this.startRead();
          })
        Button('载入示例')
          .enabled(!this.busy)
          .backgroundColor(SURFACE_LOWEST)
          .fontColor(PRIMARY)
          .border({ width: 1, color: PRIMARY })
          .height(40)
          .margin({ left: 8 })
          .onClick(async () => {
            this.article = await sampleArticle();
            this.hasResult = false;
            this.result = new CloseReadResult();
            this.editing = true;
            this.showBanner(true, '已载入示例。点「开始精读」即可。');
          })
        Blank()
        Text('清空')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(PRIMARY)
          .padding(8)
          .onClick(() => {
            if (this.busy) {
              return;
            }
            this.article = '';
            this.hasResult = false;
            this.result = new CloseReadResult();
            this.editing = true;
            this.bannerText = '';
            this.activeSentenceId = -1;
            this.activeTokenIndex = -1;
          })
      }
      .width('100%')
      .margin({ top: 12 })
      if (this.hasResult && this.result.ok && this.editing) {
        Text('返回阅读')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(PRIMARY)
          .margin({ top: 8 })
          .onClick(() => {
            this.editing = false;
          })
      }
    }
    .width('100%')
    .padding(16)
    .margin({ top: 8 })
    .backgroundColor(SURFACE_LOWEST)
    .border({ width: 1, color: DIVIDER })
    .borderRadius(16)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  HowToCard() {
    Column() {
      Text('怎么用')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(ON_SURFACE)
      Text('1. 打开「账户」，用兑换码开户或登录。也可以在设置里填写自己的接口。')
        .fontSize(14)
        .fontColor(ON_SURFACE_VARIANT)
        .margin({ top: 8 })
      Text('2. 贴上英语文章，或先载入示例。')
        .fontSize(14)
        .fontColor(ON_SURFACE_VARIANT)
        .margin({ top: 8 })
      Text('3. 点「开始精读」，按句查看译文和结构说明。')
        .fontSize(14)
        .fontColor(ON_SURFACE_VARIANT)
        .margin({ top: 8 })
      Text('4. 轻点单词查意思，需要时收进生词本。')
        .fontSize(14)
        .fontColor(ON_SURFACE_VARIANT)
        .margin({ top: 8 })
    }
    .width('100%')
    .padding(16)
    .margin({ top: 16 })
    .backgroundColor(SURFACE_LOWEST)
    .border({ width: 1, color: DIVIDER })
    .borderRadius(16)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  DisplayChips() {
    Row() {
      Text('原文')
        .fontSize(12)
        .fontColor(ON_SURFACE_VARIANT)
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor(SURFACE_CONTAINER)
        .borderRadius(16)
      Text('译文')
        .fontSize(12)
        .fontColor(this.showTranslation ? ON_PRIMARY_CONTAINER : ON_SURFACE_VARIANT)
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor(this.showTranslation ? PRIMARY_CONTAINER : Color.Transparent)
        .borderRadius(16)
        .margin({ left: 8 })
        .onClick(() => {
          this.showTranslation = !this.showTranslation;
        })
      Text('结构说明')
        .fontSize(12)
        .fontColor(this.showNote ? ON_PRIMARY_CONTAINER : ON_SURFACE_VARIANT)
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .backgroundColor(this.showNote ? PRIMARY_CONTAINER : Color.Transparent)
        .borderRadius(16)
        .margin({ left: 8 })
        .onClick(() => {
          this.showNote = !this.showNote;
        })
      if (this.tapHintVisible && this.readingMode()) {
        Text('轻点单词查词')
          .fontSize(12)
          .fontColor(INK_FAINT)
          .margin({ left: 8 })
      }
    }
    .width('100%')
    .margin({ top: 12, bottom: 8 })
  }

  @Builder
  SentenceBlock(sentence: PackedSentence) {
    Row() {
      Text(`${sentence.id + 1}`)
        .fontSize(12)
        .fontColor(INK_FAINT)
        .width(24)
        .margin({ top: 6 })
      Column() {
        Text() {
          ForEach(sentence.tokens, (token: TokenSpan, index: number) => {
            if (token.word) {
              Span(token.text)
                .fontSize(18)
                .fontFamily('serif')
                .fontColor(this.activeSentenceId === sentence.id && this.activeTokenIndex === index ? ON_PRIMARY : ON_SURFACE)
                .backgroundColor(this.activeSentenceId === sentence.id && this.activeTokenIndex === index ? PRIMARY : Color.Transparent)
                .decoration({
                  type: this.wordSaved(token.text) ? TextDecorationType.Underline : TextDecorationType.None,
                  color: SAVED_WORD
                })
                .onClick(() => {
                  this.openWord(sentence.id, index, token.text);
                })
            } else {
              Span(token.text)
                .fontSize(18)
                .fontFamily('serif')
                .fontColor(ON_SURFACE)
            }
          }, (token: TokenSpan, index: number) => `${sentence.id}-${index}-${token.text}`)
        }
        .width('100%')
        .lineHeight(30)
        if (this.showTranslation) {
          Text(sentence.translation.length > 0 ? sentence.translation : '译文未生成')
            .fontSize(15)
            .fontColor(sentence.translation.length > 0 ? INK_TRANSLATION : INK_FAINT)
            .width('100%')
            .margin({ top: 6 })
        }
        if (this.showNote && sentence.note.length > 0) {
          Row() {
            Column()
              .width(3)
              .height('100%')
              .backgroundColor(NOTE_ACCENT)
            Column() {
              Text('结构')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(ON_SURFACE_VARIANT)
              Text(sentence.note)
                .fontSize(13)
                .fontColor(ON_SURFACE_VARIANT)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .padding({ left: 10, right: 10, top: 8, bottom: 8 })
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .margin({ top: 8 })
          .backgroundColor(SURFACE_CONTAINER)
          .borderRadius(8)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  VocabPane() {
    Scroll() {
      Column() {
        Text('生词本保存在这台设备上。清除应用数据后会消失。')
          .fontSize(14)
          .fontColor(ON_SURFACE_VARIANT)
          .width('100%')
        if (this.vocabWarning.length > 0) {
          Text(this.vocabWarning)
            .fontSize(14)
            .fontColor(ON_ERROR_CONTAINER)
            .width('100%')
            .padding(12)
            .margin({ top: 12 })
            .backgroundColor(ERROR_CONTAINER)
            .borderRadius(12)
        }
        if (this.vocab.length === 0) {
          Column() {
            Text('还没有生词')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(ON_SURFACE)
              .margin({ top: 48 })
            Text('读文章时点开单词，再点「加入生词本」，收进来的词会出现在这里。')
              .fontSize(14)
              .fontColor(ON_SURFACE_VARIANT)
              .textAlign(TextAlign.Center)
              .margin({ top: 8, left: 24, right: 24 })
            Text('去精读')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(ON_PRIMARY_CONTAINER)
              .padding({ left: 16, right: 16, top: 8, bottom: 8 })
              .margin({ top: 16 })
              .backgroundColor(PRIMARY_CONTAINER)
              .borderRadius(20)
              .onClick(() => {
                this.currentTab = 0;
              })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        } else {
          ForEach(this.vocab, (entry: VocabEntry) => {
            this.VocabCard(entry)
          }, (entry: VocabEntry) => entry.lemma)
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }

  @Builder
  VocabCard(entry: VocabEntry) {
    Row() {
      Column() {
        Row() {
          Text(entry.surface.length > 0 ? entry.surface : entry.lemma)
            .fontSize(22)
            .fontFamily('serif')
            .fontWeight(FontWeight.Medium)
            .fontColor(ON_SURFACE)
          if (entry.ipa.length > 0) {
            Text(entry.ipa)
              .fontSize(14)
              .fontColor(ON_SURFACE_VARIANT)
              .margin({ left: 8 })
          }
          if (entry.pos.length > 0) {
            Text(entry.pos)
              .fontSize(12)
              .fontColor(ON_PRIMARY_CONTAINER)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .margin({ left: 8 })
              .backgroundColor(PRIMARY_CONTAINER)
              .borderRadius(8)
          }
        }
        .width('100%')
        if (entry.lemma.length > 0 && entry.surface.length > 0 && !sameWord(entry.surface, entry.lemma)) {
          Text(`原形 ${entry.lemma}`)
            .fontSize(12)
            .fontColor(ON_SURFACE_VARIANT)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .margin({ top: 8 })
            .backgroundColor(SURFACE_CONTAINER)
            .borderRadius(13)
        }
        if (entry.senses.length > 0) {
          Text(entry.senses.join('；'))
            .fontSize(14)
            .fontColor(ON_SURFACE)
            .margin({ top: 8 })
        }
        if (entry.example.length > 0) {
          Text(entry.example)
            .fontSize(12)
            .fontFamily('serif')
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 6 })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      Text('移出')
        .fontSize(14)
        .fontColor(ON_SURFACE_VARIANT)
        .padding(12)
        .onClick(async () => {
          await this.applyVocabPayload(await removeVocab(entry.lemma));
        })
    }
    .width('100%')
    .padding(16)
    .margin({ top: 12 })
    .backgroundColor(SURFACE_LOWEST)
    .border({ width: 1, color: DIVIDER })
    .borderRadius(16)
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  SettingsPane() {
    Scroll() {
      Column() {
        Column() {
          Text('账户与充值')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(ON_SURFACE)
          Text(this.settings.usingRelay()
            ? (this.settings.relayUsername.length > 0 ? `当前使用内置账户：${this.settings.relayUsername}` : '当前使用内置账户。还没有登录时，请先兑换充值卡。')
            : '当前使用自定义 API。日常使用可以改回内置账户。')
            .fontSize(14)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 8 })
          Button('打开账户与充值')
            .width('100%')
            .height(44)
            .margin({ top: 12 })
            .backgroundColor(PRIMARY)
            .fontColor(ON_PRIMARY)
            .onClick(() => {
              this.currentTab = 2;
            })
        }
        .width('100%')
        .padding(16)
        .margin({ top: 8 })
        .backgroundColor(SURFACE_LOWEST)
        .border({ width: 1, color: DIVIDER })
        .borderRadius(16)
        .alignItems(HorizontalAlign.Start)

        Column() {
          Text('高级：自定义 API')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(ON_SURFACE)
          Row() {
            Column() {
              Text('使用自己的接口')
                .fontSize(16)
                .fontColor(ON_SURFACE)
              Text('打开后使用下面的地址、密钥和模型名。关掉则回到内置账户。')
                .fontSize(12)
                .fontColor(ON_SURFACE_VARIANT)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .padding({ right: 12 })
            Toggle({ type: ToggleType.Switch, isOn: this.customMode })
              .selectedColor(PRIMARY)
              .onChange((isOn: boolean) => {
                this.customMode = isOn;
              })
          }
          .width('100%')
          .margin({ top: 12 })
          Text('接口地址')
            .fontSize(12)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 12 })
          TextInput({ text: this.baseUrl, placeholder: 'https://api.openai.com/v1' })
            .width('100%')
            .height(44)
            .margin({ top: 6 })
            .fontColor(ON_SURFACE)
            .placeholderColor(INK_FAINT)
            .backgroundColor(BACKGROUND)
            .border({ width: 1, color: OUTLINE })
            .borderRadius(8)
            .onChange((value: string) => {
              this.baseUrl = value;
            })
          Text('API 密钥')
            .fontSize(12)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 12 })
          TextInput({ text: this.apiKey, placeholder: '' })
            .width('100%')
            .height(44)
            .margin({ top: 6 })
            .type(this.keyVisible ? InputType.Normal : InputType.Password)
            .fontColor(ON_SURFACE)
            .placeholderColor(INK_FAINT)
            .backgroundColor(BACKGROUND)
            .border({ width: 1, color: OUTLINE })
            .borderRadius(8)
            .onChange((value: string) => {
              this.apiKey = value;
            })
          Text(this.keyVisible ? '隐藏密钥' : '显示密钥')
            .fontSize(12)
            .fontColor(PRIMARY)
            .margin({ top: 6 })
            .onClick(() => {
              this.keyVisible = !this.keyVisible;
            })
          Text('模型名')
            .fontSize(12)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 12 })
          TextInput({ text: this.modelName, placeholder: 'gpt-4o-mini' })
            .width('100%')
            .height(44)
            .margin({ top: 6 })
            .fontColor(ON_SURFACE)
            .placeholderColor(INK_FAINT)
            .backgroundColor(BACKGROUND)
            .border({ width: 1, color: OUTLINE })
            .borderRadius(8)
            .onChange((value: string) => {
              this.modelName = value;
            })
          Text('等待秒数')
            .fontSize(12)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 12 })
          TextInput({ text: this.timeoutText, placeholder: '90' })
            .width('100%')
            .height(44)
            .margin({ top: 6 })
            .type(InputType.Number)
            .fontColor(ON_SURFACE)
            .placeholderColor(INK_FAINT)
            .backgroundColor(BACKGROUND)
            .border({ width: 1, color: OUTLINE })
            .borderRadius(8)
            .onChange((value: string) => {
              this.timeoutText = value.replace(/[^0-9]/g, '').substring(0, 3);
            })
          Text('模型使用 OpenAI 兼容接口。密钥加密保存在这台设备上，不会写进安装包。')
            .fontSize(12)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 12 })
        }
        .width('100%')
        .padding(16)
        .margin({ top: 8 })
        .backgroundColor(SURFACE_LOWEST)
        .border({ width: 1, color: DIVIDER })
        .borderRadius(16)
        .alignItems(HorizontalAlign.Start)

        Column() {
          Text('本地与词典选项')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(ON_SURFACE)
          Row() {
            Column() {
              Text('本地演练（不调用模型）')
                .fontSize(16)
                .fontColor(ON_SURFACE)
              Text('打开后不请求模型，只显示带「演练」字样的占位译文。')
                .fontSize(12)
                .fontColor(ON_SURFACE_VARIANT)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .padding({ right: 12 })
            Toggle({ type: ToggleType.Switch, isOn: this.mock })
              .selectedColor(PRIMARY)
              .onChange((isOn: boolean) => {
                this.mock = isOn;
              })
          }
          .width('100%')
          .margin({ top: 12 })
          Row() {
            Column() {
              Text('本地没有的词再查在线词典')
                .fontSize(16)
                .fontColor(ON_SURFACE)
              Text('本地词库没有的词，再向在线词典查询。')
                .fontSize(12)
                .fontColor(ON_SURFACE_VARIANT)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .padding({ right: 12 })
            Toggle({ type: ToggleType.Switch, isOn: this.online })
              .selectedColor(PRIMARY)
              .onChange((isOn: boolean) => {
                this.online = isOn;
              })
          }
          .width('100%')
          .margin({ top: 12 })
        }
        .width('100%')
        .padding(16)
        .margin({ top: 12 })
        .backgroundColor(SURFACE_LOWEST)
        .border({ width: 1, color: DIVIDER })
        .borderRadius(16)
        .alignItems(HorizontalAlign.Start)

        Button('保存设置')
          .width('100%')
          .height(44)
          .margin({ top: 16 })
          .backgroundColor(PRIMARY)
          .fontColor(ON_PRIMARY)
          .onClick(() => {
            this.saveCurrentSettings();
          })
        if (this.savedHint) {
          Text('设置已保存。')
            .fontSize(14)
            .fontColor(PRIMARY)
            .margin({ top: 8 })
        }
        Text('公网接口请用 https://。明文 HTTP 只允许本机或局域网，例如 http://127.0.0.1:11434/v1 或 http://192.168.1.8:11434/v1，密钥可填 ollama。设备上的 127.0.0.1 是设备自己。不要把密钥发到公网 HTTP。')
          .fontSize(12)
          .fontColor(ON_SURFACE_VARIANT)
          .margin({ top: 12 })
        Text('没有配置模型时，分句和查词仍然可用。开始精读时会说明需要先填写接口。')
          .fontSize(12)
          .fontColor(INK_FAINT)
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
  DictionarySheet() {
    Column() {
      Row() {
        Text(this.lookupToken)
          .fontSize(32)
          .fontFamily('serif')
          .fontWeight(FontWeight.Medium)
          .fontColor(ON_SURFACE)
          .layoutWeight(1)
        Text('关闭')
          .fontSize(14)
          .fontColor(ON_SURFACE_VARIANT)
          .padding(8)
          .onClick(() => {
            this.sheetOpen = false;
          })
      }
      .width('100%')
      if (this.lookup.lemma.length > 0 && !sameWord(this.lookupToken, this.lookup.lemma)) {
        Text(`原形 ${this.lookup.lemma}`)
          .fontSize(12)
          .fontColor(ON_SURFACE_VARIANT)
          .margin({ top: 4 })
      }
      if (!this.lookup.ok) {
        Text(this.lookup.message.length > 0 ? this.lookup.message : '这个词暂时查不到。')
          .fontSize(14)
          .fontColor(ON_SURFACE_VARIANT)
          .margin({ top: 8 })
      } else if (this.lookup.message === '正在查询…' && this.lookup.ipa.length === 0 && this.lookup.senses.length === 0) {
        Text('正在查询…')
          .fontSize(14)
          .fontColor(ON_SURFACE_VARIANT)
          .margin({ top: 8 })
      } else {
        Row() {
          if (this.lookup.ipa.length > 0) {
            Text(this.lookup.ipa)
              .fontSize(17)
              .fontFamily('serif')
              .fontColor(ON_SURFACE)
          }
          if (this.lookup.pos.length > 0) {
            Text(this.lookup.pos)
              .fontSize(12)
              .fontColor(ON_PRIMARY_CONTAINER)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .margin({ left: 8 })
              .backgroundColor(PRIMARY_CONTAINER)
              .borderRadius(8)
          }
        }
        .margin({ top: 8 })
        ForEach(this.lookup.senses, (sense: string, index: number) => {
          Text(`${index + 1}. ${sense}`)
            .fontSize(16)
            .fontColor(ON_SURFACE)
            .width('100%')
            .margin({ top: 6 })
        }, (sense: string, index: number) => `${index}-${sense}`)
        if (this.lookup.example.length > 0 || this.lookup.exampleZh.length > 0) {
          Column() {
            Text('例句')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(ON_SURFACE_VARIANT)
            if (this.lookup.example.length > 0) {
              Text(this.lookup.example)
                .fontSize(16)
                .fontFamily('serif')
                .margin({ top: 6 })
            }
            if (this.lookup.exampleZh.length > 0) {
              Text(this.lookup.exampleZh)
                .fontSize(14)
                .fontColor(ON_SURFACE_VARIANT)
                .margin({ top: 4 })
            }
          }
          .width('100%')
          .padding(12)
          .margin({ top: 12 })
          .backgroundColor(SURFACE_CONTAINER)
          .borderRadius(12)
          .alignItems(HorizontalAlign.Start)
        }
        if (this.lookup.message.length > 0) {
          Text(this.lookup.message)
            .fontSize(14)
            .fontColor(ON_SURFACE_VARIANT)
            .margin({ top: 8 })
        }
        if (this.lookup.source === 'local' || this.lookup.source === 'online') {
          Text(this.lookup.source === 'online' ? '来源：在线词典' : '来源：本地词库')
            .fontSize(12)
            .fontColor(INK_FAINT)
            .margin({ top: 8 })
        }
        if (!this.lookup.found || this.lookup.lemma.length === 0) {
          Button('未收录，不能加入')
            .enabled(false)
            .width('100%')
            .margin({ top: 16, bottom: 12 })
        } else if (this.lemmaSaved(this.lookup.lemma)) {
          Button('移出生词本')
            .width('100%')
            .margin({ top: 16, bottom: 12 })
            .backgroundColor(PRIMARY_CONTAINER)
            .fontColor(ON_PRIMARY_CONTAINER)
            .onClick(() => {
              this.toggleVocab();
            })
        } else {
          Button('加入生词本')
            .width('100%')
            .margin({ top: 16, bottom: 12 })
            .backgroundColor(PRIMARY)
            .fontColor(ON_PRIMARY)
            .onClick(() => {
              this.toggleVocab();
            })
        }
      }
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 8, bottom: 16 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  ClearDialog() {
    Column() {
      Column() {
        Text('清空生词本')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(ON_SURFACE)
        Text('确定清空生词本？这些词只存在这台设备里。')
          .fontSize(14)
          .fontColor(ON_SURFACE_VARIANT)
          .margin({ top: 8 })
        Row() {
          Text('取消')
            .fontSize(14)
            .fontColor(PRIMARY)
            .padding(12)
            .onClick(() => {
              this.confirmClear = false;
            })
          Text('清空')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(PRIMARY)
            .padding(12)
            .onClick(async () => {
              await this.applyVocabPayload(await clearVocab());
              this.confirmClear = false;
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .margin({ top: 8 })
      }
      .width('86%')
      .padding(20)
      .backgroundColor(SURFACE_LOWEST)
      .borderRadius(16)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#521E1B18')
  }
}
