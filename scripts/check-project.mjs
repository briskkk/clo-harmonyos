import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));

function read(path) {
  return readFileSync(join(root, path), 'utf8');
}

test('HarmonyOS project files exist', () => {
  const required = [
    'build-profile.json5',
    'oh-package.json5',
    'hvigorfile.ts',
    'hvigor/hvigor-config.json5',
    'AppScope/app.json5',
    'AppScope/resources/base/element/string.json',
    'AppScope/resources/base/media/app_icon.png',
    'entry/src/main/module.json5',
    'entry/src/main/ets/entryability/EntryAbility.ets',
    'entry/src/main/ets/pages/Index.ets',
    'entry/src/main/resources/base/profile/main_pages.json',
    'entry/src/main/resources/base/media/layered_image.json',
    'entry/src/main/resources/base/media/startIcon.png',
    'README.md',
  ];
  for (const path of required) {
    assert.equal(existsSync(join(root, path)), true, path);
  }
});

test('app display name is 复利生活 and A-share colors come from the real clients', () => {
  const appStrings = read('AppScope/resources/base/element/string.json');
  const moduleStrings = read('entry/src/main/resources/base/element/string.json');
  const titles = [
    'entry/src/main/ets/pages/Index.ets',
    'entry/src/main/ets/components/LoginPane.ets',
  ].map(read).join('\n');
  assert.match(appStrings, /复利生活/);
  assert.match(moduleStrings, /复利生活/);
  assert.match(titles, /复利生活/);
  assert.doesNotMatch(appStrings + moduleStrings + titles, /家庭财富终端/);
  const colors = JSON.parse(read('entry/src/main/resources/base/element/color.json'));
  const byName = new Map(colors.color.map((item) => [item.name, item.value]));
  const rise = byName.get('rise');
  const fall = byName.get('fall');
  assert.equal(typeof rise, 'string');
  assert.equal(typeof fall, 'string');
  const riseRgb = hex(rise);
  const fallRgb = hex(fall);
  assert.ok(riseRgb[0] > riseRgb[1] && riseRgb[0] > riseRgb[2], 'rise is red');
  assert.ok(fallRgb[1] > fallRgb[0] && fallRgb[1] > fallRgb[2], 'fall is green');
});

test('client calls the documented session and ledger routes', () => {
  const api = read('entry/src/main/ets/service/ApiClient.ets');
  assert.match(api, /\/api\/auth\/login/);
  assert.match(api, /\/api\/auth\/logout/);
  assert.match(api, /\/api\/mobile\/summary/);
  assert.match(api, /\/api\/transactions/);
  assert.match(api, /Bearer /);
  const config = read('entry/src/main/ets/common/AppConfig.ets');
  assert.match(config, /https:\/\/www\.huayanpei\.com/);
});

test('UI is zh-Hans and does not ship placeholder holdings', () => {
  const pages = [
    'entry/src/main/ets/pages/Index.ets',
    'entry/src/main/ets/components/LoginPane.ets',
    'entry/src/main/ets/components/HoldingsPane.ets',
    'entry/src/main/ets/components/TransactionsPane.ets',
  ].map(read).join('\n');
  assert.match(pages, /还没有持仓/);
  assert.match(pages, /还没有流水/);
  assert.match(pages, /登录/);
  const bundled = pages + '\n' + read('entry/src/main/ets/service/ApiClient.ets');
  assert.doesNotMatch(bundled, /贵州茅台|600519|AAPL|示例持仓|fake holding/i);
});

test('source does not contain credentials', () => {
  const files = [
    'README.md',
    'entry/src/main/ets/common/AppConfig.ets',
    'entry/src/main/ets/service/ApiClient.ets',
    'entry/src/main/ets/service/SessionStore.ets',
    'entry/src/main/ets/model/AppModel.ets',
  ];
  const text = files.map(read).join('\n');
  assert.doesNotMatch(text, /passwordHash|BEGIN PRIVATE KEY|api_key\s*[:=]|sk-[A-Za-z0-9]{8,}/);
});

function hex(value) {
  const raw = value.replace('#', '');
  return [
    Number.parseInt(raw.slice(0, 2), 16),
    Number.parseInt(raw.slice(2, 4), 16),
    Number.parseInt(raw.slice(4, 6), 16),
  ];
}
