// One-off generator: injects a localized FAQ section + FAQPage JSON-LD into
// each locale index.html and merges faq* keys into translations.json.
// Usage: node tools/build-faq.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const LOCALES = ['en', 'ru', 'ar', 'de', 'es', 'fr', 'hi', 'it', 'pl', 'pt', 'uk', 'zh'];
const ROOT = join(import.meta.dirname, '..');

const T = {
en: {
  faqTitle: 'FAQ',
  faqQ: [
    'How do I install the APK?',
    'Can I use IronVibe on iPhone?',
    'How much does IronVibe cost?',
    'Does the app collect my data?',
    'Who is IronVibe for?',
    'Does it work without internet?',
    'Can I back up my data?',
    'Is the source code open?'
  ],
  faqA: [
    'Tap <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> on this page (or get it on Google Play). Open the file and allow the install when Android asks — no root or PC needed. The file is about 55 MB.',
    'The app itself is Android-only, but on iPhone you can use IronVibe as a <a href="https://t.me/IronVibeapp_bot">Telegram Mini App</a> — the same workout log, running inside Telegram on iOS and Android.',
    'Nothing. IronVibe is completely free — no subscriptions, no in-app purchases, no paid tiers, no ads. Donations are optional and only keep the project alive; the app has no paid features and never will.',
    'No. There is no account, no analytics, no advertising SDKs and no crash reporting — the app ships without a single tracking library. Your workouts live only on your device, and the full source code is public on <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a>, so you can verify it yourself.',
    'For athletes who want a simple, honest workout log — sets, reps, weights, 1RM and progress — and for coaches who train any number of clients. Each client gets their own history, progress and favorites, even offline.',
    'Yes, completely. Logging sets, the rest timer, history and stats need no internet and no account. The network is used only when you open an external link yourself or export a backup file.',
    'Yes. Your history, favorites and muscle tags fit into a single file you can export and import anytime — from the backup section inside the app.',
    'Yes — IronVibe is MIT-licensed open source. The Flutter app and this website live in the same public <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub repository</a>. You can read the code, build the app yourself, or report issues.'
  ]
},
ru: {
  faqTitle: 'Частые вопросы',
  faqQ: [
    'Как установить APK?',
    'Работает ли IronVibe на iPhone?',
    'Сколько стоит IronVibe?',
    'Собирает ли приложение мои данные?',
    'Для кого IronVibe?',
    'Работает ли оно без интернета?',
    'Можно ли сделать резервную копию данных?',
    'Открыт ли исходный код?'
  ],
  faqA: [
    'Нажмите <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> на этой странице (или скачайте из Google Play). Откройте файл и разрешите установку, когда Android спросит — root и компьютер не нужны. Файл весит около 55 МБ.',
    'Само приложение — только для Android, но на iPhone IronVibe доступен как <a href="https://t.me/IronVibeapp_bot">Mini App в Telegram</a> — тот же дневник тренировок, работает в Telegram на iOS и Android.',
    'Ничего. IronVibe полностью бесплатен — без подписок, покупок внутри приложения, платных тарифов и рекламы. Донаты добровольны и лишь поддерживают проект; платных функций в приложении нет и не будет.',
    'Нет. Нет аккаунта, аналитики, рекламных SDK и сбора краш-отчётов. История тренировок хранится только на вашем устройстве, а исходный код открыт на <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> — можно проверить самому.',
    'Для атлетов, которым нужен простой и честный дневник тренировок — подходы, повторы, веса, 1ПМ и прогресс — и для тренеров, которые ведут любое количество клиентов. У каждого клиента своя история, прогресс и избранное.',
    'Да, полностью. Запись подходов, таймеры, история и статистика не требуют ни сети, ни аккаунта. Сеть нужна только когда вы сами открываете внешнюю ссылку или экспортируете файл бэкапа.',
    'Да. История, избранное и метки мышц помещаются в один файл, который можно экспортировать и импортировать в любой момент — в разделе бэкапа приложения.',
    'Да — IronVibe распространяется по лицензии MIT. Flutter-приложение и этот сайт лежат в одном публичном <a href="https://github.com/Ironvibeapp/ironvibe-site">репозитории на GitHub</a>. Можно читать код, собирать приложение самому или сообщать об ошибках.'
  ]
},
ar: {
  faqTitle: 'الأسئلة الشائعة',
  faqQ: [
    'كيف أثبّت ملف APK؟',
    'هل يعمل IronVibe على iPhone؟',
    'كم تكلفة IronVibe؟',
    'هل يجمع التطبيق بياناتي؟',
    'لمن صُمم IronVibe؟',
    'هل يعمل بدون إنترنت؟',
    'هل يمكنني أخذ نسخة احتياطية من بياناتي؟',
    'هل الكود المصدري مفتوح؟'
  ],
  faqA: [
    'اضغط على <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> في هذه الصفحة (أو حمّله من Google Play). افتح الملف واسمح بالتثبيت عندما يطلب Android — لا حاجة إلى root أو كمبيوتر. حجم الملف نحو 55 ميغابايت.',
    'التطبيق نفسه لأندرويد فقط، لكن على iPhone يمكنك استخدام IronVibe عبر <a href="https://t.me/IronVibeapp_bot">Mini App في تيليجرام</a> — نفس سجل التمارين، ويعمل داخل تيليجرام على iOS وأندرويد.',
    'لا شيء. IronVibe مجاني تمامًا — بلا اشتراكات أو مشتريات داخل التطبيق أو خطط مدفوعة أو إعلانات. التبرعات اختيارية وتدعم المشروع فقط؛ التطبيق لا يحتوي ميزات مدفوعة ولن يحتويها أبدًا.',
    'لا. لا حساب ولا تحليلات ولا حزم إعلانية ولا تقارير أعطال. تمارينك تبقى على جهازك فقط، والكود المصدري الكامل عام على <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> — يمكنك التحقق بنفسك.',
    'للرياضيين الذين يريدون سجل تمارين بسيطًا وصادقًا — المجموعات والتكرارات والأوزان وأقصى وزن 1RM والتقدم — وللمدربين الذين يديرون أي عدد من العملاء. لكل عميل سجلّه وتقدّمه ومفضلاته.',
    'نعم، بالكامل. تسجيل المجموعات والمؤقتات والسجل والإحصائيات لا يتطلب إنترنتًا ولا حسابًا. تُستخدم الشبكة فقط عندما تفتح أنت رابطًا خارجيًا أو تصدّر ملف نسخة احتياطية.',
    'نعم. السجل والمفضلة ووسوم العضلات تتسع في ملف واحد يمكنك تصديره واستيراده في أي وقت — من قسم النسخ الاحتياطي في التطبيق.',
    'نعم — IronVibe مفتوح المصدر برخصة MIT. تطبيق Flutter وهذا الموقع في <a href="https://github.com/Ironvibeapp/ironvibe-site">مستودع GitHub العام</a> نفسه. يمكنك قراءة الكود أو بناء التطبيق بنفسك أو الإبلاغ عن المشكلات.'
  ]
},
de: {
  faqTitle: 'Häufige Fragen',
  faqQ: [
    'Wie installiere ich die APK?',
    'Funktioniert IronVibe auf dem iPhone?',
    'Was kostet IronVibe?',
    'Sammelt die App meine Daten?',
    'Für wen ist IronVibe?',
    'Funktioniert es offline?',
    'Kann ich meine Daten sichern?',
    'Ist der Quellcode offen?'
  ],
  faqA: [
    'Tippe auf dieser Seite auf <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> (oder lade sie bei Google Play). Öffne die Datei und erlaube die Installation, wenn Android fragt — Root oder PC nicht nötig. Die Datei ist etwa 55 MB groß.',
    'Die App selbst ist nur für Android, aber auf dem iPhone kannst du IronVibe als <a href="https://t.me/IronVibeapp_bot">Telegram Mini App</a> nutzen — dasselbe Trainingstagebuch, läuft in Telegram auf iOS und Android.',
    'Nichts. IronVibe ist komplett kostenlos — keine Abos, keine In-App-Käufe, keine kostenpflichtigen Tarife, keine Werbung. Spenden sind freiwillig und halten das Projekt am Leben; die App hat keine kostenpflichtigen Funktionen und wird nie welche haben.',
    'Nein. Es gibt kein Konto, keine Analytics, keine Werbe-SDKs und kein Crash-Reporting. Deine Workouts bleiben nur auf deinem Gerät, und der vollständige Quellcode ist auf <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> öffentlich — du kannst es selbst prüfen.',
    'Für Sportler, die ein einfaches, ehrliches Trainingstagebuch wollen — Sätze, Wiederholungen, Gewichte, 1RM und Fortschritt — und für Trainer, die beliebig viele Klienten betreuen. Jeder Klient hat eigene Historie, Fortschritt und Favoriten.',
    'Ja, vollständig. Sätze eintragen, Timer, Historie und Statistiken brauchen weder Internet noch Konto. Das Netzwerk wird nur genutzt, wenn du selbst einen externen Link öffnest oder eine Backup-Datei exportierst.',
    'Ja. Historie, Favoriten und Muskel-Tags passen in eine einzige Datei, die du jederzeit exportieren und importieren kannst — im Backup-Bereich der App.',
    'Ja — IronVibe ist Open Source unter MIT-Lizenz. Die Flutter-App und diese Website liegen im selben öffentlichen <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub-Repository</a>. Du kannst den Code lesen, die App selbst bauen oder Issues melden.'
  ]
},
es: {
  faqTitle: 'Preguntas frecuentes',
  faqQ: [
    '¿Cómo instalo el APK?',
    '¿Funciona IronVibe en iPhone?',
    '¿Cuánto cuesta IronVibe?',
    '¿La app recopila mis datos?',
    '¿Para quién es IronVibe?',
    '¿Funciona sin internet?',
    '¿Puedo hacer una copia de seguridad?',
    '¿El código fuente es abierto?'
  ],
  faqA: [
    'Toca <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> en esta página (o descárgala en Google Play). Abre el archivo y permite la instalación cuando Android lo pida — sin root ni PC. El archivo pesa unos 55 MB.',
    'La app en sí es solo para Android, pero en iPhone puedes usar IronVibe como <a href="https://t.me/IronVibeapp_bot">Mini App de Telegram</a> — el mismo diario de entrenamientos, funciona en Telegram en iOS y Android.',
    'Nada. IronVibe es completamente gratis — sin suscripciones, compras dentro de la app, planes de pago ni anuncios. Las donaciones son opcionales y solo mantienen vivo el proyecto; la app no tiene funciones de pago y nunca las tendrá.',
    'No. No hay cuenta, ni analítica, ni SDKs de publicidad ni informes de errores. Tus entrenamientos viven solo en tu dispositivo, y el código fuente completo es público en <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> — puedes verificarlo tú mismo.',
    'Para atletas que quieren un diario de entrenamientos simple y honesto — series, repeticiones, pesos, 1RM y progreso — y para entrenadores que llevan cualquier número de clientes. Cada cliente tiene su propio historial, progreso y favoritos.',
    'Sí, por completo. Registrar series, temporizadores, historial y estadísticas no requieren internet ni cuenta. La red solo se usa cuando abres tú mismo un enlace externo o exportas un archivo de copia.',
    'Sí. El historial, los favoritos y las etiquetas musculares caben en un solo archivo que puedes exportar e importar cuando quieras — en la sección de copia de seguridad de la app.',
    'Sí — IronVibe es software libre con licencia MIT. La app en Flutter y este sitio están en el mismo <a href="https://github.com/Ironvibeapp/ironvibe-site">repositorio público de GitHub</a>. Puedes leer el código, compilar la app tú mismo o reportar problemas.'
  ]
},
fr: {
  faqTitle: 'FAQ',
  faqQ: [
    "Comment installer l'APK ?",
    'IronVibe fonctionne-t-il sur iPhone ?',
    'Combien coûte IronVibe ?',
    "L'app collecte-t-elle mes données ?",
    "À qui s'adresse IronVibe ?",
    "Ça marche sans internet ?",
    'Puis-je sauvegarder mes données ?',
    'Le code source est-il ouvert ?'
  ],
  faqA: [
    "Touchez <a href=\"https://ironvibe.app/IronVibe-release.apk\">DOWNLOAD APK</a> sur cette page (ou récupérez-la sur Google Play). Ouvrez le fichier et autorisez l'installation quand Android le demande — ni root ni PC requis. Le fichier fait environ 55 Mo.",
    "L'app elle-même est réservée à Android, mais sur iPhone vous pouvez utiliser IronVibe via la <a href=\"https://t.me/IronVibeapp_bot\">Mini App Telegram</a> — le même journal d'entraînement, qui fonctionne dans Telegram sur iOS et Android.",
    "Rien. IronVibe est entièrement gratuit — pas d'abonnement, d'achat intégré, de formule payante ni de publicité. Les dons sont facultatifs et ne font que soutenir le projet ; l'app n'a aucune fonction payante et n'en aura jamais.",
    "Non. Pas de compte, pas d'analytique, pas de SDK publicitaires ni de rapport de crash. Vos entraînements restent sur votre appareil, et le code source complet est public sur <a href=\"https://github.com/Ironvibeapp/ironvibe-site\">GitHub</a> — vous pouvez le vérifier vous-même.",
    "Aux athlètes qui veulent un journal d'entraînement simple et honnête — séries, répétitions, charges, 1RM et progression — et aux coachs qui suivent un nombre illimité de clients. Chaque client a son propre historique, sa progression et ses favoris.",
    "Oui, totalement. Saisir des séries, le minuteur, l'historique et les stats ne demandent ni connexion ni compte. Le réseau n'est utilisé que lorsque vous ouvrez vous-même un lien externe ou exportez une sauvegarde.",
    "Oui. L'historique, les favoris et les tags musculaires tiennent dans un seul fichier que vous pouvez exporter et importer à tout moment — dans la section sauvegarde de l'app.",
    "Oui — IronVibe est open source sous licence MIT. L'app Flutter et ce site sont dans le même <a href=\"https://github.com/Ironvibeapp/ironvibe-site\">dépôt public GitHub</a>. Vous pouvez lire le code, compiler l'app vous-même ou signaler des problèmes."
  ]
},
hi: {
  faqTitle: 'अक्सर पूछे जाने वाले प्रश्न',
  faqQ: [
    'APK कैसे इंस्टॉल करूं?',
    'क्या IronVibe iPhone पर चलता है?',
    'IronVibe की कीमत कितनी है?',
    'क्या ऐप मेरा डेटा इकट्ठा करता है?',
    'IronVibe किसके लिए है?',
    'क्या यह बिना इंटरनेट के चलता है?',
    'क्या मैं अपना डेटा बैकअप कर सकता हूँ?',
    'क्या सोर्स कोड ओपन है?'
  ],
  faqA: [
    'इस पेज पर <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> पर टैप करें (या Google Play से लें)। फ़ाइल खोलें और Android कहे तो इंस्टॉल की अनुमति दें — न root न PC चाहिए। फ़ाइल लगभग 55 MB की है।',
    'ऐप खुद सिर्फ Android के लिए है, लेकिन iPhone पर आप IronVibe को <a href="https://t.me/IronVibeapp_bot">Telegram Mini App</a> के रूप में इस्तेमाल कर सकते हैं — वही वर्कआउट लॉग, iOS और Android दोनों पर Telegram में चलता है।',
    'कुछ नहीं। IronVibe पूरी तरह मुफ़्त है — न सब्सक्रिप्शन, न इन-ऐप खरीदारी, न पेड प्लान, न विज्ञापन। डोनेशन वैकल्पिक हैं और सिर्फ़ प्रोजेक्ट चलाते हैं; ऐप में कोई पेड फ़ीचर नहीं है और कभी नहीं होगा।',
    'नहीं। न खाता, न एनालिटिक्स, न विज्ञापन SDK, न क्रैश रिपोर्टिंग। आपकी ट्रेनिंग सिर्फ़ आपके डिवाइस पर रहती है, और पूरा सोर्स कोड <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> पर सार्वजनिक है — आप खुद जाँच सकते हैं।',
    'उन एथलीट्स के लिए जो सरल और ईमानदार वर्कआउट लॉग चाहते हैं — सेट, रेप्स, वज़न, 1RM और प्रगति — और उन कोचों के लिए जो कितने भी क्लाइंट संभालते हैं। हर क्लाइंट का अपना इतिहास, प्रगति और पसंदीदा होता है।',
    'हाँ, पूरी तरह। सेट लिखना, टाइमर, इतिहास और आँकड़े — न इंटरनेट चाहिए, न खाता। नेटवर्क सिर्फ़ तब उपयोग होता है जब आप खुद बाहरी लिंक खोलते हैं या बैकअप फ़ाइल एक्सपोर्ट करते हैं।',
    'हाँ। इतिहास, पसंदीदा और मसल टैग एक ही फ़ाइल में समाते हैं जिसे आप कभी भी एक्सपोर्ट और इम्पोर्ट कर सकते हैं — ऐप के बैकअप सेक्शन से।',
    'हाँ — IronVibe MIT लाइसेंस के साथ ओपन सोर्स है। Flutter ऐप और यह वेबसाइट उसी सार्वजनिक <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub रिपॉज़िटरी</a> में हैं। आप कोड पढ़ सकते हैं, ऐप खुद बना सकते हैं या समस्याएँ रिपोर्ट कर सकते हैं।'
  ]
},
it: {
  faqTitle: 'Domande frequenti',
  faqQ: [
    "Come installo l'APK?",
    'IronVibe funziona su iPhone?',
    'Quanto costa IronVibe?',
    "L'app raccoglie i miei dati?",
    'Per chi è IronVibe?',
    'Funziona senza internet?',
    'Posso fare un backup dei miei dati?',
    'Il codice sorgente è aperto?'
  ],
  faqA: [
    'Tocca <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> in questa pagina (o scaricala da Google Play). Apri il file e consenti l\'installazione quando Android lo chiede — niente root né PC. Il file pesa circa 55 MB.',
    "L'app vera e propria è solo per Android, ma su iPhone puoi usare IronVibe come <a href=\"https://t.me/IronVibeapp_bot\">Mini App di Telegram</a> — lo stesso diario degli allenamenti, funziona in Telegram su iOS e Android.",
    "Niente. IronVibe è completamente gratis — niente abbonamenti, acquisti in-app, piani a pagamento né pubblicità. Le donazioni sono facoltative e servono solo a sostenere il progetto; l'app non ha funzioni a pagamento e non le avrà mai.",
    'No. Niente account, niente analytics, niente SDK pubblicitari né crash reporting. I tuoi allenamenti restano solo sul dispositivo, e il codice sorgente completo è pubblico su <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> — puoi verificarlo tu stesso.',
    "Per gli atleti che vogliono un diario degli allenamenti semplice e onesto — serie, ripetizioni, pesi, 1RM e progressi — e per i coach che seguono un numero illimitato di clienti. Ogni cliente ha la propria cronologia, i propri progressi e i preferiti.",
    'Sì, completamente. Registrare serie, timer, cronologia e statistiche non richiede internet né account. La rete viene usata solo quando apri tu stesso un link esterno o esporti un file di backup.',
    "Sì. Cronologia, preferiti e tag muscolari stanno in un unico file che puoi esportare e importare quando vuoi — nella sezione backup dell'app.",
    'Sì — IronVibe è open source con licenza MIT. L\'app Flutter e questo sito sono nello stesso <a href="https://github.com/Ironvibeapp/ironvibe-site">repository pubblico su GitHub</a>. Puoi leggere il codice, compilare l\'app da solo o segnalare problemi.'
  ]
},
pl: {
  faqTitle: 'Najczęstsze pytania',
  faqQ: [
    'Jak zainstalować APK?',
    'Czy IronVibe działa na iPhonie?',
    'Ile kosztuje IronVibe?',
    'Czy aplikacja zbiera moje dane?',
    'Dla kogo jest IronVibe?',
    'Czy działa bez internetu?',
    'Czy mogę zrobić kopię zapasową danych?',
    'Czy kod źródłowy jest otwarty?'
  ],
  faqA: [
    'Dotknij <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> na tej stronie (albo pobierz ją z Google Play). Otwórz plik i zezwól na instalację, gdy Android o to poprosi — bez roota i komputera. Plik waży około 55 MB.',
    'Sama aplikacja jest tylko na Androida, ale na iPhonie możesz używać IronVibe jako <a href="https://t.me/IronVibeapp_bot">Mini App w Telegramie</a> — ten sam dziennik treningowy, działa w Telegramie na iOS i Androidzie.',
    'Nic. IronVibe jest całkowicie darmowy — bez subskrypcji, zakupów w aplikacji, płatnych planów i reklam. Darowizny są dobrowolne i tylko podtrzymują projekt; aplikacja nie ma płatnych funkcji i nigdy ich nie będzie.',
    'Nie. Brak konta, analityki, SDK reklamowych i raportowania awarii. Twoje treningi zostają tylko na urządzeniu, a pełny kod źródłowy jest publiczny na <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> — możesz to sam sprawdzić.',
    'Dla sportowców, którzy chcą prostego i uczciwego dziennika treningów — serie, powtórzenia, ciężary, 1RM i postępy — oraz dla trenerów prowadzących dowolną liczbę podopiecznych. Każdy podopieczny ma własną historię, postępy i ulubione ćwiczenia.',
    'Tak, w pełni. Zapisywanie serii, timery, historia i statystyki nie wymagają internetu ani konta. Sieć jest używana tylko wtedy, gdy sam otworzysz zewnętrzny link lub wyeksportujesz plik kopii zapasowej.',
    'Tak. Historia, ulubione i tagi mięśni mieszczą się w jednym pliku, który możesz eksportować i importować w każdej chwili — w sekcji kopii zapasowych aplikacji.',
    'Tak — IronVibe jest open source na licencji MIT. Aplikacja Flutter i ta strona są w tym samym publicznym <a href="https://github.com/Ironvibeapp/ironvibe-site">repozytorium na GitHub</a>. Możesz czytać kod, sam budować aplikację albo zgłaszać problemy.'
  ]
},
pt: {
  faqTitle: 'Perguntas frequentes',
  faqQ: [
    'Como instalo o APK?',
    'O IronVibe funciona no iPhone?',
    'Quanto custa o IronVibe?',
    'O app coleta meus dados?',
    'Para quem é o IronVibe?',
    'Funciona sem internet?',
    'Posso fazer backup dos meus dados?',
    'O código-fonte é aberto?'
  ],
  faqA: [
    'Toque em <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> nesta página (ou baixe na Google Play). Abra o arquivo e permita a instalação quando o Android pedir — sem root nem PC. O arquivo tem cerca de 55 MB.',
    'O app em si é só para Android, mas no iPhone você pode usar o IronVibe como <a href="https://t.me/IronVibeapp_bot">Mini App do Telegram</a> — o mesmo diário de treinos, funciona no Telegram no iOS e Android.',
    'Nada. O IronVibe é totalmente grátis — sem assinaturas, compras no app, planos pagos ou anúncios. Doações são opcionais e apenas mantêm o projeto vivo; o app não tem recursos pagos e nunca terá.',
    'Não. Sem conta, sem analítica, sem SDKs de publicidade e sem relatórios de falhas. Seus treinos ficam só no seu dispositivo, e o código-fonte completo é público no <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> — você pode verificar.',
    'Para atletas que querem um diário de treinos simples e honesto — séries, repetições, pesos, 1RM e progresso — e para treinadores que acompanham qualquer número de clientes. Cada cliente tem seu próprio histórico, progresso e favoritos.',
    'Sim, totalmente. Registrar séries, timers, histórico e estatísticas não exigem internet nem conta. A rede só é usada quando você mesmo abre um link externo ou exporta um arquivo de backup.',
    'Sim. Histórico, favoritos e tags musculares cabem em um único arquivo que você pode exportar e importar quando quiser — na seção de backup do app.',
    'Sim — o IronVibe é open source com licença MIT. O app Flutter e este site estão no mesmo <a href="https://github.com/Ironvibeapp/ironvibe-site">repositório público no GitHub</a>. Você pode ler o código, compilar o app sozinho ou reportar problemas.'
  ]
},
uk: {
  faqTitle: 'Часті питання',
  faqQ: [
    'Як встановити APK?',
    'Чи працює IronVibe на iPhone?',
    'Скільки коштує IronVibe?',
    'Чи збирає застосунок мої дані?',
    'Для кого IronVibe?',
    'Чи працює без інтернету?',
    'Чи можна зробити резервну копію даних?',
    'Чи відкритий вихідний код?'
  ],
  faqA: [
    'Торкніться <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a> на цій сторінці (або завантажте з Google Play). Відкрийте файл і дозвольте встановлення, коли Android запитає — root і комп\'ютер не потрібні. Файл важить близько 55 МБ.',
    'Сам застосунок — лише для Android, але на iPhone IronVibe доступний як <a href="https://t.me/IronVibeapp_bot">Mini App у Telegram</a> — той самий щоденник тренувань, працює в Telegram на iOS і Android.',
    'Нічого. IronVibe повністю безкоштовний — без підписок, покупок у застосунку, платних тарифів і реклами. Донати добровільні й лише підтримують проєкт; платних функцій у застосунку немає і не буде.',
    'Ні. Немає акаунта, аналітики, рекламних SDK і звітів про збої. Історія тренувань зберігається лише на вашому пристрої, а вихідний код відкритий на <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> — можна перевірити самому.',
    'Для атлетів, яким потрібен простий і чесний щоденник тренувань — підходи, повтори, ваги, 1ПМ і прогрес — і для тренерів, які ведуть будь-яку кількість клієнтів. У кожного клієнта власна історія, прогрес і обране.',
    'Так, повністю. Запис підходів, таймери, історія та статистика не потребують ні мережі, ні акаунта. Мережа використовується лише коли ви самі відкриваєте зовнішнє посилання або експортуєте файл резервної копії.',
    'Так. Історія, обране та мітки м\'язів вміщуються в один файл, який можна експортувати й імпортувати будь-коли — у розділі резервного копіювання застосунку.',
    'Так — IronVibe поширюється за ліцензією MIT. Flutter-застосунок і цей сайт лежать в одному публічному <a href="https://github.com/Ironvibeapp/ironvibe-site">репозиторії на GitHub</a>. Можна читати код, збирати застосунок самому або повідомляти про помилки.'
  ]
},
zh: {
  faqTitle: '常见问题',
  faqQ: [
    '如何安装 APK？',
    'IronVibe 能在 iPhone 上用吗？',
    'IronVibe 多少钱？',
    '应用会收集我的数据吗？',
    'IronVibe 适合谁？',
    '离线能用吗？',
    '我可以备份数据吗？',
    '源代码开放吗？'
  ],
  faqA: [
    '点击本页的 <a href="https://ironvibe.app/IronVibe-release.apk">DOWNLOAD APK</a>（或从 Google Play 获取）。打开文件，Android 询问时允许安装即可——无需 root 或电脑。文件约 55 MB。',
    '应用本身仅支持 Android，但在 iPhone 上你可以通过 <a href="https://t.me/IronVibeapp_bot">Telegram 小程序</a> 使用 IronVibe——同样的训练日志，在 iOS 和 Android 的 Telegram 中都能运行。',
    '免费。IronVibe 完全免费——没有订阅、应用内购买、付费套餐或广告。捐赠纯属自愿，只为支持项目；应用没有任何付费功能，也永远不会有。',
    '不会。没有账号、没有分析、没有广告 SDK、没有崩溃上报。你的训练记录只保存在设备上，完整源代码在 <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub</a> 上公开——你可以自己验证。',
    '适合想要简单诚实训练日志的运动员——组数、次数、重量、1RM 和进度——也适合管理任意数量学员的教练。每位学员都有自己的历史、进度和收藏。',
    '可以，完全离线。记录组数、计时器、历史和统计都不需要网络和账号。只有当你自己打开外部链接或导出备份文件时才会联网。',
    '可以。历史记录、收藏和肌群标签都能装进一个文件，你可以随时导出和导入——在应用的备份板块里。',
    '开放。IronVibe 采用 MIT 许可证开源。Flutter 应用和这个网站都在同一个公开的 <a href="https://github.com/Ironvibeapp/ironvibe-site">GitHub 仓库</a>中。你可以阅读代码、自己编译应用或提交问题。'
  ]
}
};

const SECTION_ANCHOR = '    <section class="py-12 px-4 iv-section-footer border-t">';

function faqSection(t) {
  const items = t.faqQ.map((q, i) => `
            <details class="iv-faq-item">
                <summary data-i18n="home.faqQ${i + 1}">${q}</summary>
                <div class="iv-faq-answer iv-prose" data-i18n-html="home.faqA${i + 1}">${t.faqA[i]}</div>
            </details>`).join('');
  return `    <section class="py-16 px-4 iv-section-tint iv-border-y">
        <div class="max-w-3xl mx-auto">
            <h2 class="text-3xl md:text-4xl font-bold text-center mb-10 steel-text" data-i18n="home.faqTitle">${t.faqTitle}</h2>
            <div class="iv-faq-list">${items}
            </div>
        </div>
    </section>

`;
}

function stripTags(html) {
  return html.replace(/<[^>]+>/g, '');
}

function jsonLd(t, locale) {
  const mainEntity = t.faqQ.map((q, i) => ({
    '@type': 'Question',
    name: q,
    acceptedAnswer: { '@type': 'Answer', text: stripTags(t.faqA[i]) }
  }));
  const data = {
    '@context': 'https://schema.org',
    '@type': 'FAQPage',
    inLanguage: locale,
    mainEntity
  };
  return `    <script type="application/ld+json">\n    ${JSON.stringify(data)}\n    </script>\n`;
}

for (const locale of LOCALES) {
  const t = T[locale];
  const dir = join(ROOT, locale);

  // 1. index.html: insert FAQ section + JSON-LD
  const htmlPath = join(dir, 'index.html');
  let html = readFileSync(htmlPath, 'utf8');
  if (html.includes('iv-faq-list')) {
    console.log(`${locale}: FAQ already present, skipping html`);
  } else {
    if (!html.includes(SECTION_ANCHOR)) throw new Error(`${locale}: anchor not found`);
    html = html.replace(SECTION_ANCHOR, faqSection(t) + SECTION_ANCHOR);
    html = html.replace('</head>', jsonLd(t, locale) + '</head>');
    writeFileSync(htmlPath, html);
    console.log(`${locale}: html updated`);
  }

  // 2. translations.json: merge faq keys under home
  const jsonPath = join(dir, 'translations.json');
  const json = JSON.parse(readFileSync(jsonPath, 'utf8'));
  json.home.faqTitle = t.faqTitle;
  t.faqQ.forEach((q, i) => {
    json.home[`faqQ${i + 1}`] = q;
    json.home[`faqA${i + 1}`] = t.faqA[i];
  });
  writeFileSync(jsonPath, JSON.stringify(json, null, 2) + '\n');
  console.log(`${locale}: translations.json updated`);
}
