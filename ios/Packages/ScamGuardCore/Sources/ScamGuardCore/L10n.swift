import Foundation

/// UI strings in Russian, Kazakh and English. The app switches language at runtime
/// (Settings → Language), so strings live here instead of .strings files.
public enum L10n {
    public enum Key: String, CaseIterable, Sendable {
        // Tabs
        case tabCheck, tabHistory, tabProtection, tabLearn, tabSettings
        // Check
        case checkTitle, checkPlaceholder, checkButton, paste, scanScreenshot, clear, examples
        case linkCheck, linkPlaceholder, linkButton, linkOfficial, linkUnknown, recognizing, nothingRecognized
        case clipboardEmpty, senderOptional
        // Verdict
        case verdictScam, verdictSuspicious, verdictSafe, risk, whyTitle, whatToDo
        case adviceScam, adviceSuspicious, adviceSafe, addToBlocklist, added, alreadyAdded, shareWarning
        case noSignals, typeTitle, shareWarningText
        // Scam types
        case type_bank_security, type_prize_payout, type_delivery, type_hijacked_account, type_investment, type_other
        // History
        case historyTitle, historyEmpty, statsChecked, statsScam, statsSuspicious, last7, filterAll, deleteAll
        case deleteAllConfirm, src_manual, src_clipboard, src_screenshot, src_share, src_shortcut, src_link
        case byType, anonymisedNote
        // Protection
        case protTitle, protIntro, iosLimit, openSettings, stepsTitle, howItWorks
        case smsTitle, smsDesc, smsSteps
        case autoTitle, autoDesc, autoSteps, openShortcuts
        case callsTitle, callsDesc, callsSteps
        case safariTitle, safariDesc, safariSteps
        case shareTitle, shareDesc, shareSteps
        case statusOn, statusOff, statusUnknown
        case blocklistTitle, blocklistAdd, blocklistPlaceholder, blocklistEmpty, blocklistInvalid, blocklistNote
        case syncExtensions, synced
        // Learn
        case learnTitle, quizTitle, quizQuestion, quizScam, quizSafe, quizCorrect, quizWrong, quizScore, next, restart
        case catalogTitle, tipsTitle, tips, emergencyTitle, emergencySteps, exampleLabel, signsLabel
        // Settings
        case settingsTitle, language, sensitivity, sensLow, sensNormal, sensHigh, sensHint
        case filterSuspicious, notifySuspicious, keepHistory, privacyTitle, privacyText, wipe, wipeConfirm, about
        case blockCalls, blockCallsHint, callLabel, notifications, notificationsAllow, cancel, delete, done, ok
        // Notifications / Shortcuts
        case notifScamTitle, notifSuspTitle, intentDialogScam, intentDialogSuspicious, intentDialogSafe
        // Onboarding
        case onb1Title, onb1Text, onb2Title, onb2Text, onb3Title, onb3Text, start, continueButton
        // Share extension
        case shareExtTitle, savedToHistory, close
    }

    public static func t(_ key: Key, _ lang: AppLanguage) -> String {
        strings[key]?[lang] ?? strings[key]?[.ru] ?? key.rawValue
    }

    public static func typeName(_ t: ScamType, _ lang: AppLanguage) -> String {
        L10n.t(Key(rawValue: "type_" + t.rawValue)!, lang)
    }

    public static func sourceName(_ s: CheckSource, _ lang: AppLanguage) -> String {
        L10n.t(Key(rawValue: "src_" + s.rawValue)!, lang)
    }

    public static func levelName(_ l: RiskLevel, _ lang: AppLanguage) -> String {
        switch l {
        case .scam: t(.verdictScam, lang)
        case .suspicious: t(.verdictSuspicious, lang)
        case .safe: t(.verdictSafe, lang)
        }
    }

    static let strings: [Key: [AppLanguage: String]] = [
        .tabCheck: [.ru: "Проверка", .kk: "Тексеру", .en: "Check"],
        .tabHistory: [.ru: "Журнал", .kk: "Журнал", .en: "History"],
        .tabProtection: [.ru: "Защита", .kk: "Қорғаныс", .en: "Protection"],
        .tabLearn: [.ru: "Обучение", .kk: "Үйрену", .en: "Learn"],
        .tabSettings: [.ru: "Настройки", .kk: "Баптаулар", .en: "Settings"],

        .checkTitle: [.ru: "Проверить сообщение", .kk: "Хабарламаны тексеру", .en: "Check a message"],
        .checkPlaceholder: [.ru: "Вставьте текст SMS, сообщения из WhatsApp или Telegram…",
                            .kk: "SMS, WhatsApp не Telegram хабарламасының мәтінін қойыңыз…",
                            .en: "Paste the text of an SMS, WhatsApp or Telegram message…"],
        .checkButton: [.ru: "Проверить", .kk: "Тексеру", .en: "Check"],
        .paste: [.ru: "Вставить", .kk: "Қою", .en: "Paste"],
        .scanScreenshot: [.ru: "Скриншот", .kk: "Скриншот", .en: "Screenshot"],
        .clear: [.ru: "Очистить", .kk: "Тазалау", .en: "Clear"],
        .examples: [.ru: "Примеры", .kk: "Мысалдар", .en: "Examples"],
        .linkCheck: [.ru: "Проверить ссылку", .kk: "Сілтемені тексеру", .en: "Check a link"],
        .linkPlaceholder: [.ru: "kaspi-bonus.top или https://…", .kk: "kaspi-bonus.top не https://…", .en: "kaspi-bonus.top or https://…"],
        .linkButton: [.ru: "Проверить ссылку", .kk: "Тексеру", .en: "Check link"],
        .linkOfficial: [.ru: "Официальный домен — но всё равно открывайте сайт сами, а не по ссылке из SMS",
                        .kk: "Ресми домен — бірақ сайтты SMS-тегі сілтемемен емес, өзіңіз ашыңыз",
                        .en: "Official domain — still, open the site yourself rather than via an SMS link"],
        .linkUnknown: [.ru: "Явных признаков подделки нет, но домен неизвестен. Не вводите данные карты.",
                       .kk: "Жалғандықтың айқын белгісі жоқ, бірақ домен белгісіз. Карта деректерін енгізбеңіз.",
                       .en: "No obvious signs of a fake, but the domain is unknown. Don't enter card details."],
        .recognizing: [.ru: "Распознаю текст…", .kk: "Мәтінді танып жатырмын…", .en: "Reading text…"],
        .nothingRecognized: [.ru: "На изображении не найден текст", .kk: "Суретте мәтін табылмады", .en: "No text found in the image"],
        .clipboardEmpty: [.ru: "Буфер обмена пуст", .kk: "Алмасу буфері бос", .en: "Clipboard is empty"],
        .senderOptional: [.ru: "Отправитель (необязательно)", .kk: "Жіберуші (міндетті емес)", .en: "Sender (optional)"],

        .verdictScam: [.ru: "Мошенничество", .kk: "Алаяқтық", .en: "Scam"],
        .verdictSuspicious: [.ru: "Подозрительно", .kk: "Күдікті", .en: "Suspicious"],
        .verdictSafe: [.ru: "Похоже на безопасное", .kk: "Қауіпсіз сияқты", .en: "Looks safe"],
        .risk: [.ru: "Риск", .kk: "Қауіп", .en: "Risk"],
        .whyTitle: [.ru: "Почему", .kk: "Неліктен", .en: "Why"],
        .whatToDo: [.ru: "Что делать", .kk: "Не істеу керек", .en: "What to do"],
        .adviceScam: [
            .ru: "Не переходите по ссылкам и не перезванивайте на номер из сообщения\nНикому не называйте код из SMS, CVV и пароли\nЕсли уже перевели деньги или назвали код — сразу позвоните в банк по номеру с обратной стороны карты и заблокируйте её\nСообщите в полицию: 102",
            .kk: "Хабарламадағы сілтемелерге өтпеңіз, нөмірге қайта қоңырау шалмаңыз\nSMS-кодты, CVV мен құпия сөздерді ешкімге айтпаңыз\nАқша аударып немесе код айтып қойсаңыз — картаның артындағы нөмірмен банкке бірден хабарласып, картаны бұғаттаңыз\nПолицияға хабарлаңыз: 102",
            .en: "Don't open links or call back the number in the message\nNever share SMS codes, CVV or passwords\nIf you already paid or shared a code — call your bank at the number on the back of your card and block it now\nReport to the police: 102"],
        .adviceSuspicious: [
            .ru: "Не спешите: мошенники давят срочностью\nПроверьте информацию сами — в официальном приложении банка или на egov.kz\nЕсли пишет знакомый и просит деньги — позвоните ему по обычной связи",
            .kk: "Асықпаңыз: алаяқтар асықтырады\nАқпаратты өзіңіз тексеріңіз — банктің ресми қосымшасында не egov.kz сайтында\nТаныс адам ақша сұраса — оған қалыпты байланыспен қоңырау шалыңыз",
            .en: "Take your time: scammers use urgency\nVerify it yourself — in your bank's official app or on egov.kz\nIf a friend asks for money — call them on a normal call"],
        .adviceSafe: [
            .ru: "Явных признаков мошенничества нет. Если сообщение неожиданное — всё равно не сообщайте коды и данные карты",
            .kk: "Алаяқтықтың айқын белгісі жоқ. Хабарлама күтпеген болса да, кодтар мен карта деректерін айтпаңыз",
            .en: "No obvious scam signs. If the message is unexpected, still never share codes or card details"],
        .addToBlocklist: [.ru: "В чёрный список", .kk: "Қара тізімге", .en: "Add to blocklist"],
        .added: [.ru: "Добавлено в чёрный список", .kk: "Қара тізімге қосылды", .en: "Added to blocklist"],
        .alreadyAdded: [.ru: "Уже в чёрном списке", .kk: "Қара тізімде бар", .en: "Already on the blocklist"],
        .shareWarning: [.ru: "Предупредить близких", .kk: "Жақындарды ескерту", .en: "Warn family"],
        .shareWarningText: [.ru: "⚠️ Осторожно, мошенники! Мне пришло такое сообщение — ScamGuard определил его как мошенническое:",
                            .kk: "⚠️ Абайлаңыз, алаяқтар! Маған осындай хабарлама келді — ScamGuard оны алаяқтық деп анықтады:",
                            .en: "⚠️ Beware of scammers! I got this message — ScamGuard flagged it as a scam:"],
        .noSignals: [.ru: "Явных признаков мошенничества не найдено.", .kk: "Алаяқтықтың айқын белгілері табылмады.",
                     .en: "No obvious scam signals found."],
        .typeTitle: [.ru: "Тип", .kk: "Түрі", .en: "Type"],

        .type_bank_security: [.ru: "«Служба безопасности банка»", .kk: "«Банктің қауіпсіздік қызметі»", .en: "Fake bank security"],
        .type_prize_payout: [.ru: "Выигрыш / выплата", .kk: "Ұтыс / төлем", .en: "Prize / payout"],
        .type_delivery: [.ru: "Фейковая доставка", .kk: "Жалған жеткізу", .en: "Fake delivery"],
        .type_hijacked_account: [.ru: "Взломанный аккаунт знакомого", .kk: "Танысыңыздың бұзылған аккаунты", .en: "Hijacked friend's account"],
        .type_investment: [.ru: "Инвестиции / пирамида", .kk: "Инвестиция / пирамида", .en: "Investment / Ponzi"],
        .type_other: [.ru: "Другое мошенничество", .kk: "Басқа алаяқтық", .en: "Other scam"],

        .historyTitle: [.ru: "Журнал проверок", .kk: "Тексерулер журналы", .en: "Check history"],
        .historyEmpty: [.ru: "Здесь появятся проверенные сообщения", .kk: "Мұнда тексерілген хабарламалар шығады", .en: "Checked messages will appear here"],
        .statsChecked: [.ru: "Проверено", .kk: "Тексерілді", .en: "Checked"],
        .statsScam: [.ru: "Мошенники", .kk: "Алаяқтар", .en: "Scams"],
        .statsSuspicious: [.ru: "Подозрительные", .kk: "Күдікті", .en: "Suspicious"],
        .last7: [.ru: "Угрозы за 7 дней", .kk: "7 күндегі қауіптер", .en: "Threats, last 7 days"],
        .filterAll: [.ru: "Все", .kk: "Барлығы", .en: "All"],
        .deleteAll: [.ru: "Очистить журнал", .kk: "Журналды тазалау", .en: "Clear history"],
        .deleteAllConfirm: [.ru: "Удалить все записи журнала?", .kk: "Журналдағы барлық жазбаны жою керек пе?", .en: "Delete all history entries?"],
        .src_manual: [.ru: "Вручную", .kk: "Қолмен", .en: "Manual"],
        .src_clipboard: [.ru: "Буфер обмена", .kk: "Алмасу буфері", .en: "Clipboard"],
        .src_screenshot: [.ru: "Скриншот", .kk: "Скриншот", .en: "Screenshot"],
        .src_share: [.ru: "«Поделиться»", .kk: "«Бөлісу»", .en: "Share sheet"],
        .src_shortcut: [.ru: "Автоматизация", .kk: "Автоматтандыру", .en: "Automation"],
        .src_link: [.ru: "Ссылка", .kk: "Сілтеме", .en: "Link"],
        .byType: [.ru: "По типам", .kk: "Түрлері бойынша", .en: "By type"],
        .anonymisedNote: [.ru: "Хранится только обезличенный текст: номера, карты и имена заменены метками.",
                          .kk: "Тек иесіздендірілген мәтін сақталады: нөмірлер, карталар мен аттар белгілермен ауыстырылған.",
                          .en: "Only anonymised text is stored: numbers, cards and names are replaced with tags."],

        .protTitle: [.ru: "Защита телефона", .kk: "Телефонды қорғау", .en: "Phone protection"],
        .protIntro: [.ru: "Включите все слои — ScamGuard будет проверять сообщения, звонки и сайты автоматически.",
                     .kk: "Барлық деңгейді қосыңыз — ScamGuard хабарламаларды, қоңырауларды және сайттарды автоматты түрде тексереді.",
                     .en: "Turn on every layer and ScamGuard will check messages, calls and websites automatically."],
        .iosLimit: [.ru: "iOS не разрешает приложениям читать чужие уведомления. Поэтому ScamGuard работает через встроенные механизмы Apple: фильтр SMS, автоматизации «Команд», определитель номера и блокировщик Safari. Всё анализируется на телефоне, без интернета.",
                    .kk: "iOS қосымшаларға басқа қосымшалардың хабарландыруларын оқуға рұқсат бермейді. Сондықтан ScamGuard Apple-дің кірістірілген тетіктері арқылы жұмыс істейді: SMS сүзгісі, «Командалар» автоматтандыруы, нөмір анықтағыш және Safari бұғаттағышы. Барлығы телефонда, интернетсіз талданады.",
                    .en: "iOS doesn't let apps read other apps' notifications. So ScamGuard uses Apple's built-in hooks: the SMS filter, Shortcuts automations, Caller ID and the Safari blocker. Everything is analysed on the phone, offline."],
        .openSettings: [.ru: "Открыть Настройки", .kk: "Баптауларды ашу", .en: "Open Settings"],
        .stepsTitle: [.ru: "Как включить", .kk: "Қалай қосу керек", .en: "How to turn on"],
        .howItWorks: [.ru: "Как это работает", .kk: "Бұл қалай жұмыс істейді", .en: "How it works"],
        .smsTitle: [.ru: "Фильтр SMS", .kk: "SMS сүзгісі", .en: "SMS filter"],
        .smsDesc: [.ru: "SMS от неизвестных отправителей проверяются прямо на телефоне. Мошеннические попадают в папку «Спам» и не присылают уведомлений.",
                   .kk: "Белгісіз жіберушілердің SMS-тері телефонның өзінде тексеріледі. Алаяқтық хабарламалар «Спам» қалтасына түседі және хабарландыру жібермейді.",
                   .en: "SMS from unknown senders are checked on the phone. Scam messages go to the Junk folder and don't notify you."],
        .smsSteps: [.ru: "Откройте Настройки → Приложения → Сообщения\nПрокрутите до «Неизвестные и спам»\nВключите «Фильтр по отправителю»\nВ «SMS-фильтрация» выберите ScamGuard",
                    .kk: "Баптаулар → Қосымшалар → Хабарламалар бөлімін ашыңыз\n«Белгісіздер және спам» бөліміне түсіңіз\n«Жіберуші бойынша сүзу» қосыңыз\n«SMS сүзгісі» ішінде ScamGuard таңдаңыз",
                    .en: "Open Settings → Apps → Messages\nScroll to “Unknown & Spam”\nTurn on “Filter Unknown Senders”\nUnder “SMS Filtering” choose ScamGuard"],
        .autoTitle: [.ru: "Проверка каждого сообщения", .kk: "Әр хабарламаны тексеру", .en: "Check every message"],
        .autoDesc: [.ru: "Автоматизация «Команд» передаёт текст каждого входящего сообщения в ScamGuard. При угрозе придёт уведомление «⚠️ Мошенники».",
                    .kk: "«Командалар» автоматтандыруы әр кіріс хабарламаның мәтінін ScamGuard-қа береді. Қауіп болса, «⚠️ Алаяқтар» хабарландыруы келеді.",
                    .en: "A Shortcuts automation hands every incoming message to ScamGuard. If it's a threat you get a “⚠️ Scam” notification."],
        .autoSteps: [.ru: "Откройте «Команды» → вкладка «Автоматизация» → «+»\nВыберите «Сообщение», укажите «Сообщение содержит» — пробел (или оставьте любого отправителя)\nВыберите «Запускать сразу»\nДобавьте действие ScamGuard «Проверить сообщение» и передайте ему «Содержимое сообщения»",
                     .kk: "«Командалар» → «Автоматтандыру» қойындысы → «+»\n«Хабарлама» таңдап, «Хабарламада бар» — бос орын (немесе кез келген жіберуші)\n«Бірден іске қосу» таңдаңыз\nScamGuard «Хабарламаны тексеру» әрекетін қосып, оған «Хабарлама мазмұнын» беріңіз",
                     .en: "Open Shortcuts → Automation tab → “+”\nChoose “Message”, set “Message Contains” to a space (or any sender)\nChoose “Run Immediately”\nAdd ScamGuard's “Check message” action and pass it the “Message content”"],
        .openShortcuts: [.ru: "Открыть «Команды»", .kk: "«Командаларды» ашу", .en: "Open Shortcuts"],
        .callsTitle: [.ru: "Звонки мошенников", .kk: "Алаяқтардың қоңыраулары", .en: "Scam calls"],
        .callsDesc: [.ru: "Номера из вашего чёрного списка блокируются, а при звонке подписываются «⚠️ ScamGuard: мошенники».",
                     .kk: "Қара тізіміңіздегі нөмірлер бұғатталады, қоңырау кезінде «⚠️ ScamGuard: алаяқтар» деп белгіленеді.",
                     .en: "Numbers on your blocklist are blocked and labelled “⚠️ ScamGuard: scam” when they call."],
        .callsSteps: [.ru: "Откройте Настройки → Приложения → Телефон\n«Блокировка и идентификация вызова»\nВключите ScamGuard",
                      .kk: "Баптаулар → Қосымшалар → Телефон\n«Қоңырауды бұғаттау және анықтау»\nScamGuard қосыңыз",
                      .en: "Open Settings → Apps → Phone\n“Call Blocking & Identification”\nTurn on ScamGuard"],
        .safariTitle: [.ru: "Фишинговые сайты", .kk: "Фишинг сайттар", .en: "Phishing sites"],
        .safariDesc: [.ru: "Safari не откроет поддельные сайты банков (kaspi-bonus.top и т.п.) и домены из вашего чёрного списка.",
                      .kk: "Safari банктердің жалған сайттарын (kaspi-bonus.top т.б.) және қара тізіміңіздегі домендерді ашпайды.",
                      .en: "Safari won't open fake bank sites (kaspi-bonus.top etc.) or domains on your blocklist."],
        .safariSteps: [.ru: "Откройте Настройки → Приложения → Safari\n«Расширения» (или «Блокировщики контента»)\nВключите ScamGuard",
                       .kk: "Баптаулар → Қосымшалар → Safari\n«Кеңейтімдер» (немесе «Контент бұғаттағыштары»)\nScamGuard қосыңыз",
                       .en: "Open Settings → Apps → Safari\n“Extensions” (or “Content Blockers”)\nTurn on ScamGuard"],
        .shareTitle: [.ru: "WhatsApp, Telegram, почта", .kk: "WhatsApp, Telegram, пошта", .en: "WhatsApp, Telegram, mail"],
        .shareDesc: [.ru: "Выделите сообщение или сделайте скриншот → «Поделиться» → ScamGuard. Вердикт появится сразу.",
                     .kk: "Хабарламаны белгілеңіз не скриншот жасаңыз → «Бөлісу» → ScamGuard. Нәтиже бірден шығады.",
                     .en: "Select a message or take a screenshot → Share → ScamGuard. You get the verdict right away."],
        .shareSteps: [.ru: "В любом приложении нажмите «Поделиться»\nПрокрутите ряд приложений вправо → «Ещё»\nВключите ScamGuard и перетащите его повыше",
                      .kk: "Кез келген қосымшада «Бөлісу» басыңыз\nҚосымшалар қатарын оңға жылжытып → «Тағы»\nScamGuard қосып, жоғары қарай сүйреңіз",
                      .en: "Tap Share in any app\nScroll the app row → “More”\nTurn on ScamGuard and drag it up"],
        .statusOn: [.ru: "Включено", .kk: "Қосулы", .en: "On"],
        .statusOff: [.ru: "Выключено", .kk: "Өшірулі", .en: "Off"],
        .statusUnknown: [.ru: "Проверьте в Настройках", .kk: "Баптаулардан тексеріңіз", .en: "Check in Settings"],
        .blocklistTitle: [.ru: "Чёрный список", .kk: "Қара тізім", .en: "Blocklist"],
        .blocklistAdd: [.ru: "Добавить", .kk: "Қосу", .en: "Add"],
        .blocklistPlaceholder: [.ru: "Номер или сайт мошенников", .kk: "Алаяқтардың нөмірі не сайты", .en: "Scammer's number or website"],
        .blocklistEmpty: [.ru: "Добавляйте сюда номера и сайты мошенников — они будут заблокированы в звонках, SMS и Safari.",
                          .kk: "Мұнда алаяқтардың нөмірлері мен сайттарын қосыңыз — олар қоңырауларда, SMS пен Safari-де бұғатталады.",
                          .en: "Add scammers' numbers and sites here — they'll be blocked in calls, SMS and Safari."],
        .blocklistInvalid: [.ru: "Не похоже на номер телефона или адрес сайта", .kk: "Телефон нөміріне не сайт мекенжайына ұқсамайды", .en: "Doesn't look like a phone number or website"],
        .blocklistNote: [.ru: "Заметка", .kk: "Ескертпе", .en: "Note"],
        .syncExtensions: [.ru: "Обновить защиту", .kk: "Қорғанысты жаңарту", .en: "Update protection"],
        .synced: [.ru: "Звонки и Safari обновлены", .kk: "Қоңыраулар мен Safari жаңартылды", .en: "Calls and Safari updated"],

        .learnTitle: [.ru: "Обучение", .kk: "Үйрену", .en: "Learn"],
        .quizTitle: [.ru: "Тест: мошенники или нет?", .kk: "Тест: алаяқтар ма, жоқ па?", .en: "Quiz: scam or not?"],
        .quizQuestion: [.ru: "Это сообщение от мошенников?", .kk: "Бұл хабарлама алаяқтардан ба?", .en: "Is this message a scam?"],
        .quizScam: [.ru: "Мошенники", .kk: "Алаяқтар", .en: "Scam"],
        .quizSafe: [.ru: "Безопасно", .kk: "Қауіпсіз", .en: "Safe"],
        .quizCorrect: [.ru: "Верно!", .kk: "Дұрыс!", .en: "Correct!"],
        .quizWrong: [.ru: "Неверно", .kk: "Қате", .en: "Wrong"],
        .quizScore: [.ru: "Ваш результат", .kk: "Нәтижеңіз", .en: "Your score"],
        .next: [.ru: "Дальше", .kk: "Келесі", .en: "Next"],
        .restart: [.ru: "Пройти ещё раз", .kk: "Қайта өту", .en: "Try again"],
        .catalogTitle: [.ru: "Схемы мошенников", .kk: "Алаяқтардың тәсілдері", .en: "Scam schemes"],
        .tipsTitle: [.ru: "Главные правила", .kk: "Басты ережелер", .en: "Golden rules"],
        .tips: [
            .ru: "Банк никогда не спрашивает код из SMS, CVV и пароль\n«Служба безопасности банка» по телефону — это мошенники\nНе переходите по ссылкам из неожиданных SMS — открывайте приложение банка сами\nСрочность и угрозы — главный признак обмана\nЗнакомый просит денег в мессенджере? Позвоните ему\nВыигрыш, за который надо заплатить, — не выигрыш",
            .kk: "Банк ешқашан SMS-кодты, CVV мен құпия сөзді сұрамайды\nТелефондағы «банктің қауіпсіздік қызметі» — алаяқтар\nКүтпеген SMS-тегі сілтемелерге өтпеңіз — банк қосымшасын өзіңіз ашыңыз\nАсықтыру мен қорқыту — алаяқтықтың басты белгісі\nТаныс мессенджерде ақша сұрады ма? Оған қоңырау шалыңыз\nТөлеу керек ұтыс — ұтыс емес",
            .en: "Banks never ask for SMS codes, CVV or passwords\nA “bank security department” on the phone is a scammer\nDon't open links from unexpected SMS — open your bank's app yourself\nUrgency and threats are the main sign of fraud\nA friend asks for money in a messenger? Call them\nA prize you have to pay for is not a prize"],
        .emergencyTitle: [.ru: "Если вас уже обманули", .kk: "Егер сізді алдап кетсе", .en: "If you've been scammed"],
        .emergencySteps: [
            .ru: "Сразу позвоните в банк по номеру с обратной стороны карты и заблокируйте карту\nСмените пароли от банка, почты и egov, выйдите со всех устройств\nПодайте заявление в полицию: 102\nСохраните скриншоты переписки и номера — это доказательства\nПредупредите близких: мошенники могут писать им от вашего имени",
            .kk: "Картаның артындағы нөмір бойынша банкке бірден хабарласып, картаны бұғаттаңыз\nБанк, пошта және egov құпия сөздерін ауыстырып, барлық құрылғылардан шығыңыз\nПолицияға арыз беріңіз: 102\nХат алмасудың скриншоттары мен нөмірлерді сақтаңыз — бұл дәлел\nЖақындарыңызды ескертіңіз: алаяқтар сіздің атыңыздан жазуы мүмкін",
            .en: "Call your bank at the number on the back of your card and block it now\nChange your bank, e-mail and egov passwords, log out of all devices\nFile a police report: 102\nKeep screenshots of the chat and the numbers as evidence\nWarn family and friends: scammers may write to them as you"],
        .exampleLabel: [.ru: "Пример", .kk: "Мысал", .en: "Example"],
        .signsLabel: [.ru: "Признаки", .kk: "Белгілері", .en: "Signs"],

        .settingsTitle: [.ru: "Настройки", .kk: "Баптаулар", .en: "Settings"],
        .language: [.ru: "Язык", .kk: "Тіл", .en: "Language"],
        .sensitivity: [.ru: "Чувствительность", .kk: "Сезімталдық", .en: "Sensitivity"],
        .sensLow: [.ru: "Низкая", .kk: "Төмен", .en: "Low"],
        .sensNormal: [.ru: "Обычная", .kk: "Қалыпты", .en: "Normal"],
        .sensHigh: [.ru: "Высокая", .kk: "Жоғары", .en: "High"],
        .sensHint: [.ru: "Высокая ловит больше мошенников, но чаще ошибается на обычных сообщениях.",
                    .kk: "Жоғары деңгей көбірек алаяқты ұстайды, бірақ қарапайым хабарламаларда жиі қателеседі.",
                    .en: "High catches more scams but flags ordinary messages more often."],
        .filterSuspicious: [.ru: "В «Спам» также подозрительные SMS", .kk: "«Спамға» күдікті SMS-тер де", .en: "Also send suspicious SMS to Junk"],
        .notifySuspicious: [.ru: "Уведомлять о подозрительных", .kk: "Күдіктілер туралы хабарлау", .en: "Notify about suspicious messages"],
        .keepHistory: [.ru: "Вести журнал проверок", .kk: "Тексерулер журналын жүргізу", .en: "Keep check history"],
        .privacyTitle: [.ru: "Конфиденциальность", .kk: "Құпиялылық", .en: "Privacy"],
        .privacyText: [.ru: "ScamGuard работает полностью на телефоне: тексты никуда не отправляются. В журнал сохраняется только обезличенный текст (без номеров, карт и имён). SMS-фильтр по правилам Apple не может ничего записывать.",
                       .kk: "ScamGuard толығымен телефонда жұмыс істейді: мәтіндер ешқайда жіберілмейді. Журналға тек иесіздендірілген мәтін сақталады (нөмірсіз, картасыз, атсыз). Apple ережесі бойынша SMS сүзгісі ештеңе жаза алмайды.",
                       .en: "ScamGuard runs entirely on your phone: no text is sent anywhere. History keeps only anonymised text (no numbers, cards or names). By Apple's rules the SMS filter can't write anything."],
        .wipe: [.ru: "Удалить все данные", .kk: "Барлық деректерді жою", .en: "Delete all data"],
        .wipeConfirm: [.ru: "Удалить журнал, чёрный список и настройки?", .kk: "Журнал, қара тізім және баптаулар жойылсын ба?", .en: "Delete history, blocklist and settings?"],
        .about: [.ru: "О приложении", .kk: "Қосымша туралы", .en: "About"],
        .blockCalls: [.ru: "Блокировать звонки из чёрного списка", .kk: "Қара тізімдегі қоңырауларды бұғаттау", .en: "Block calls from the blocklist"],
        .blockCallsHint: [.ru: "Если выключено — звонок пройдёт, но будет подписан как мошеннический.",
                          .kk: "Өшірулі болса — қоңырау өтеді, бірақ алаяқтық деп белгіленеді.",
                          .en: "When off, the call rings but is labelled as a scam."],
        .callLabel: [.ru: "⚠️ ScamGuard: мошенники", .kk: "⚠️ ScamGuard: алаяқтар", .en: "⚠️ ScamGuard: scam"],
        .notifications: [.ru: "Уведомления", .kk: "Хабарландырулар", .en: "Notifications"],
        .notificationsAllow: [.ru: "Разрешить уведомления", .kk: "Хабарландыруларға рұқсат беру", .en: "Allow notifications"],
        .cancel: [.ru: "Отмена", .kk: "Бас тарту", .en: "Cancel"],
        .delete: [.ru: "Удалить", .kk: "Жою", .en: "Delete"],
        .done: [.ru: "Готово", .kk: "Дайын", .en: "Done"],
        .ok: [.ru: "OK", .kk: "OK", .en: "OK"],

        .notifScamTitle: [.ru: "⚠️ Мошенники!", .kk: "⚠️ Алаяқтар!", .en: "⚠️ Scam!"],
        .notifSuspTitle: [.ru: "⚠️ Подозрительное сообщение", .kk: "⚠️ Күдікті хабарлама", .en: "⚠️ Suspicious message"],
        .intentDialogScam: [.ru: "Это мошенничество. Не переходите по ссылкам и не называйте коды.",
                            .kk: "Бұл алаяқтық. Сілтемелерге өтпеңіз, кодтарды айтпаңыз.",
                            .en: "This is a scam. Don't open links or share codes."],
        .intentDialogSuspicious: [.ru: "Сообщение подозрительное. Проверьте информацию сами.",
                                  .kk: "Хабарлама күдікті. Ақпаратты өзіңіз тексеріңіз.",
                                  .en: "This message is suspicious. Verify it yourself."],
        .intentDialogSafe: [.ru: "Явных признаков мошенничества нет.", .kk: "Алаяқтықтың айқын белгісі жоқ.", .en: "No obvious scam signs."],

        .onb1Title: [.ru: "Защита от мошенников", .kk: "Алаяқтардан қорғаныс", .en: "Protection from scams"],
        .onb1Text: [.ru: "ScamGuard распознаёт мошеннические SMS и сообщения на русском, казахском и английском — прямо на телефоне.",
                    .kk: "ScamGuard орыс, қазақ және ағылшын тілдеріндегі алаяқтық SMS пен хабарламаларды телефонның өзінде анықтайды.",
                    .en: "ScamGuard spots scam SMS and messages in Russian, Kazakh and English — right on your phone."],
        .onb2Title: [.ru: "Объясняет, почему", .kk: "Неге екенін түсіндіреді", .en: "Explains why"],
        .onb2Text: [.ru: "Каждый вердикт с причинами: поддельная ссылка, просьба назвать код, давление срочностью…",
                    .kk: "Әр нәтиже себептерімен: жалған сілтеме, кодты сұрау, асықтыру…",
                    .en: "Every verdict comes with reasons: fake link, request for a code, urgency pressure…"],
        .onb3Title: [.ru: "Ничего не покидает телефон", .kk: "Ештеңе телефоннан шықпайды", .en: "Nothing leaves your phone"],
        .onb3Text: [.ru: "Без серверов и регистрации. Включите защиту SMS, звонков и Safari на вкладке «Защита».",
                    .kk: "Серверсіз және тіркеусіз. SMS, қоңырау және Safari қорғанысын «Қорғаныс» қойындысында қосыңыз.",
                    .en: "No servers, no sign-up. Turn on SMS, call and Safari protection on the Protection tab."],
        .start: [.ru: "Начать", .kk: "Бастау", .en: "Get started"],
        .continueButton: [.ru: "Далее", .kk: "Әрі қарай", .en: "Continue"],

        .shareExtTitle: [.ru: "Проверка ScamGuard", .kk: "ScamGuard тексеруі", .en: "ScamGuard check"],
        .savedToHistory: [.ru: "Сохранено в журнал", .kk: "Журналға сақталды", .en: "Saved to history"],
        .close: [.ru: "Закрыть", .kk: "Жабу", .en: "Close"],
    ]
}
