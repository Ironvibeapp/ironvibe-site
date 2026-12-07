// Relabels the footer Telegram link as "Telegram channel" (localized)
// on every locale home + privacy page and adds home.footerTelegramChannel
// to translations.json. The URL https://t.me/IronVibeapp already points
// at the channel — only the label changes.
import { readFileSync, writeFileSync, readdirSync, existsSync } from 'node:fs';
import { join } from 'node:path';

const LOCALES = ['en', 'ru', 'ar', 'de', 'es', 'fr', 'hi', 'it', 'pl', 'pt', 'uk', 'zh'];
const ROOT = join(import.meta.dirname, '..');

const LABELS = {
  en: 'Telegram channel', ru: 'Telegram-канал', ar: 'قناة تيليجرام', de: 'Telegram-Kanal',
  es: 'Canal de Telegram', fr: 'Chaîne Telegram', hi: 'Telegram चैनल', it: 'Canale Telegram',
  pl: 'Kanał Telegram', pt: 'Canal do Telegram', uk: 'Telegram-канал', zh: 'Telegram 频道'
};

const RE = /<a href="https:\/\/t\.me\/IronVibeapp"([^>]*)>Telegram<\/a>/;

for (const locale of LOCALES) {
  const label = LABELS[locale];
  for (const rel of ['index.html', 'privacy/index.html']) {
    const p = join(ROOT, locale, rel);
    if (!existsSync(p)) continue;
    let html = readFileSync(p, 'utf8');
    if (html.includes('footerTelegramChannel')) { console.log(`${locale}/${rel}: already`); continue; }
    if (!RE.test(html)) { console.log(`${locale}/${rel}: PATTERN NOT FOUND`); continue; }
    html = html.replace(RE, `<a href="https://t.me/IronVibeapp"$1 data-i18n="home.footerTelegramChannel">${label}</a>`);
    writeFileSync(p, html);
    console.log(`${locale}/${rel}: updated`);
  }

  const jp = join(ROOT, locale, 'translations.json');
  const json = JSON.parse(readFileSync(jp, 'utf8'));
  json.home.footerTelegramChannel = label;
  writeFileSync(jp, JSON.stringify(json, null, 2) + '\n');
  console.log(`${locale}: translations.json updated`);
}
