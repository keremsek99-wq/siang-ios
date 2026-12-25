// Uploads the localized 6.3" screenshot sets to an App Store version in App Store Connect.
// Run from an appstoreconnect.apple.com page (session cookies). VERSION must be editable (Prepare for Submission).
// Files come from the store-assets branch on GitHub (served with CORS); md5 sums are precomputed.
const APP = '6845007884', VERSION = '%VERSION%', TYPE = 'APP_IPHONE_61';
const RAW = 'https://raw.githubusercontent.com/keremsek99-wq/siang-ios/store-assets/screenshots/1.2/';
const MANIFEST = {"de-DE": [{"name": "Siang-AppStore-63-de-DE-1.png", "size": 444991, "md5": "621de90abd9c7904a64b9d3ea004b598"}, {"name": "Siang-AppStore-63-de-DE-2.png", "size": 395130, "md5": "507cafd4cd223d482c9d89011729cce2"}, {"name": "Siang-AppStore-63-de-DE-3.png", "size": 353704, "md5": "76dd1f3a50f4b893bdc8e2b4dfe65e09"}, {"name": "Siang-AppStore-63-de-DE-4.png", "size": 478862, "md5": "41b891a1bbd88d32d099a2705933d396"}, {"name": "Siang-AppStore-63-de-DE-5.png", "size": 411061, "md5": "f3ba6b60033478ec85fb0c3446736348"}, {"name": "Siang-AppStore-63-de-DE-6.png", "size": 538094, "md5": "6bbdc652d07920a40e55fd049e14f552"}], "es-ES": [{"name": "Siang-AppStore-63-es-ES-1.png", "size": 437768, "md5": "3fe140eca09a6aa2db241f4e96e07e84"}, {"name": "Siang-AppStore-63-es-ES-2.png", "size": 427448, "md5": "5d8a19c2715630ab18d71f4960050c1a"}, {"name": "Siang-AppStore-63-es-ES-3.png", "size": 376048, "md5": "2fa71902d4eea79d009f5d8272ae4b28"}, {"name": "Siang-AppStore-63-es-ES-4.png", "size": 465542, "md5": "b37b422e438f524a928213b310d0ab2f"}, {"name": "Siang-AppStore-63-es-ES-5.png", "size": 408610, "md5": "14e6aaa94d31c192741d8536dbb1fba5"}, {"name": "Siang-AppStore-63-es-ES-6.png", "size": 527562, "md5": "a64d4cc9c3a457005c36b7fe5c7b100d"}], "fr-FR": [{"name": "Siang-AppStore-63-fr-FR-1.png", "size": 439827, "md5": "9e157a5e8fb0d4465efd42b0aeb6551f"}, {"name": "Siang-AppStore-63-fr-FR-2.png", "size": 406289, "md5": "e14307576e2f0619676a3f73097a0ca1"}, {"name": "Siang-AppStore-63-fr-FR-3.png", "size": 357046, "md5": "c25b21f5996633d0c896358573cc240b"}, {"name": "Siang-AppStore-63-fr-FR-4.png", "size": 486623, "md5": "312facc67175e68f7aced922bb6881e7"}, {"name": "Siang-AppStore-63-fr-FR-5.png", "size": 390813, "md5": "b06f24b0aff986598ec62bc3c29c58af"}, {"name": "Siang-AppStore-63-fr-FR-6.png", "size": 549653, "md5": "4fffa3f2fb2f50097c4a6c3e1b012178"}], "ja": [{"name": "Siang-AppStore-63-ja-1.png", "size": 471797, "md5": "365cf0b653883e14eefc8e8a16e1f85c"}, {"name": "Siang-AppStore-63-ja-2.png", "size": 405390, "md5": "de70a06aeefee1d99832ca1a3da49075"}, {"name": "Siang-AppStore-63-ja-3.png", "size": 380740, "md5": "4e55e5f73958c941ec3fac22469dec4d"}, {"name": "Siang-AppStore-63-ja-4.png", "size": 452930, "md5": "4a22695d0c49ac94062524f9c6530291"}, {"name": "Siang-AppStore-63-ja-5.png", "size": 406399, "md5": "53692a1ada999258aa80419e2c9da35f"}, {"name": "Siang-AppStore-63-ja-6.png", "size": 490411, "md5": "fdd25a46dae3de726781f71f73493b8d"}], "ko": [{"name": "Siang-AppStore-63-ko-1.png", "size": 387393, "md5": "9af87b36366b21396983280a4a0f6d33"}, {"name": "Siang-AppStore-63-ko-2.png", "size": 380308, "md5": "a2452a7db5d604daff3d5e302bc669ea"}, {"name": "Siang-AppStore-63-ko-3.png", "size": 319215, "md5": "b3f5a7910be7fa2fad968abe16e46f18"}, {"name": "Siang-AppStore-63-ko-4.png", "size": 400561, "md5": "5c0400a466fac9a9c3078702727c66e3"}, {"name": "Siang-AppStore-63-ko-5.png", "size": 352492, "md5": "03e80e940710fb647da8da82cf8e2e97"}, {"name": "Siang-AppStore-63-ko-6.png", "size": 452360, "md5": "40d47ab7d7db92484c811a69f16ee3e1"}], "ru": [{"name": "Siang-AppStore-63-ru-1.png", "size": 434891, "md5": "004cafd5dc10117eaffa8772e2044afb"}, {"name": "Siang-AppStore-63-ru-2.png", "size": 432730, "md5": "b995a38b626821cd775bfb5aa9b06782"}, {"name": "Siang-AppStore-63-ru-3.png", "size": 371456, "md5": "503b4dd4b4ca9559166cc7c5d3f4dd1a"}, {"name": "Siang-AppStore-63-ru-4.png", "size": 456188, "md5": "ba746fcf41dc64f887a4ff08393e4931"}, {"name": "Siang-AppStore-63-ru-5.png", "size": 401660, "md5": "9f8d0112ddc562dd2bbe547e86582f71"}, {"name": "Siang-AppStore-63-ru-6.png", "size": 523869, "md5": "37549f673792e8ace07b35510dfe437c"}], "zh-Hans": [{"name": "Siang-AppStore-63-zh-Hans-1.png", "size": 413044, "md5": "2e62dc51a880fb777e548ba76f062315"}, {"name": "Siang-AppStore-63-zh-Hans-2.png", "size": 396416, "md5": "368320acae66381c9af214d76b49c406"}, {"name": "Siang-AppStore-63-zh-Hans-3.png", "size": 339456, "md5": "6f9143d155c2e8cd817fbd0cf45edead"}, {"name": "Siang-AppStore-63-zh-Hans-4.png", "size": 443590, "md5": "61c0aa8006e69ab3f1a084783c238b5a"}, {"name": "Siang-AppStore-63-zh-Hans-5.png", "size": 372271, "md5": "6ba973b728ff9f8ee4702242f40e1ab2"}, {"name": "Siang-AppStore-63-zh-Hans-6.png", "size": 495118, "md5": "d6397dfeea9d7b33007fe6cbb8278e64"}], "es-MX": [{"name": "Siang-AppStore-63-es-ES-1.png", "size": 437768, "md5": "3fe140eca09a6aa2db241f4e96e07e84"}, {"name": "Siang-AppStore-63-es-ES-2.png", "size": 427448, "md5": "5d8a19c2715630ab18d71f4960050c1a"}, {"name": "Siang-AppStore-63-es-ES-3.png", "size": 376048, "md5": "2fa71902d4eea79d009f5d8272ae4b28"}, {"name": "Siang-AppStore-63-es-ES-4.png", "size": 465542, "md5": "b37b422e438f524a928213b310d0ab2f"}, {"name": "Siang-AppStore-63-es-ES-5.png", "size": 408610, "md5": "14e6aaa94d31c192741d8536dbb1fba5"}, {"name": "Siang-AppStore-63-es-ES-6.png", "size": 527562, "md5": "a64d4cc9c3a457005c36b7fe5c7b100d"}]};
const J = {Accept: 'application/json', 'Content-Type': 'application/json'};
const api = async (path, method = 'GET', body) => {
  const r = await fetch('/iris/v1/' + path, {method, headers: J, body: body && JSON.stringify(body)});
  const t = await r.text();
  if (!r.ok) throw new Error(method + ' ' + path + ' ' + r.status + ' ' + t.slice(0, 300));
  return t ? JSON.parse(t) : {};
};
const v = await api(`apps/${APP}/appStoreVersions?filter[versionString]=${VERSION}&include=appStoreVersionLocalizations`);
const locs = (v.included || []).filter(x => x.type === 'appStoreVersionLocalizations');
const report = [];
for (const [locale, files] of Object.entries(MANIFEST)) {
  const loc = locs.find(l => l.attributes.locale === locale);
  if (!loc) { report.push(locale + ': no localization'); continue; }
  const sets = await api(`appStoreVersionLocalizations/${loc.id}/appScreenshotSets?include=appScreenshots`);
  let set = (sets.data || []).find(s => s.attributes.screenshotDisplayType === TYPE);
  if (set && (set.relationships.appScreenshots.data || []).length) { report.push(locale + ': already has screenshots'); continue; }
  if (!set) set = (await api('appScreenshotSets', 'POST', {data: {type: 'appScreenshotSets',
      attributes: {screenshotDisplayType: TYPE},
      relationships: {appStoreVersionLocalization: {data: {type: 'appStoreVersionLocalizations', id: loc.id}}}}})).data;
  const srcDir = locale === 'es-MX' ? 'es-ES' : locale;
  for (const f of files) {
    const blob = await (await fetch(RAW + srcDir + '/' + f.name)).blob();
    if (blob.size !== f.size) throw new Error(f.name + ' size ' + blob.size + ' != ' + f.size);
    const shot = (await api('appScreenshots', 'POST', {data: {type: 'appScreenshots',
        attributes: {fileName: f.name.replace(srcDir, locale), fileSize: f.size},
        relationships: {appScreenshotSet: {data: {type: 'appScreenshotSets', id: set.id}}}}})).data;
    for (const op of shot.attributes.uploadOperations) {
      const h = {}; (op.requestHeaders || []).forEach(x => h[x.name] = x.value);
      const r = await fetch(op.url, {method: op.method, headers: h, body: blob.slice(op.offset, op.offset + op.length)});
      if (!r.ok) throw new Error('upload ' + f.name + ' ' + r.status);
    }
    await api('appScreenshots/' + shot.id, 'PATCH', {data: {type: 'appScreenshots', id: shot.id,
        attributes: {uploaded: true, sourceFileChecksum: f.md5}}});
  }
  report.push(locale + ': ' + files.length + ' uploaded');
}
report.join('\n')
