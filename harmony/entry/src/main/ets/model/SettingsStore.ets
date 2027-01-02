import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { API_MODE_CUSTOM, API_MODE_RELAY, AppSettings, migrateLegacyRelayBaseUrl } from './Types';
import {
  ASSET_NOT_FOUND,
  ApiKeyStore,
  planApiKeyWrite,
  writeApiKeySafely
} from './KeyStore';

const STORE_NAME = 'close-reading-settings';
const KEY_ALIAS = 'close_reading_ai_api_key';
const RELAY_ALIAS = 'close_reading_relay_token';

function stringToArray(value: string): Uint8Array {
  const encoder = new util.TextEncoder();
  return encoder.encodeInto(value);
}

function arrayToString(value: Uint8Array): string {
  const decoder = util.TextDecoder.create('utf-8');
  return decoder.decodeToString(value);
}

function aliasQuery(alias: string = KEY_ALIAS): asset.AssetMap {
  const query: asset.AssetMap = new Map();
  query.set(asset.Tag.ALIAS, stringToArray(alias));
  return query;
}

function assetErrorCode(err: Error): number {
  const business = err as BusinessError;
  if (business !== undefined && typeof business.code === 'number') {
    return business.code;
  }
  return 0;
}

class AssetApiKeyStore implements ApiKeyStore {
  alias: string = KEY_ALIAS;

  constructor(alias: string = KEY_ALIAS) {
    this.alias = alias;
  }

  async updateSecret(secret: string): Promise<void> {
    const attrs: asset.AssetMap = new Map();
    attrs.set(asset.Tag.SECRET, stringToArray(secret));
    attrs.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
    await asset.update(aliasQuery(this.alias), attrs);
  }

  async addOverwrite(secret: string): Promise<void> {
    const attr: asset.AssetMap = new Map();
    attr.set(asset.Tag.SECRET, stringToArray(secret));
    attr.set(asset.Tag.ALIAS, stringToArray(this.alias));
    attr.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
    attr.set(asset.Tag.CONFLICT_RESOLUTION, asset.ConflictResolution.OVERWRITE);
    await asset.add(attr);
  }

  async removeSecret(): Promise<void> {
    try {
      await asset.remove(aliasQuery(this.alias));
    } catch (err) {
      if (assetErrorCode(err as Error) !== ASSET_NOT_FOUND) {
        throw new Error('API 密钥没有从安全存储里清除。');
      }
    }
  }
}

async function readSecret(alias: string): Promise<string> {
  const query: asset.AssetMap = aliasQuery(alias);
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

async function writeSecret(alias: string, value: string): Promise<void> {
  const plan = planApiKeyWrite(value);
  if (plan.tooLong) {
    throw new Error('API 密钥太长，关键资产存储最多保存 1024 字节。');
  }
  await writeApiKeySafely(new AssetApiKeyStore(alias), value);
}

async function readApiKey(): Promise<string> {
  return await readSecret(KEY_ALIAS);
}

async function writeApiKey(value: string): Promise<void> {
  await writeSecret(KEY_ALIAS, value);
}

export async function loadSettings(context: common.UIAbilityContext): Promise<AppSettings> {
  const store = await preferences.getPreferences(context, STORE_NAME);
  const settings = new AppSettings();
  const storedBaseUrl = `${await store.get('ai_base_url', '')}`;
  settings.aiBaseUrl = migrateLegacyRelayBaseUrl(storedBaseUrl);
  if (settings.aiBaseUrl !== storedBaseUrl) {
    await store.put('ai_base_url', settings.aiBaseUrl);
    await store.flush();
  }
  settings.aiModel = `${await store.get('ai_model', '')}`;
  const timeout = await store.get('ai_timeout', 90);
  settings.aiTimeout = typeof timeout === 'number' ? timeout : 90;
  settings.aiMock = (await store.get('ai_mock', false)) === true;
  settings.dictOnlineEnabled = (await store.get('dict_online_enabled', false)) === true;
  settings.aiApiKey = await readApiKey();
  settings.relayUsername = `${await store.get('relay_username', '')}`;
  settings.relayToken = await readSecret(RELAY_ALIAS);
  const storedMode = `${await store.get('api_mode', '')}`;
  if (storedMode === API_MODE_CUSTOM || storedMode === API_MODE_RELAY) {
    settings.apiMode = storedMode;
  } else if (settings.aiBaseUrl.length > 0 || settings.aiModel.length > 0 || settings.aiApiKey.length > 0) {
    settings.apiMode = API_MODE_CUSTOM;
  } else {
    settings.apiMode = API_MODE_RELAY;
  }
  if (settings.aiApiKey.length === 0 && await store.has('ai_api_key')) {
    const legacy = `${await store.get('ai_api_key', '')}`.trim();
    if (legacy.length > 0) {
      await writeApiKey(legacy);
      settings.aiApiKey = legacy;
    }
  }
  // Older builds must not leave a plaintext key in preferences.
  if (await store.has('ai_api_key')) {
    await store.delete('ai_api_key');
    await store.flush();
  }
  return settings;
}

export async function saveSettings(context: common.UIAbilityContext, settings: AppSettings): Promise<void> {
  await writeApiKey(settings.aiApiKey);
  await writeSecret(RELAY_ALIAS, settings.relayToken);
  const store = await preferences.getPreferences(context, STORE_NAME);
  await store.put('ai_base_url', settings.aiBaseUrl.trim());
  await store.put('ai_model', settings.aiModel.trim());
  await store.put('ai_timeout', settings.aiTimeout);
  await store.put('ai_mock', settings.aiMock);
  await store.put('dict_online_enabled', settings.dictOnlineEnabled);
  await store.put('api_mode', settings.usingRelay() ? API_MODE_RELAY : API_MODE_CUSTOM);
  await store.put('relay_username', settings.relayUsername.trim());
  await store.delete('ai_api_key');
  await store.flush();
}
