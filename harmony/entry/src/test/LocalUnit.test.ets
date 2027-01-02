import { describe, it, expect } from '@ohos/hypium';
import {
  AppSettings,
  VocabEntry,
  cleartextProblem,
  initSucceeded,
  parseCloseRead,
  parseLookup,
  parseReadiness,
  parseRelayBalance,
  parseRelayRedeem,
  parseVocabState,
  quotaExhausted,
  RELAY_BASE_URL,
  LEGACY_RELAY_BASE_URL,
  RELAY_MODEL,
  migrateLegacyRelayBaseUrl,
  API_MODE_CUSTOM,
  API_MODE_RELAY,
  payloadFailed,
  sameWord,
  tokenMatchesVocab,
  vocabToJson
} from '../main/ets/model/Types';
import {
  ApiKeyStore,
  planApiKeyWrite,
  shouldDeleteBeforeWrite,
  utf8ByteLength,
  writeApiKeySafely
} from '../main/ets/model/KeyStore';

class MemoryKeyStore implements ApiKeyStore {
  secret: string = '';
  ops: string[] = [];
  failUpdate: boolean = false;
  failAdd: boolean = false;

  async updateSecret(secret: string): Promise<void> {
    this.ops.push('update');
    if (this.failUpdate || this.secret.length === 0) {
      throw new Error('24000002');
    }
    this.secret = secret;
  }

  async addOverwrite(secret: string): Promise<void> {
    this.ops.push('add');
    if (this.failAdd) {
      throw new Error('write failed');
    }
    this.secret = secret;
  }

  async removeSecret(): Promise<void> {
    this.ops.push('remove');
    this.secret = '';
  }
}

export default function localUnitTest() {
  describe('TypesParsing', () => {
    it('parses_close_read_sentences_and_tokens', 0, () => {
      const raw = '{"ok":true,"message":"","mock":false,"sentence_count":1,"paragraphs":[{"sentences":[{"id":0,"text":"The lake is quiet.","translation":"湖面很静。","note":"主系表。","tokens":[{"text":"The","word":true},{"text":" ","word":false},{"text":"lake","word":true}]}]}]}';
      const result = parseCloseRead(raw);
      expect(result.ok).assertTrue();
      expect(result.sentenceCount).assertEqual(1);
      expect(result.paragraphs.length).assertEqual(1);
      expect(result.paragraphs[0].sentences[0].translation).assertEqual('湖面很静。');
      expect(result.paragraphs[0].sentences[0].tokens[0].word).assertTrue();
    });

    it('parses_invalid_close_read_as_failure', 0, () => {
      const result = parseCloseRead('{');
      expect(result.ok).assertFalse();
      expect(result.message).assertContain('读不出来');
    });

    it('parses_lookup_example_zh_and_liked_senses', 0, () => {
      const raw = '{"ok":true,"word":"liked","lemma":"like","found":true,"ipa":"/laɪk/","pos":"v.","senses":["喜欢","像"],"example":"Most students like to read slowly.","example_zh":"大多数学生喜欢慢慢读。","source":"local","message":""}';
      const lookup = parseLookup(raw);
      expect(lookup.found).assertTrue();
      expect(lookup.lemma).assertEqual('like');
      expect(lookup.exampleZh).assertEqual('大多数学生喜欢慢慢读。');
      expect(lookup.senses[0]).assertEqual('喜欢');
    });

    it('parses_vocab_state_and_legacy_array', 0, () => {
      const state = parseVocabState('{"entries":[{"lemma":"like","surface":"liked","ipa":"","pos":"","senses":["喜欢"],"example":"","example_zh":"喜欢"}],"warning":"","corrupt":false}');
      expect(state.entries.length).assertEqual(1);
      expect(state.entries[0].exampleZh).assertEqual('喜欢');
      expect(state.corrupt).assertFalse();

      const legacy = parseVocabState('[{"lemma":"hide","surface":"hiding","ipa":"","pos":"","senses":["隐藏"],"example":"","exampleZh":""}]');
      expect(legacy.entries[0].lemma).assertEqual('hide');

      const failed = parseVocabState('{"ok":false,"message":"生词本没有更新。"}');
      expect(failed.warning).assertEqual('生词本没有更新。');
      expect(payloadFailed('{"ok":false,"message":"生词本没有更新。"}')).assertEqual('生词本没有更新。');
      expect(payloadFailed('[]')).assertEqual('');
    });

    it('parses_readiness_and_init', 0, () => {
      const ready = parseReadiness('{"ok":true,"ai_ready":true,"ai_mock":false,"model":"gpt-4o-mini","message":""}');
      expect(ready.aiReady).assertTrue();
      expect(ready.model).assertEqual('gpt-4o-mini');
      expect(initSucceeded('{"ok":true}')).assertTrue();
      expect(initSucceeded('{"ok":false}')).assertFalse();
    });

    it('serializes_vocab_and_settings_json', 0, () => {
      const entry = new VocabEntry();
      entry.lemma = 'like';
      entry.surface = 'liked';
      entry.senses = ['喜欢'];
      entry.exampleZh = '喜欢慢慢读。';
      const encoded = vocabToJson(entry);
      expect(encoded).assertContain('"exampleZh":"喜欢慢慢读。"');

      const settings = new AppSettings();
      settings.apiMode = API_MODE_CUSTOM;
      settings.aiBaseUrl = 'https://api.openai.com/v1';
      settings.aiModel = 'gpt-4o-mini';
      settings.aiMock = true;
      const json = settings.toJson();
      expect(json).assertContain('"ai_base_url":"https://api.openai.com/v1"');
      expect(json).assertContain('"ai_mock":true');
    });

    it('parses_relay_balance_and_redeem', 0, () => {
      const balance = parseRelayBalance('{"ok":true,"username":"小明","remaining_credits":300,"used_credits":0,"total_credits":300,"enabled":true}');
      expect(balance.ok).assertTrue();
      expect(balance.username).assertEqual('小明');
      expect(balance.remainingCredits).assertEqual(300);

      const redeem = parseRelayRedeem('{"ok":true,"message":"开户成功","remaining_credits":300,"token":"rd_test_token"}');
      expect(redeem.ok).assertTrue();
      expect(redeem.token).assertEqual('rd_test_token');

      const failed = parseCloseRead('{"ok":false,"error_code":"quota_exhausted","message":"剩余次数不足，请充值或更换兑换码。","mock":false,"sentence_count":0,"paragraphs":[]}');
      expect(quotaExhausted(failed)).assertTrue();

      const badBalance = parseRelayBalance('{');
      expect(badBalance.ok).assertFalse();
      expect(badBalance.message).assertContain('读不出来');

      const failedRedeem = parseRelayRedeem('{"ok":false,"message":"这个用户名已被使用。请换一个用户名，或改用续费充值。"}');
      expect(failedRedeem.ok).assertFalse();
      expect(failedRedeem.message).assertContain('用户名已被使用');
    });

    it('relay_mode_keeps_custom_fields_but_uses_builtin_endpoint', 0, () => {
      const settings = new AppSettings();
      settings.apiMode = API_MODE_RELAY;
      settings.aiBaseUrl = 'https://api.openai.com/v1';
      settings.aiApiKey = 'sk-custom';
      settings.aiModel = 'gpt-4o-mini';
      settings.relayToken = 'rd_live';
      const json = settings.toJson();
      expect(json).assertContain(RELAY_BASE_URL);
      expect(json).assertContain(RELAY_MODEL);
      expect(json).assertContain('rd_live');
      expect(json).assertContain('sk-custom').assertFalse();
    });

    it('migrates_legacy_relay_base_url_with_optional_trailing_slash', 0, () => {
      expect(migrateLegacyRelayBaseUrl(LEGACY_RELAY_BASE_URL)).assertEqual(RELAY_BASE_URL);
      expect(migrateLegacyRelayBaseUrl(`${LEGACY_RELAY_BASE_URL}/`)).assertEqual(RELAY_BASE_URL);
      expect(migrateLegacyRelayBaseUrl(`  ${LEGACY_RELAY_BASE_URL}/  `)).assertEqual(RELAY_BASE_URL);
      expect(migrateLegacyRelayBaseUrl('https://api.openai.com/v1')).assertEqual('https://api.openai.com/v1');

      const settings = new AppSettings();
      settings.apiMode = API_MODE_CUSTOM;
      settings.aiBaseUrl = `${LEGACY_RELAY_BASE_URL}/`;
      settings.aiApiKey = 'rd_saved';
      settings.aiModel = RELAY_MODEL;
      const json = settings.toJson();
      expect(json).assertContain(RELAY_BASE_URL);
      expect(json).assertContain('sslip.io').assertFalse();
    });
  });

  describe('UrlValidation', () => {
    it('rejects_public_cleartext_http', 0, () => {
      expect(cleartextProblem('http://example.com/v1').length > 0).assertTrue();
      expect(cleartextProblem('http://8.8.8.8/v1').length > 0).assertTrue();
    });

    it('allows_https_localhost_and_lan', 0, () => {
      expect(cleartextProblem('https://api.openai.com/v1')).assertEqual('');
      expect(cleartextProblem('http://127.0.0.1:11434/v1')).assertEqual('');
      expect(cleartextProblem('http://localhost:11434/v1')).assertEqual('');
      expect(cleartextProblem('http://192.168.1.8:11434/v1')).assertEqual('');
      expect(cleartextProblem('http://10.0.2.2:11434/v1')).assertEqual('');
      expect(cleartextProblem('')).assertEqual('');
    });

    it('matches_saved_words_after_normalizing_case_and_dots', 0, () => {
      const entry = new VocabEntry();
      entry.lemma = 'like';
      entry.surface = 'liked';
      expect(sameWord('Liked.', 'liked')).assertTrue();
      expect(tokenMatchesVocab('Liked.', entry)).assertTrue();
      expect(tokenMatchesVocab('lake', entry)).assertFalse();
    });
  });

  describe('ApiKeyStoreSafety', () => {
    it('clears_only_when_the_user_empties_the_key', 0, () => {
      expect(planApiKeyWrite('').action).assertEqual('clear');
      expect(planApiKeyWrite('   ').action).assertEqual('clear');
      expect(shouldDeleteBeforeWrite('')).assertTrue();
      expect(planApiKeyWrite(' sk-new ').action).assertEqual('upsert');
      expect(planApiKeyWrite(' sk-new ').secret).assertEqual('sk-new');
      expect(shouldDeleteBeforeWrite('sk-new')).assertFalse();
    });

    it('rejects_keys_longer_than_asset_store_limit', 0, () => {
      let longKey = '';
      for (let i = 0; i < 1025; i++) {
        longKey += 'a';
      }
      expect(utf8ByteLength(longKey)).assertEqual(1025);
      expect(planApiKeyWrite(longKey).tooLong).assertTrue();
    });

    it('updates_an_existing_key_without_deleting_first', 0, async () => {
      const store = new MemoryKeyStore();
      store.secret = 'old-key';
      await writeApiKeySafely(store, 'new-key');
      expect(store.secret).assertEqual('new-key');
      expect(store.ops[0]).assertEqual('update');
      expect(store.ops.indexOf('remove')).assertEqual(-1);
    });

    it('adds_with_overwrite_when_no_key_exists_yet', 0, async () => {
      const store = new MemoryKeyStore();
      await writeApiKeySafely(store, 'first-key');
      expect(store.secret).assertEqual('first-key');
      expect(store.ops[0]).assertEqual('update');
      expect(store.ops[1]).assertEqual('add');
      expect(store.ops.indexOf('remove')).assertEqual(-1);
    });

    it('keeps_the_saved_key_when_a_replacement_write_fails', 0, async () => {
      const store = new MemoryKeyStore();
      store.secret = 'kept-key';
      store.failUpdate = true;
      store.failAdd = true;
      let failed = false;
      try {
        await writeApiKeySafely(store, 'replacement');
      } catch (err) {
        failed = true;
      }
      expect(failed).assertTrue();
      expect(store.secret).assertEqual('kept-key');
      expect(store.ops.indexOf('remove')).assertEqual(-1);
    });

    it('deletes_the_asset_only_when_the_key_is_cleared', 0, async () => {
      const store = new MemoryKeyStore();
      store.secret = 'kept-key';
      await writeApiKeySafely(store, '  ');
      expect(store.secret).assertEqual('');
      expect(store.ops[0]).assertEqual('remove');
    });
  });
}
