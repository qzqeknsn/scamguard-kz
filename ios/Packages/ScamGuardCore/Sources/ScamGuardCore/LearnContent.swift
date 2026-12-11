import Foundation

public struct Localized: Hashable, Sendable {
    public let ru: String, kk: String, en: String
    public init(_ ru: String, _ kk: String, _ en: String) { self.ru = ru; self.kk = kk; self.en = en }
    public func callAsFunction(_ lang: AppLanguage) -> String {
        switch lang { case .ru: ru; case .kk: kk; case .en: en }
    }
}

/// One scheme in the "Scam schemes" catalogue.
public struct SchemeCard: Identifiable, Hashable, Sendable {
    public var id: ScamType { type }
    public let type: ScamType
    public let symbol: String
    public let howItWorks: Localized
    public let signs: Localized      // lines separated by \n
    public let example: String
}

/// Quiz question: a message + the correct answer. Explanations come from the Analyzer.
public struct QuizItem: Identifiable, Hashable, Sendable {
    public var id: String { text }
    public let text: String
    public let isScam: Bool
}

public enum LearnContent {
    public static let schemes: [SchemeCard] = [
        SchemeCard(
            type: .bank_security, symbol: "building.columns",
            howItWorks: Localized(
                "Звонят или пишут от имени «службы безопасности банка»: якобы на вас оформляют кредит или идёт подозрительный перевод. Цель — узнать код из SMS, CVV или заставить перевести деньги на «безопасный счёт».",
                "«Банктің қауіпсіздік қызметі» атынан қоңырау шалады не жазады: сіздің атыңызға несие рәсімделіп жатыр немесе күдікті аударым бар дейді. Мақсаты — SMS-кодты, CVV-ді білу не ақшаны «қауіпсіз шотқа» аудартып алу.",
                "They call or text as a “bank security department”: someone is supposedly taking a loan in your name. The goal is your SMS code, CVV, or a transfer to a “safe account”."),
            signs: Localized(
                "Просят код из SMS, CVV, пароль\nПугают блокировкой или кредитом\nТоропят: «срочно», «немедленно»\nСсылка на сайт, похожий на банковский",
                "SMS-кодты, CVV-ді, құпия сөзді сұрайды\nБұғаттаумен не несиемен қорқытады\nАсықтырады: «шұғыл», «дереу»\nБанк сайтына ұқсас сілтеме",
                "Ask for an SMS code, CVV or password\nThreaten a block or a loan\nRush you: “urgent”, “immediately”\nLink to a site that looks like a bank's"),
            example: "Служба безопасности Kaspi Bank: зафиксирована подозрительная операция на 150 000 тг. Срочно назовите код из SMS оператору, чтобы отменить перевод."),
        SchemeCard(
            type: .prize_payout, symbol: "gift",
            howItWorks: Localized(
                "Сообщают о выигрыше, компенсации или «социальной выплате от государства». Чтобы получить деньги, нужно оплатить «небольшую комиссию» или ввести данные карты на сайте.",
                "Ұтыс, өтемақы не «мемлекеттен әлеуметтік төлем» туралы хабарлайды. Ақшаны алу үшін «шағын комиссия» төлеу не сайтқа карта деректерін енгізу керек дейді.",
                "They announce a prize, compensation or a “state payment”. To get it you must pay a “small fee” or enter your card details on a site."),
            signs: Localized(
                "Вы ни в чём не участвовали\nЗа выигрыш надо заплатить\nПросят номер карты и CVV\nКороткая ссылка (bit.ly, cutt.ly)",
                "Ешқандай ұтысқа қатыспадыңыз\nҰтыс үшін төлеу керек\nКарта нөмірі мен CVV сұрайды\nҚысқа сілтеме (bit.ly, cutt.ly)",
                "You never entered anything\nYou must pay to get the prize\nThey ask for card number and CVV\nShort link (bit.ly, cutt.ly)"),
            example: "Поздравляем! Вы выиграли iPhone в розыгрыше Halyk. Оплатите доставку 2000 тг по ссылке bit.ly/halyk-priz"),
        SchemeCard(
            type: .delivery, symbol: "shippingbox",
            howItWorks: Localized(
                "SMS от «Казпочты», CDEK или DHL: посылка задержана, нужно оплатить доставку или таможенный сбор. Ссылка ведёт на поддельную страницу оплаты, которая крадёт данные карты.",
                "«Қазпошта», CDEK не DHL атынан SMS: сәлемдеме кідіртілді, жеткізу не кеден алымын төлеу керек. Сілтеме карта деректерін ұрлайтын жалған төлем бетіне апарады.",
                "An SMS from “Kazpost”, CDEK or DHL: your parcel is held, pay a delivery or customs fee. The link leads to a fake payment page that steals card details."),
            signs: Localized(
                "Вы ничего не заказывали\nМаленькая сумма «доплаты»\nДомен не .kz или с лишними словами\nСрок «в течение 24 часов»",
                "Ештеңе тапсырыс бермедіңіз\n«Қосымша төлемнің» шағын сомасы\nДомен .kz емес не артық сөздер бар\n«24 сағат ішінде» мерзімі",
                "You didn't order anything\nA tiny “extra fee”\nDomain isn't .kz or has extra words\n“Within 24 hours” deadline"),
            example: "Казпочта: ваша посылка задержана на складе. Оплатите доставку 490 тг в течение 24 часов: kazpost-delivery.info"),
        SchemeCard(
            type: .hijacked_account, symbol: "person.crop.circle.badge.exclamationmark",
            howItWorks: Localized(
                "Взламывают WhatsApp или Telegram знакомого и пишут его контактам: «займи до завтра», «проголосуй за племянницу». Голосование — это ловушка, чтобы украсть уже ваш аккаунт через код из SMS.",
                "Танысыңыздың WhatsApp не Telegram аккаунтын бұзып, оның контактілеріне жазады: «ертеңге дейін қарыз бере тұр», «жиенімге дауыс бер». Дауыс беру — SMS-код арқылы сіздің аккаунтыңызды ұрлау тұзағы.",
                "They hijack a friend's WhatsApp or Telegram and write to their contacts: “lend me until tomorrow”, “vote for my niece”. The vote is a trap to steal your account via an SMS code."),
            signs: Localized(
                "Просьба денег в переписке, а не голосом\nНомер карты чужого человека\n«Мой новый номер»\nПросят войти по номеру и ввести код",
                "Ақшаны дауыспен емес, жазып сұрайды\nБөтен адамның карта нөмірі\n«Жаңа нөмірім»\nНөмірмен кіріп, код енгізуді сұрайды",
                "Money asked in text, not by voice\nA stranger's card number\n“My new number”\nAsked to log in with your number and a code"),
            example: "Привет, это я. Срочно нужны деньги, скинь 20000 на карту 4400 4300 0000 0001, верну завтра"),
        SchemeCard(
            type: .investment, symbol: "chart.line.uptrend.xyaxis",
            howItWorks: Localized(
                "Предлагают «инвестиции» с доходом 10–30% в день, криптовалюту или «заработок без вложений». Первые выплаты могут прийти, чтобы вы вложили больше — потом всё исчезает.",
                "Күніне 10–30% табысы бар «инвестиция», криптовалюта не «салымсыз табыс» ұсынады. Көбірек салуыңыз үшін алғашқы төлемдер келуі мүмкін — кейін бәрі жоғалады.",
                "They offer “investments” paying 10–30% a day, crypto or “income with no investment”. Early payouts may arrive so you invest more — then it all disappears."),
            signs: Localized(
                "Гарантированный высокий доход\nПроценты в день\nОбщение только в мессенджере\nПросят перевести на карту или в USDT",
                "Кепілдендірілген жоғары табыс\nКүніне пайыз\nТек мессенджерде сөйлеседі\nКартаға не USDT-ге аударуды сұрайды",
                "Guaranteed high returns\nInterest per day\nContact only via messenger\nAsk for transfer to a card or USDT"),
            example: "Инвестируйте 50 000 тг и получайте 15% в день! Пишите в WhatsApp +7 700 000 00 11"),
    ]

    /// Examples for the Check tab (one tap fills the text field).
    public static let examples: [String] = [
        "Служба безопасности Kaspi Bank: зафиксирована подозрительная операция на 150 000 тг. Срочно назовите код из SMS оператору, чтобы отменить перевод.",
        "Сіздің сәлемдемеңіз қоймада тұр. Жеткізу ақысын 500 тг төлеңіз: bit.ly/qazpost-kz",
        "Hi mom, this is my new number. My phone broke, can you send me 50000 tg urgently?",
        "Код подтверждения: 4821. Никому не сообщайте этот код, даже сотрудникам банка.",
        "Kaspi.kz: аударым 5 000 ₸ от Айгерим Б. Рахмет!",
        "Halyk: сіздің шотыңыз бұғатталады. Дереу ha1yk-bank.online сайтына кіріп, құпия сөзді енгізіңіз.",
    ]

    public static let quiz: [QuizItem] = [
        QuizItem(text: "Ваша карта заблокирована! Для разблокировки перейдите по ссылке kaspi-unlock.top и введите данные карты.", isScam: true),
        QuizItem(text: "Код подтверждения: 4821. Никому не сообщайте этот код, даже сотрудникам банка.", isScam: false),
        QuizItem(text: "Проголосуй, пожалуйста, за мою племянницу в конкурсе, там надо войти через номер телефона и ввести код: vote-konkurs.online", isScam: true),
        QuizItem(text: "Казпочта: ваше отправление прибыло в отделение №12. Получить можно с удостоверением личности.", isScam: false),
        QuizItem(text: "Возврат налога 32 500 тг. Для получения оплатите комиссию 990 тг: tinyurl.com/nalog-kz", isScam: true),
        QuizItem(text: "Jusan: вход в приложение с нового устройства. Если это были не вы, позвоните по номеру на обороте карты.", isScam: false),
        QuizItem(text: "Kaspi қауіпсіздік қызметі: сіздің картаңызда күдікті операция. Шұғыл түрде SMS кодты айтыңыз.", isScam: true),
        QuizItem(text: "Растау коды: 7731. Кодты ешкімге айтпаңыз.", isScam: false),
        QuizItem(text: "Сәлем, ақша керек боп тұр, 15000 салып жібере аласың ба? Ертең қайтарам", isScam: true),
        QuizItem(text: "eGov: сіздің анықтамаңыз дайын. Жеке кабинетте көре аласыз.", isScam: false),
        QuizItem(text: "Your parcel is on hold. Pay the redelivery fee of 1.99 USD within 24 hours: parcel-redeliver.top", isScam: true),
        QuizItem(text: "Kazpost: your parcel has arrived at post office 7. Bring your ID to collect it.", isScam: false),
        QuizItem(text: "Crypto opportunity: double your money in 7 days, send USDT to our manager now", isScam: true),
        QuizItem(text: "Halyk: перевод 15 000 ₸ получен от Ерлан С. Баланс 61 200 ₸", isScam: false),
        QuizItem(text: "Kaspi: ваша карта бұғатталды, срочно кодты айтыңыз оператору", isScam: true),
        QuizItem(text: "Посылка доставлена в постамат, код для получения в приложении. Рахмет!", isScam: false),
    ]
}
