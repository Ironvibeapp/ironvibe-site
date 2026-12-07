// Adds a GitHub Releases button as the 4th store item on every locale
// home page and the home.githubAria key in translations.json.
// Usage: node tools/add-github-btn.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const LOCALES = ['en', 'ru', 'ar', 'de', 'es', 'fr', 'hi', 'it', 'pl', 'pt', 'uk', 'zh'];
const ROOT = join(import.meta.dirname, '..');

const ARIA = {
  en: 'Open IronVibe releases on GitHub',
  ru: 'Открыть релизы IronVibe на GitHub',
  ar: 'فتح إصدارات IronVibe على GitHub',
  de: 'IronVibe-Releases auf GitHub öffnen',
  es: 'Abrir las versiones de IronVibe en GitHub',
  fr: "Ouvrir les versions d'IronVibe sur GitHub",
  hi: 'GitHub पर IronVibe रिलीज़ खोलें',
  it: 'Apri le release di IronVibe su GitHub',
  pl: 'Otwórz wydania IronVibe na GitHub',
  pt: 'Abrir as versões do IronVibe no GitHub',
  uk: 'Відкрити релізи IronVibe на GitHub',
  zh: '在 GitHub 上打开 IronVibe 发布页'
};

const GH_ICON = '<svg class="iv-gh-icon" viewBox="0 0 24 24" aria-hidden="true" focusable="false" fill="currentColor"><path d="M12 .5C5.65.5.5 5.65.5 12c0 5.08 3.29 9.39 7.86 10.91.58.11.79-.25.79-.55v-2.15c-3.2.7-3.87-1.36-3.87-1.36-.52-1.33-1.28-1.68-1.28-1.68-1.04-.71.08-.7.08-.7 1.15.08 1.76 1.19 1.76 1.19 1.03 1.75 2.69 1.25 3.34.95.11-.74.4-1.25.72-1.53-2.55-.29-5.24-1.28-5.24-5.69 0-1.26.45-2.28 1.19-3.09-.12-.29-.52-1.46.11-3.05 0 0 .97-.31 3.17 1.18a11 11 0 0 1 5.78 0c2.2-1.49 3.17-1.18 3.17-1.18.63 1.59.23 2.76.11 3.05.74.81 1.19 1.83 1.19 3.09 0 4.42-2.7 5.39-5.26 5.68.41.36.78 1.06.78 2.14v3.17c0 .31.21.67.8.55A11.51 11.51 0 0 0 23.5 12C23.5 5.65 18.35.5 12 .5z"/></svg>';

// Matches the Telegram store item closing tag (hint span + </div>).
const TG_END = /(data-i18n="home\.telegramHint"[^<]*<\/span>\s*\n(\s*)<\/div>)/;

const ITEM = (aria) => `
                <div class="iv-store-item order-4">
                    <a href="https://github.com/Ironvibeapp/ironvibe-site/releases" target="_blank" rel="noopener noreferrer" class="iv-gh-btn text-sm md:text-[0.95rem] transition-all focus:outline-none focus-visible:ring-2 focus-visible:ring-[color:var(--iv-ring)]" data-i18n-aria="home.githubAria">
                        ${GH_ICON}
                        <span>GITHUB</span>
                    </a>
                    <span class="iv-store-hint iv-text-soft" data-i18n="home.footerReleases">Releases</span>
                </div>`;

for (const locale of LOCALES) {
  const p = join(ROOT, locale, 'index.html');
  let html = readFileSync(p, 'utf8');

  if (!html.includes('iv-gh-btn')) {
    if (!html.includes('class="iv-store-row"')) throw new Error(`${locale}: store row not found`);
    html = html.replace('class="iv-store-row"', 'class="iv-store-row iv-store-row--quad"');
    const m = html.match(TG_END);
    if (!m) throw new Error(`${locale}: telegram item end not found`);
    html = html.replace(TG_END, `$1${ITEM(ARIA[locale])}`);
    writeFileSync(p, html);
    console.log(`${locale}: html updated`);
  } else {
    console.log(`${locale}: html already has github button`);
  }

  const jp = join(ROOT, locale, 'translations.json');
  const json = JSON.parse(readFileSync(jp, 'utf8'));
  if (!json.home.githubAria) {
    json.home.githubAria = ARIA[locale];
    writeFileSync(jp, JSON.stringify(json, null, 2) + '\n');
  }
  console.log(`${locale}: translations.json ok`);
}
