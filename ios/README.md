# 🛡 ScamGuard для iPhone

Полноценное iOS‑приложение ScamGuard KZ: проверяет SMS, сообщения из мессенджеров, скриншоты,
ссылки и звонки на мошенничество на **русском, казахском и английском**. Всё работает **на телефоне,
без интернета и серверов**: та же модель (TF‑IDF + логистическая регрессия) и те же правила, что
в Python‑прототипе, перенесены в Swift и дают те же ответы (тест сравнивает все 77 примеров).

## Что умеет

| Слой | Как работает на iOS |
|---|---|
| **Фильтр SMS** | Message Filter Extension: SMS от неизвестных номеров проверяются офлайн, мошеннические уходят в «Спам» без уведомления; банковские — в «Транзакции» |
| **Проверка каждого сообщения** | Действие «Проверить сообщение» для приложения «Команды» + автоматизация «При получении сообщения» → уведомление «⚠️ Мошенники!» |
| **Звонки** | Call Directory Extension: номера из чёрного списка блокируются или подписываются «⚠️ ScamGuard: мошенники» |
| **Safari** | Content Blocker: поддельные сайты банков (kaspi‑bonus.top, halyk‑priz.xyz …) и домены из чёрного списка не открываются |
| **WhatsApp, Telegram, почта** | Share Extension: «Поделиться → ScamGuard» для текста, ссылки или скриншота (распознавание текста на телефоне) |
| **Приложение** | проверка текста / буфера / скриншота / ссылки, вердикт с причинами и советами, журнал и статистика, чёрный список, обучение, тест «мошенники или нет», RU / KZ / EN |

> **Почему не «чтение всех уведомлений».** iOS не даёт приложениям доступ к уведомлениям других
> приложений (на Android это возможно, на iPhone — нет). Поэтому ScamGuard использует все механизмы,
> которые Apple разрешает: фильтр SMS, «Команды», определитель номера, блокировщик Safari и меню «Поделиться».

## Сборка и запуск на iPhone

1. Установите **Xcode** (App Store, ~15 ГБ) и один раз откройте его.
2. Установите генератор проекта и создайте `.xcodeproj`:
   ```bash
   brew install xcodegen
   cd scamguard-kz/ios
   xcodegen generate
   open ScamGuard.xcodeproj
   ```
3. В `project.yml` (или в Xcode → Build Settings проекта) укажите:
   * `DEVELOPMENT_TEAM` — ваш Team ID (Xcode → Settings → Accounts);
   * `APP_BUNDLE_ID` — уникальный id, например `kz.<ваше-имя>.scamguard`;
   * `APP_GROUP_ID` — `group.` + тот же id.

   После правки `project.yml` снова выполните `xcodegen generate`.
4. Подключите iPhone, выберите его вверху Xcode и нажмите **▶ Run**.
   На телефоне: Настройки → Основные → VPN и управление устройством → доверять разработчику;
   для iOS 16+ также включите «Режим разработчика».

> Расширения (фильтр SMS, звонки, App Group) могут потребовать платный Apple Developer Program.
> С бесплатным аккаунтом основное приложение запустится, но часть расширений Xcode может не подписать.

## Как включить защиту на телефоне

Всё это есть в приложении на вкладке **«Защита»** с пошаговыми инструкциями и кнопками:

* **SMS:** Настройки → Приложения → Сообщения → «Неизвестные и спам» → «Фильтр по отправителю» → ScamGuard.
* **Каждое сообщение:** «Команды» → Автоматизация → + → «Сообщение» → «Запускать сразу» →
  действие ScamGuard «Проверить сообщение» с «Содержимым сообщения».
* **Звонки:** Настройки → Приложения → Телефон → «Блокировка и идентификация вызова» → ScamGuard.
* **Safari:** Настройки → Приложения → Safari → «Расширения» → ScamGuard.

## Устройство проекта

```
ios/
├─ project.yml                  XcodeGen: 1 приложение + 4 расширения, общий App Group
├─ Packages/ScamGuardCore/      Swift Package — движок, общий для всех таргетов
│  ├─ Preprocessor.swift        анонимизация (<PHONE>, <CARD>, <NAME>…) — порт preprocess.py
│  ├─ LanguageDetector.swift    RU / KK / EN / mixed — порт language.py
│  ├─ Rules.swift               правила, ссылки, поддельные домены, причины — порт rules.py
│  ├─ ScamModel.swift           TF‑IDF + LogReg на Swift; веса в Resources/model.json
│  ├─ Analyzer.swift            вердикт: модель + усиление правилами + чёрный список
│  ├─ SharedStore.swift         журнал, чёрный список, настройки в App Group
│  ├─ ContentBlocker.swift      правила блокировки для Safari
│  ├─ L10n.swift, LearnContent.swift   тексты RU/KZ/EN, схемы, тест
│  └─ Tests/                    9 тестов, включая сверку с Python на 77 примерах
├─ ScamGuard/                   приложение (SwiftUI): Проверка, Журнал, Защита, Обучение, Настройки
├─ Shared/                      карточка вердикта, OCR — общие для приложения и «Поделиться»
├─ MessageFilter/               фильтр SMS
├─ CallDirectory/               блокировка и подпись номеров
├─ ShareExtension/              «Поделиться → ScamGuard»
├─ SafariBlocker/               блокировщик Safari
└─ tools/export_model.py        model.joblib → model.json
```

**Конфиденциальность.** Тексты никуда не отправляются. В журнал сохраняется только обезличенный
текст (номера, карты, имена заменены метками). Фильтр SMS по правилам Apple вообще не может ничего записывать.

## Проверка движка без Xcode

```bash
cd ios/Packages/ScamGuardCore
swift test                                            # 9 тестов
swift run sgcheck "Kaspi: срочно назовите код из SMS" # вердикт в терминале
swift run sgcheck --parity Tests/ScamGuardCoreTests/parity.json   # сверка с Python
```

## После переобучения модели

```bash
python train.py
.venv/bin/python ios/tools/export_model.py model.joblib \
    ios/Packages/ScamGuardCore/Sources/ScamGuardCore/Resources/model.json
```
Затем пересоберите приложение. Если меняли правила в `app/rules.py`, перенесите изменения в
`Rules.swift` и обновите эталон: `.venv/bin/python ios/tools/make_parity.py`, затем `swift test`.
