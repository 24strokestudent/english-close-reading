import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { AppSettings } from './Types';

const STORE_NAME = 'close-reading-settings';
const KEY_ALIAS = 'close_reading_ai_api_key';
const MAX_KEY_BYTES = 1024;

function stringToArray(value: string): Uint8Array {
  const encoder = new util.TextEncoder();
  return encoder.encodeInto(value);
}

function arrayToString(value: Uint8Array): string {
  const decoder = util.TextDecoder.create('utf-8');
  return decoder.decodeToString(value);
}

async function readApiKey(): Promise<string> {
  const query: asset.AssetMap = new Map();
  query.set(asset.Tag.ALIAS, stringToArray(KEY_ALIAS));
  query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
  try {
    const found: Array<asset.AssetMap> = await asset.query(query);
    if (found.length === 0) {
      return '';
    }
    const secret = found[0].get(asset.Tag.SECRET);
    if (secret === undefined || typeof secret === 'number') {
      return '';
    }
    return arrayToString(secret as Uint8Array);
  } catch (err) {
    return '';
  }
}

async function writeApiKey(value: string): Promise<void> {
  const query: asset.AssetMap = new Map();
  query.set(asset.Tag.ALIAS, stringToArray(KEY_ALIAS));
  try {
    await asset.remove(query);
  } catch (err) {
    // Missing alias is fine. The next add writes the new key.
  }
  const trimmed = value.trim();
  if (trimmed.length === 0) {
    return;
  }
  const secret = stringToArray(trimmed);
  if (secret.length > MAX_KEY_BYTES) {
    throw new Error('API 密钥太长，关键资产存储最多保存 1024 字节。');
  }
  const attr: asset.AssetMap = new Map();
  attr.set(asset.Tag.SECRET, secret);
  attr.set(asset.Tag.ALIAS, stringToArray(KEY_ALIAS));
  attr.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
  await asset.add(attr);
}

export async function loadSettings(context: common.UIAbilityContext): Promise<AppSettings> {
  const store = await preferences.getPreferences(context, STORE_NAME);
  const settings = new AppSettings();
  settings.aiBaseUrl = `${await store.get('ai_base_url', '')}`;
  settings.aiModel = `${await store.get('ai_model', '')}`;
  const timeout = await store.get('ai_timeout', 90);
  settings.aiTimeout = typeof timeout === 'number' ? timeout : 90;
  settings.aiMock = (await store.get('ai_mock', false)) === true;
  settings.dictOnlineEnabled = (await store.get('dict_online_enabled', false)) === true;
  settings.aiApiKey = await readApiKey();
  // Older builds must not leave a plaintext key in preferences.
  if (await store.has('ai_api_key')) {
    await store.delete('ai_api_key');
    await store.flush();
  }
  return settings;
}

export async function saveSettings(context: common.UIAbilityContext, settings: AppSettings): Promise<void> {
  await writeApiKey(settings.aiApiKey);
  const store = await preferences.getPreferences(context, STORE_NAME);
  await store.put('ai_base_url', settings.aiBaseUrl.trim());
  await store.put('ai_model', settings.aiModel.trim());
  await store.put('ai_timeout', settings.aiTimeout);
  await store.put('ai_mock', settings.aiMock);
  await store.put('dict_online_enabled', settings.dictOnlineEnabled);
  await store.delete('ai_api_key');
  await store.flush();
}
