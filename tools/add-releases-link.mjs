// Adds a "Releases" link after "Source code" in every footer link row
// (locale index.html + locale privacy/index.html) and a home.footerReleases
// key in each translations.json.
import { readFileSync, writeFileSync, readdirSync, existsSync } from 'node:fs';
import { join } from 'node:path';

const LOCALES = ['en', 'ru', 'ar', 'de', 'es', 'fr', 'hi', 'it', 'pl', 'pt', 'uk', 'zh'];
const ROOT = join(import.meta.dirname, '..');

const LABELS = {
  en: 'Releases', ru: 'Релизы', ar: 'الإصدارات', de: 'Releases',
  es: 'Versiones', fr: 'Versions', hi: 'रिलीज़', it: 'Release',
  pl: 'Wydania', pt: 'Versões', uk: 'Релізи', zh: '发布'
};

const RE = /([ \t]*)<a href="https:\/\/github\.com\/Ironvibeapp\/ironvibe-site"[^>]*>[\s\S]*?<\/a>\s*\n[ \t]*<span aria-hidden="true">·<\/span>\s*\n([ \t]*)<a href="https:\/\/t\.me\/IronVibeapp"/;

for (const locale of LOCALES) {
  const label = LABELS[locale];
  for (const rel of ['index.html', 'privacy/index.html']) {
    const p = join(ROOT, locale, rel);
    if (!existsSync(p)) continue;
    let html = readFileSync(p, 'utf8');
    if (html.includes('ironvibe-site/releases')) { console.log(`${locale}/${rel}: already`); continue; }
    const m = html.match(RE);
    if (!m) { console.log(`${locale}/${rel}: PATTERN NOT FOUND`); continue; }
    const indent = m[2];
    const link = `${indent}<a href="https://github.com/Ironvibeapp/ironvibe-site/releases" target="_blank" rel="noopener noreferrer" class="iv-muted-link transition-colors" data-i18n="home.footerReleases">${label}</a>\n${indent}<span aria-hidden="true">·</span>\n`;
    html = html.replace(RE, (whole, _i1, i2) => whole.replace(`${i2}<a href="https://t.me/IronVibeapp"`, link + `${i2}<a href="https://t.me/IronVibeapp"`));
    writeFileSync(p, html);
    console.log(`${locale}/${rel}: link added`);
  }

  const jp = join(ROOT, locale, 'translations.json');
  const json = JSON.parse(readFileSync(jp, 'utf8'));
  json.home.footerReleases = label;
  writeFileSync(jp, JSON.stringify(json, null, 2) + '\n');
  console.log(`${locale}: translations.json updated`);
}
