import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const STORE_NAME = 'clo_prefs';
const KEY_TOKEN = 'sessionToken';
const KEY_BASE = 'apiBaseUrl';

export class StoredSession {
  token: string = '';
  baseUrl: string = '';
}

function asText(value: preferences.ValueType): string {
  if (typeof value === 'string') {
    return value;
  }
  return '';
}

async function openStore(context: common.Context): Promise<preferences.Preferences> {
  return preferences.getPreferences(context, STORE_NAME);
}

export class SessionStore {
  static async load(context: common.Context): Promise<StoredSession> {
    const pref = await openStore(context);
    const stored = new StoredSession();
    stored.token = asText(await pref.get(KEY_TOKEN, '')).trim();
    stored.baseUrl = asText(await pref.get(KEY_BASE, '')).trim();
    return stored;
  }

  static async saveBaseUrl(context: common.Context, baseUrl: string): Promise<void> {
    const pref = await openStore(context);
    await pref.put(KEY_BASE, baseUrl);
    await pref.flush();
  }

  static async saveToken(context: common.Context, token: string): Promise<void> {
    const pref = await openStore(context);
    if (token.length === 0) {
      await pref.delete(KEY_TOKEN);
    } else {
      await pref.put(KEY_TOKEN, token);
    }
    await pref.flush();
  }
}
