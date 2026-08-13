import fs from 'node:fs';
import path from 'node:path';

const root = path.resolve(import.meta.dirname, '..');
const failures = [];

function fail(message) {
  failures.push(message);
}

function walk(directory) {
  const output = [];
  for (const entry of fs.readdirSync(directory, {withFileTypes: true})) {
    const absolute = path.join(directory, entry.name);
    if (entry.isDirectory()) output.push(...walk(absolute));
    if (entry.isFile()) output.push(absolute);
  }
  return output;
}

function checkDartBalance(file) {
  const source = fs.readFileSync(file, 'utf8');
  const relative = path.relative(root, file);
  if (/^(<{7}|={7}|>{7})/m.test(source)) {
    fail(`${relative}: unresolved merge marker`);
  }

  const pairs = new Map([[')', '('], [']', '['], ['}', '{']]);
  const stack = [];
  let line = 1;
  let index = 0;
  let blockCommentDepth = 0;

  while (index < source.length) {
    const char = source[index];
    const next = source[index + 1];
    if (char === '\n') line += 1;

    if (blockCommentDepth > 0) {
      if (char === '/' && next === '*') {
        blockCommentDepth += 1;
        index += 2;
        continue;
      }
      if (char === '*' && next === '/') {
        blockCommentDepth -= 1;
        index += 2;
        continue;
      }
      index += 1;
      continue;
    }

    if (char === '/' && next === '/') {
      const newline = source.indexOf('\n', index + 2);
      if (newline === -1) break;
      index = newline;
      continue;
    }
    if (char === '/' && next === '*') {
      blockCommentDepth = 1;
      index += 2;
      continue;
    }

    const rawPrefix = (char === 'r' || char === 'R') &&
      (next === "'" || next === '"');
    const quote = rawPrefix ? next : char;
    if (quote === "'" || quote === '"') {
      const raw = rawPrefix;
      if (rawPrefix) index += 1;
      const triple = source.slice(index, index + 3) === quote.repeat(3);
      index += triple ? 3 : 1;
      let closed = false;
      while (index < source.length) {
        if (source[index] === '\n') line += 1;
        if (!raw && source[index] === '\\') {
          index += 2;
          continue;
        }
        if (triple && source.slice(index, index + 3) === quote.repeat(3)) {
          index += 3;
          closed = true;
          break;
        }
        if (!triple && source[index] === quote) {
          index += 1;
          closed = true;
          break;
        }
        index += 1;
      }
      if (!closed) fail(`${relative}:${line}: unterminated string`);
      continue;
    }

    if (char === '(' || char === '[' || char === '{') {
      stack.push({char, line});
    } else if (pairs.has(char)) {
      const opening = stack.pop();
      if (!opening || opening.char !== pairs.get(char)) {
        fail(`${relative}:${line}: unmatched ${char}`);
        return;
      }
    }
    index += 1;
  }

  if (blockCommentDepth !== 0) fail(`${relative}: unterminated block comment`);
  if (stack.length > 0) {
    const opening = stack.at(-1);
    fail(`${relative}:${opening.line}: unclosed ${opening.char}`);
  }
}

const required = [
  'lib/features/guest/guest_portal_screen.dart',
  'lib/features/fuel/catalog_admin_sheet.dart',
  'lib/features/fuel/inventory_admin_sheet.dart',
  'lib/features/orders/order_tracking_timeline.dart',
  'lib/features/agency_fun/agency_playground_screen.dart',
  'lib/features/agency_fun/department_signatures_screen.dart',
  'lib/features/agency_fun/agency_fun_repository.dart',
  'functions/guest.js',
  'functions/agency.js',
  'functions/calendar.js',
  'functions/test/guest.test.js',
  'functions/test/agency.test.js',
  'firebase.json',
  'remote_config.template.json',
  'android/gradlew',
  'android/gradlew.bat',
  'android/gradle/wrapper/gradle-wrapper.jar',
  'android/key.properties.example',
  'android/key.properties',
  'android/signing/fomo-club-upload.jks',
  'web/index.html',
];
for (const relative of required) {
  if (!fs.existsSync(path.join(root, relative))) fail(`missing ${relative}`);
}

for (const folder of ['lib', 'test']) {
  for (const file of walk(path.join(root, folder)).filter((value) => value.endsWith('.dart'))) {
    checkDartBalance(file);
    const source = fs.readFileSync(file, 'utf8');
    for (const match of source.matchAll(/^[ \t]*[A-Za-z_][A-Za-z0-9_]*:[ \t]*[^\r\n]*;[ \t]*\r?$/gm)) {
      const line = source.slice(0, match.index).split('\n').length;
      fail(`${path.relative(root, file)}:${line}: probable named argument ends with semicolon`);
    }
    for (const match of source.matchAll(/^import\s+['"]([^'"]+)['"];\s*$/gm)) {
      const imported = match[1];
      if (imported.startsWith('dart:') || imported.startsWith('package:')) continue;
      const target = path.resolve(path.dirname(file), imported);
      if (!fs.existsSync(target)) {
        fail(`${path.relative(root, file)}: missing local import ${imported}`);
      }
    }
  }
}

checkDartBalance(path.join(root, 'firestore.rules'));

for (const relative of [
  'firebase.json',
  'firestore.indexes.json',
  'remote_config.template.json',
  'functions/package.json',
  'functions/package-lock.json',
]) {
  try {
    JSON.parse(fs.readFileSync(path.join(root, relative), 'utf8'));
  } catch (error) {
    fail(`${relative}: invalid JSON (${error.message})`);
  }
}

const pubspec = fs.readFileSync(path.join(root, 'pubspec.yaml'), 'utf8');
if (!/^version: 7\.0\.0\+18$/m.test(pubspec)) fail('pubspec version is not 7.0.0+18');
for (const match of pubspec.matchAll(/^\s*-\s+(assets\/\S+)\s*$/gm)) {
  if (!fs.existsSync(path.join(root, match[1]))) fail(`missing declared asset ${match[1]}`);
}

const appSource = fs.readFileSync(path.join(root, 'lib/app.dart'), 'utf8');
const themeSource = fs.readFileSync(path.join(root, 'lib/core/app_theme.dart'), 'utf8');
const androidBuildSource = fs.readFileSync(
  path.join(root, 'android/app/build.gradle.kts'),
  'utf8',
);
const iosProjectSource = fs.readFileSync(
  path.join(root, 'ios/Runner.xcodeproj/project.pbxproj'),
  'utf8',
);
const librarySource = walk(path.join(root, 'lib'))
  .filter((value) => value.endsWith('.dart'))
  .map((value) => fs.readFileSync(value, 'utf8'))
  .join('\n');
if (!appSource.includes('TextDirection.ltr')) fail('fixed LTR layout direction is missing');
if (
  themeSource.includes('CupertinoPageTransitionsBuilder') &&
  !/import\s+['"]package:flutter\/cupertino\.dart['"][^;]*;/.test(themeSource)
) {
  fail('CupertinoPageTransitionsBuilder is used without importing flutter/cupertino.dart');
}
const nonUiLibrarySource = walk(path.join(root, 'lib'))
  .filter((value) => value.endsWith('.dart') && !value.endsWith(path.join('core', 'ui.dart')))
  .map((value) => fs.readFileSync(value, 'utf8'))
  .join('\n');
if (nonUiLibrarySource.includes('TextDirection.rtl')) {
  fail('an RTL layout override exists outside the text-only BidiText helper');
}
if (librarySource.includes('معمل المزاج')) fail('the retired literal “معمل المزاج” remains in lib/');
if (librarySource.includes('.withOpacity(')) fail('deprecated Color.withOpacity remains in lib/');
if (!androidBuildSource.includes('signingConfigs.getByName("release")')) {
  fail('Android release signing configuration is missing');
}
if (androidBuildSource.includes('signingConfigs.getByName("debug")')) {
  fail('Android release build still falls back to the debug signing key');
}
if (!iosProjectSource.includes('FlutterGeneratedPluginSwiftPackage')) {
  fail('iOS Swift Package Manager integration is missing');
}

for (const relative of ['android/key.properties', 'android/signing/fomo-club-upload.jks']) {
  const absolute = path.join(root, relative);
  if (!fs.existsSync(absolute) || fs.statSync(absolute).size === 0) {
    fail(`missing private release signing material: ${relative}`);
  }
}

const functionsSource = fs.readFileSync(path.join(root, 'functions/index.js'), 'utf8');
for (const callable of ['startOfficeGuestSession', 'redeemGuestPass', 'placeGuestOrder']) {
  if (!functionsSource.includes(`exports.${callable}`)) fail(`missing callable ${callable}`);
}

for (const trigger of ['updateAgencyMoodOnOrderCreated', 'awardFomoCoinsOnServedOrder']) {
  if (!functionsSource.includes(`exports.${trigger}`)) fail(`missing trigger ${trigger}`);
}

const fuelSeedSource = fs.readFileSync(path.join(root, 'lib/features/fuel/fuel_seed.dart'), 'utf8');
const builtInArt = [...fuelSeedSource.matchAll(/imageAsset:\s*'fomo-art:\/\/([^']+)'/g)]
  .map((match) => match[1]);
if (builtInArt.length < 30) fail('built-in code-rendered menu art is incomplete');
if (new Set(builtInArt).size !== builtInArt.length) {
  fail('a built-in menu visual is repeated');
}

const rulesSource = fs.readFileSync(path.join(root, 'firestore.rules'), 'utf8');
if (rulesSource.includes('allow get: if guestAccessFor(sessionId)')) {
  fail('guest sessions expose private host/session fields to guest clients');
}

for (const name of fs.readdirSync(root).filter((value) => value.endsWith('.md'))) {
  const source = fs.readFileSync(path.join(root, name), 'utf8');
  const fenceCount = source.match(/```/g)?.length ?? 0;
  if (fenceCount % 2 !== 0) fail(`${name}: unclosed Markdown code fence`);
  for (const match of source.matchAll(/\[[^\]]+\]\(([^)]+)\)/g)) {
    const link = match[1].trim().replace(/^<|>$/g, '');
    if (/^(https?:|mailto:|#)/.test(link)) continue;
    const local = link.split('#')[0];
    if (local && !fs.existsSync(path.resolve(root, local))) {
      fail(`${name}: missing local link ${local}`);
    }
  }
}

if (failures.length > 0) {
  console.error(failures.map((message) => `FAIL: ${message}`).join('\n'));
  process.exitCode = 1;
} else {
  console.log('Source sanity checks passed.');
}
