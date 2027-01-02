export class TokenSpan {
  text: string = '';
  word: boolean = false;
}

export class PackedSentence {
  id: number = 0;
  text: string = '';
  translation: string = '';
  note: string = '';
  tokens: TokenSpan[] = [];
}

export class PackedParagraph {
  sentences: PackedSentence[] = [];
}

export class CloseReadResult {
  ok: boolean = false;
  message: string = '';
  mock: boolean = false;
  sentenceCount: number = 0;
  paragraphs: PackedParagraph[] = [];
  errorCode: string = '';
}

export const RELAY_BASE_URL: string = 'https://reading.24strokestudent.tech/reading/v1';
export const LEGACY_RELAY_BASE_URL: string = 'https://47-111-75-60.sslip.io/reading/v1';
export const RELAY_MODEL: string = 'qwen3.7-flash';
export const RELAY_REDEEM_PAGE: string = 'https://reading.24strokestudent.tech/reading/redeem';

export function migrateLegacyRelayBaseUrl(raw: string): string {
  const trimmed = raw.trim();
  let withoutSlash = trimmed;
  while (withoutSlash.endsWith('/')) {
    withoutSlash = withoutSlash.substring(0, withoutSlash.length - 1);
  }
  return withoutSlash === LEGACY_RELAY_BASE_URL ? RELAY_BASE_URL : trimmed;
}
export const API_MODE_RELAY: string = 'relay';
export const API_MODE_CUSTOM: string = 'custom';

export class RelayBalance {
  ok: boolean = false;
  username: string = '';
  remainingCredits: number = 0;
  usedCredits: number = 0;
  totalCredits: number = 0;
  enabled: boolean = true;
  message: string = '';
  errorCode: string = '';
}

export class RelayRedeem {
  ok: boolean = false;
  message: string = '';
  remainingCredits: number = 0;
  token: string = '';
  errorCode: string = '';
}

export class LookupResult {
  ok: boolean = false;
  word: string = '';
  lemma: string = '';
  found: boolean = false;
  ipa: string = '';
  pos: string = '';
  senses: string[] = [];
  example: string = '';
  exampleZh: string = '';
  source: string = '';
  message: string = '';
}

export class VocabEntry {
  lemma: string = '';
  surface: string = '';
  ipa: string = '';
  pos: string = '';
  senses: string[] = [];
  example: string = '';
  exampleZh: string = '';
}

export class VocabLoad {
  entries: VocabEntry[] = [];
  warning: string = '';
  corrupt: boolean = false;
}

export class AppSettings {
  aiBaseUrl: string = '';
  aiApiKey: string = '';
  aiModel: string = '';
  aiTimeout: number = 90;
  aiMock: boolean = false;
  dictOnlineEnabled: boolean = false;
  apiMode: string = API_MODE_RELAY;
  relayUsername: string = '';
  relayToken: string = '';

  usingRelay(): boolean {
    return this.apiMode !== API_MODE_CUSTOM;
  }

  toJson(): string {
    return JSON.stringify({
      ai_base_url: this.usingRelay() ? RELAY_BASE_URL : migrateLegacyRelayBaseUrl(this.aiBaseUrl),
      ai_api_key: this.usingRelay() ? this.relayToken : this.aiApiKey,
      ai_model: this.usingRelay() ? RELAY_MODEL : this.aiModel,
      ai_timeout: this.aiTimeout,
      ai_mock: this.aiMock,
      dict_online_enabled: this.dictOnlineEnabled
    });
  }
}

export class Readiness {
  aiReady: boolean = false;
  aiMock: boolean = false;
  model: string = '';
  message: string = '';
}

interface TokenJson {
  text?: string;
  word?: boolean;
}

interface SentenceJson {
  id?: number;
  text?: string;
  translation?: string;
  note?: string;
  tokens?: TokenJson[];
}

interface ParagraphJson {
  sentences?: SentenceJson[];
}

interface CloseReadJson {
  ok?: boolean;
  message?: string;
  mock?: boolean;
  sentence_count?: number;
  paragraphs?: ParagraphJson[];
  error_code?: string;
}

interface RelayBalanceJson {
  ok?: boolean;
  username?: string;
  remaining_credits?: number;
  used_credits?: number;
  total_credits?: number;
  enabled?: boolean;
  message?: string;
  error_code?: string;
}

interface RelayRedeemJson {
  ok?: boolean;
  message?: string;
  remaining_credits?: number;
  token?: string;
  error_code?: string;
}

interface LookupJson {
  ok?: boolean;
  word?: string;
  lemma?: string;
  found?: boolean;
  ipa?: string;
  pos?: string;
  senses?: string[];
  example?: string;
  example_zh?: string;
  source?: string;
  message?: string;
}

interface VocabJson {
  lemma?: string;
  surface?: string;
  ipa?: string;
  pos?: string;
  senses?: string[];
  example?: string;
  exampleZh?: string;
  example_zh?: string;
}

interface VocabStateJson {
  ok?: boolean;
  message?: string;
  warning?: string;
  corrupt?: boolean;
  entries?: VocabJson[];
}

interface ReadinessJson {
  ai_ready?: boolean;
  ai_mock?: boolean;
  model?: string;
  message?: string;
}

interface InitJson {
  ok?: boolean;
}

function textOrEmpty(value: string | undefined): string {
  return value === undefined ? '' : value;
}

function flagOrFalse(value: boolean | undefined): boolean {
  return value === true;
}

function numberOrZero(value: number | undefined): number {
  return value === undefined ? 0 : value;
}

function stringList(value: string[] | undefined): string[] {
  if (value === undefined) {
    return [];
  }
  const items: string[] = [];
  for (let i = 0; i < value.length; i++) {
    if (value[i].length > 0) {
      items.push(value[i]);
    }
  }
  return items;
}

export function parseCloseRead(raw: string): CloseReadResult {
  const result = new CloseReadResult();
  try {
    const root: CloseReadJson = JSON.parse(raw) as CloseReadJson;
    result.ok = flagOrFalse(root.ok);
    result.message = textOrEmpty(root.message);
    result.mock = flagOrFalse(root.mock);
    result.sentenceCount = numberOrZero(root.sentence_count);
    result.errorCode = textOrEmpty(root.error_code);
    const paragraphs = root.paragraphs;
    if (paragraphs === undefined) {
      return result;
    }
    for (let i = 0; i < paragraphs.length; i++) {
      const paragraph = new PackedParagraph();
      const sentences = paragraphs[i].sentences;
      if (sentences !== undefined) {
        for (let j = 0; j < sentences.length; j++) {
          const source = sentences[j];
          const sentence = new PackedSentence();
          sentence.id = numberOrZero(source.id);
          sentence.text = textOrEmpty(source.text);
          sentence.translation = textOrEmpty(source.translation);
          sentence.note = textOrEmpty(source.note);
          const tokens = source.tokens;
          if (tokens !== undefined) {
            for (let k = 0; k < tokens.length; k++) {
              const token = new TokenSpan();
              token.text = textOrEmpty(tokens[k].text);
              token.word = flagOrFalse(tokens[k].word);
              sentence.tokens.push(token);
            }
          }
          paragraph.sentences.push(sentence);
        }
      }
      result.paragraphs.push(paragraph);
    }
  } catch (err) {
    result.ok = false;
    result.message = '精读结果读不出来。';
  }
  return result;
}

export function quotaExhausted(result: CloseReadResult): boolean {
  return result.errorCode === 'quota_exhausted' || result.message.indexOf('剩余次数不足') >= 0;
}

export function parseRelayBalance(raw: string): RelayBalance {
  const result = new RelayBalance();
  try {
    const root: RelayBalanceJson = JSON.parse(raw) as RelayBalanceJson;
    result.ok = flagOrFalse(root.ok);
    result.username = textOrEmpty(root.username);
    result.remainingCredits = numberOrZero(root.remaining_credits);
    result.usedCredits = numberOrZero(root.used_credits);
    result.totalCredits = numberOrZero(root.total_credits);
    result.enabled = root.enabled === undefined ? true : root.enabled === true;
    result.message = textOrEmpty(root.message);
    result.errorCode = textOrEmpty(root.error_code);
  } catch (err) {
    result.message = '余额结果读不出来。';
  }
  return result;
}

export function parseRelayRedeem(raw: string): RelayRedeem {
  const result = new RelayRedeem();
  try {
    const root: RelayRedeemJson = JSON.parse(raw) as RelayRedeemJson;
    result.ok = flagOrFalse(root.ok);
    result.message = textOrEmpty(root.message);
    result.remainingCredits = numberOrZero(root.remaining_credits);
    result.token = textOrEmpty(root.token);
    result.errorCode = textOrEmpty(root.error_code);
  } catch (err) {
    result.message = '兑换结果读不出来。';
  }
  return result;
}

export function parseLookup(raw: string): LookupResult {
  const result = new LookupResult();
  try {
    const root: LookupJson = JSON.parse(raw) as LookupJson;
    result.ok = flagOrFalse(root.ok);
    result.word = textOrEmpty(root.word);
    result.lemma = textOrEmpty(root.lemma);
    result.found = flagOrFalse(root.found);
    result.ipa = textOrEmpty(root.ipa);
    result.pos = textOrEmpty(root.pos);
    result.senses = stringList(root.senses);
    result.example = textOrEmpty(root.example);
    result.exampleZh = textOrEmpty(root.example_zh);
    result.source = textOrEmpty(root.source);
    result.message = textOrEmpty(root.message);
  } catch (err) {
    result.message = '查词结果读不出来。';
  }
  return result;
}

function parseVocabEntry(source: VocabJson): VocabEntry | null {
  const lemma = textOrEmpty(source.lemma);
  if (lemma.length === 0) {
    return null;
  }
  const entry = new VocabEntry();
  entry.lemma = lemma;
  entry.surface = textOrEmpty(source.surface);
  entry.ipa = textOrEmpty(source.ipa);
  entry.pos = textOrEmpty(source.pos);
  entry.senses = stringList(source.senses);
  entry.example = textOrEmpty(source.example);
  const exampleZh = textOrEmpty(source.exampleZh);
  entry.exampleZh = exampleZh.length > 0 ? exampleZh : textOrEmpty(source.example_zh);
  return entry;
}

export function parseVocabState(raw: string): VocabLoad {
  const load = new VocabLoad();
  try {
    const parsed: VocabStateJson | VocabJson[] = JSON.parse(raw) as VocabStateJson | VocabJson[];
    if (Array.isArray(parsed)) {
      const items = parsed as VocabJson[];
      for (let i = 0; i < items.length; i++) {
        const entry = parseVocabEntry(items[i]);
        if (entry !== null) {
          load.entries.push(entry);
        }
      }
      return load;
    }
    const root = parsed as VocabStateJson;
    if (root.ok === false) {
      load.warning = textOrEmpty(root.message);
      return load;
    }
    load.warning = textOrEmpty(root.warning);
    load.corrupt = flagOrFalse(root.corrupt);
    const entries = root.entries;
    if (entries !== undefined) {
      for (let i = 0; i < entries.length; i++) {
        const entry = parseVocabEntry(entries[i]);
        if (entry !== null) {
          load.entries.push(entry);
        }
      }
    }
  } catch (err) {
    load.warning = '生词本读不出来。';
  }
  return load;
}

export function parseReadiness(raw: string): Readiness {
  const readiness = new Readiness();
  try {
    const root: ReadinessJson = JSON.parse(raw) as ReadinessJson;
    readiness.aiReady = flagOrFalse(root.ai_ready);
    readiness.aiMock = flagOrFalse(root.ai_mock);
    readiness.model = textOrEmpty(root.model);
    readiness.message = textOrEmpty(root.message);
  } catch (err) {
    readiness.message = '模型状态读不出来。';
  }
  return readiness;
}

export function vocabToJson(entry: VocabEntry): string {
  return JSON.stringify({
    lemma: entry.lemma,
    surface: entry.surface,
    ipa: entry.ipa,
    pos: entry.pos,
    senses: entry.senses,
    example: entry.example,
    exampleZh: entry.exampleZh
  });
}

function trimDots(value: string): string {
  let start = 0;
  let end = value.length;
  while (start < end && value.charAt(start) === '.') {
    start += 1;
  }
  while (end > start && value.charAt(end - 1) === '.') {
    end -= 1;
  }
  return value.substring(start, end);
}

export function sameWord(token: string, lemma: string): boolean {
  const normalized = trimDots(token.toLowerCase().replace('’', '\'').replace('‘', '\'').trim());
  return normalized === lemma.toLowerCase();
}

export function tokenMatchesVocab(token: string, entry: VocabEntry): boolean {
  return sameWord(token, entry.surface) || sameWord(token, entry.lemma);
}

export function cleartextProblem(url: string): string {
  const trimmed = url.trim();
  if (trimmed.length === 0) {
    return '';
  }
  const lower = trimmed.toLowerCase();
  if (!lower.startsWith('http://')) {
    return '';
  }
  const authority = trimmed.substring(trimmed.indexOf('://') + 3).split('/')[0].split('?')[0];
  let host = authority;
  if (authority.startsWith('[')) {
    host = authority.substring(1).split(']')[0];
  } else {
    host = authority.split(':')[0];
  }
  if (isLocalOrLanHost(host)) {
    return '';
  }
  return '明文 HTTP 只允许本机或局域网地址。公网接口请使用 https://，避免把密钥发到明文连接。';
}

function parseHostOctet(part: string): number {
  if (part.length === 0) {
    return -1;
  }
  let value = 0;
  for (let i = 0; i < part.length; i++) {
    const code = part.charCodeAt(i);
    if (code < 48 || code > 57) {
      return -1;
    }
    value = value * 10 + (code - 48);
  }
  if (value > 255 || `${value}` !== part) {
    return -1;
  }
  return value;
}

function isLocalOrLanHost(host: string): boolean {
  const value = host.toLowerCase().replace('[', '').replace(']', '');
  if (value === 'localhost' || value.endsWith('.localhost') || value.endsWith('.local')) {
    return true;
  }
  const parts = value.split('.');
  if (parts.length === 4) {
    const nums: number[] = [];
    for (let i = 0; i < parts.length; i++) {
      const n = parseHostOctet(parts[i]);
      if (n < 0) {
        return false;
      }
      nums.push(n);
    }
    return nums[0] === 10 || nums[0] === 127 ||
      (nums[0] === 192 && nums[1] === 168) ||
      (nums[0] === 172 && nums[1] >= 16 && nums[1] <= 31) ||
      (nums[0] === 169 && nums[1] === 254);
  }
  if (value === '::1') {
    return true;
  }
  const first = value.split(':')[0];
  return first.startsWith('fc') || first.startsWith('fd') || value.startsWith('fe80:');
}

export function payloadFailed(raw: string): string {
  try {
    const parsed: VocabStateJson | VocabJson[] = JSON.parse(raw) as VocabStateJson | VocabJson[];
    if (Array.isArray(parsed)) {
      return '';
    }
    const root = parsed as VocabStateJson;
    if (root.ok === false) {
      const message = textOrEmpty(root.message);
      return message.length > 0 ? message : '生词本没有更新。';
    }
  } catch (err) {
    return '';
  }
  return '';
}

export function initSucceeded(raw: string): boolean {
  try {
    const root: InitJson = JSON.parse(raw) as InitJson;
    return root.ok === true;
  } catch (err) {
    return false;
  }
}
