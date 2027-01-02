import native from 'libentry.so';

export async function initCore(dataDir: string): Promise<string> {
  return await native.init(dataDir);
}

export async function sampleArticle(): Promise<string> {
  return await native.sampleArticle();
}

export async function closeRead(text: string, settingsJson: string): Promise<string> {
  return await native.closeRead(text, settingsJson);
}

export async function lookupWord(word: string, settingsJson: string): Promise<string> {
  return await native.lookup(word, settingsJson);
}

export async function readiness(settingsJson: string): Promise<string> {
  return await native.readiness(settingsJson);
}

export async function loadVocab(): Promise<string> {
  return await native.loadVocab();
}

export async function addVocab(entryJson: string): Promise<string> {
  return await native.addVocab(entryJson);
}

export async function removeVocab(lemma: string): Promise<string> {
  return await native.removeVocab(lemma);
}

export async function clearVocab(): Promise<string> {
  return await native.clearVocab();
}

export async function relayBalance(token: string, baseUrl: string): Promise<string> {
  return await native.relayBalance(token, baseUrl);
}

export async function relayRedeem(payloadJson: string): Promise<string> {
  return await native.relayRedeem(payloadJson);
}
