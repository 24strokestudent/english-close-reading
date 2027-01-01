export const MAX_API_KEY_BYTES = 1024;
export const ASSET_NOT_FOUND = 24000002;

export class ApiKeyWritePlan {
  action: string = 'upsert';
  secret: string = '';
  tooLong: boolean = false;
}

export interface ApiKeyStore {
  updateSecret(secret: string): Promise<void>;
  addOverwrite(secret: string): Promise<void>;
  removeSecret(): Promise<void>;
}

export function utf8ByteLength(value: string): number {
  let bytes = 0;
  for (let i = 0; i < value.length; i++) {
    const code = value.charCodeAt(i);
    if (code <= 0x7f) {
      bytes += 1;
    } else if (code <= 0x7ff) {
      bytes += 2;
    } else if (code >= 0xd800 && code <= 0xdbff) {
      bytes += 4;
      i += 1;
    } else {
      bytes += 3;
    }
  }
  return bytes;
}

export function planApiKeyWrite(value: string): ApiKeyWritePlan {
  const plan = new ApiKeyWritePlan();
  const trimmed = value.trim();
  if (trimmed.length === 0) {
    plan.action = 'clear';
    return plan;
  }
  plan.action = 'upsert';
  plan.secret = trimmed;
  plan.tooLong = utf8ByteLength(trimmed) > MAX_API_KEY_BYTES;
  return plan;
}

export function shouldDeleteBeforeWrite(value: string): boolean {
  return planApiKeyWrite(value).action === 'clear';
}

export async function writeApiKeySafely(store: ApiKeyStore, value: string): Promise<void> {
  const plan = planApiKeyWrite(value);
  if (plan.tooLong) {
    throw new Error('API 密钥太长，关键资产存储最多保存 1024 字节。');
  }
  if (plan.action === 'clear') {
    await store.removeSecret();
    return;
  }
  try {
    await store.updateSecret(plan.secret);
  } catch (err) {
    await store.addOverwrite(plan.secret);
  }
}
