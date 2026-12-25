"""Siang App Store listing per locale (1.2 ASO update). Run to write listing.json and check Apple's limits."""
import json, pathlib, re, sys

TERMS = "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
PRIVACY = "https://keremsek99-wq.github.io/siang-ios/privacy"

L = {}

L["en-US"] = dict(
    name="Siang: Learn Thai & Tones",
    subtitle="Tones, script & real phrases",
    keywords="alphabet,thailand,speak,vocabulary,words,expat,bangkok,phuket,chiang mai,reading,pronunciation",
    promo="Hear the five Thai tones, read all 44 consonants, learn 350+ everyday words and practise 12 real scenes, from the taxi to the visa office.",
    description=f"""Siang teaches the Thai you hear every day: tones first, then the script, then the words and conversations you need.

TONES
• A free tone test shows which of the five tones you miss
• Daily Tone Ear drills bring back the tones you get wrong
• Tone Mirror draws your pitch over the model voice, so you see the difference

SCRIPT
• All 44 consonants in 24 short lessons, colour-coded by class
• Each letter with its key word and example words
• Vowels, tone marks and the tone rules, step by step
• Read real signs, menus and messages

WORDS
• 12 topic decks with 288 everyday words and phrases: survival, numbers, shopping, food, drinks, getting around, time, family, home, health, feelings, places
• Price Ear: hear a price in Thai and pick the number, from 1 to 20,000 baht
• Every word you learn goes into spaced review

REAL LIFE
• 12 everyday scenes: family dinner, taxi, restaurant, landlord, visa office, market, pharmacy, 7-Eleven, massage, hotel check-in, motorbike rental, coffee shop
• The right polite particle for you: khráp or khâ

10 MINUTES A DAY
• A clear plan every morning
• Two-button spaced review
• Romanization on or off, looped or loopless Thai font
• In English, German, French, Spanish, Russian, Japanese, Korean and Chinese

SIANG PREMIUM
Yearly with a 7-day free trial, monthly, or a one-time lifetime purchase. Payment is charged to your Apple ID at confirmation. Subscriptions renew automatically unless cancelled at least 24 hours before the end of the current period. Manage or cancel them in your App Store account settings.

Terms of Use: {TERMS}
Privacy Policy: {PRIVACY}""",
)

L["de-DE"] = dict(
    name="Siang: Thai lernen & Töne",
    subtitle="Töne, Schrift & echte Sätze",
    keywords="thailändisch,sprache,alphabet,thailand,vokabeln,wörter,aussprache,lesen,bangkok,phuket,reise,kurs",
    promo="Hör die fünf Thai-Töne, lies alle 44 Konsonanten, lerne 350+ Alltagswörter und übe 12 echte Szenen – vom Taxi bis zum Visabüro.",
    description=f"""Siang bringt dir das Thai bei, das du jeden Tag hörst: zuerst die Töne, dann die Schrift, dann die Wörter und Gespräche, die du brauchst.

TÖNE
• Ein kostenloser Tontest zeigt, welche der fünf Töne du überhörst
• Tägliche Tonohr-Übungen holen die Töne zurück, die du verwechselst
• Der Tonspiegel zeichnet deine Tonhöhe über die Modellstimme, damit du den Unterschied siehst

SCHRIFT
• Alle 44 Konsonanten in 24 kurzen Lektionen, farbig nach Klasse
• Jeder Buchstabe mit Schlüsselwort und Beispielwörtern
• Vokale, Tonzeichen und Tonregeln, Schritt für Schritt
• Echte Schilder, Speisekarten und Nachrichten lesen

WÖRTER
• 12 Themen mit 288 Alltagswörtern und -sätzen: Überleben, Zahlen, Einkaufen, Essen, Getränke, Unterwegs, Zeit, Familie, Wohnen, Gesundheit, Gefühle, Orte
• Preis-Ohr: Hör einen Preis auf Thai und wähle die Zahl, von 1 bis 20.000 Baht
• Jedes gelernte Wort kommt in die verteilte Wiederholung

ECHTES LEBEN
• 12 Alltagsszenen: Familienessen, Taxi, Restaurant, Vermieter, Visabüro, Markt, Apotheke, 7-Eleven, Massage, Hotel-Check-in, Rollerverleih, Café
• Die passende Höflichkeitspartikel für dich: khráp oder khâ

10 MINUTEN AM TAG
• Jeden Morgen ein klarer Plan
• Verteilte Wiederholung mit zwei Tasten
• Umschrift ein oder aus, Thai-Schrift mit oder ohne Schleifen
• Auf Deutsch, Englisch, Französisch, Spanisch, Russisch, Japanisch, Koreanisch und Chinesisch

SIANG PREMIUM
Jährlich mit 7 Tagen kostenlosem Test, monatlich oder als einmaliger Kauf auf Lebenszeit. Die Zahlung wird bei Bestätigung über deine Apple-ID abgerechnet. Abos verlängern sich automatisch, wenn sie nicht mindestens 24 Stunden vor Ende des laufenden Zeitraums gekündigt werden. Verwalten oder kündigen kannst du sie in den Einstellungen deines App-Store-Kontos.

Nutzungsbedingungen: {TERMS}
Datenschutzerklärung: {PRIVACY}""",
)

L["fr-FR"] = dict(
    name="Siang : apprendre le thaï",
    subtitle="Tons, écriture, phrases utiles",
    keywords="thaïlandais,langue,alphabet,thaïlande,vocabulaire,mots,prononciation,lecture,bangkok,phuket,voyage",
    promo="Entends les cinq tons du thaï, lis les 44 consonnes, apprends plus de 350 mots du quotidien et pratique 12 vraies scènes, du taxi au bureau des visas.",
    description=f"""Siang t'apprend le thaï que tu entends tous les jours : d'abord les tons, puis l'écriture, puis les mots et les conversations dont tu as besoin.

TONS
• Un test de tons gratuit montre lesquels des cinq tons tu rates
• Les exercices quotidiens Oreille des tons reprennent les tons que tu confonds
• Le Miroir des tons trace la hauteur de ta voix sur la voix modèle, pour voir la différence

ÉCRITURE
• Les 44 consonnes en 24 courtes leçons, une couleur par classe
• Chaque lettre avec son mot-clé et des exemples
• Voyelles, marques de ton et règles des tons, étape par étape
• Lire de vrais panneaux, menus et messages

MOTS
• 12 thèmes, 288 mots et expressions du quotidien : survie, nombres, achats, nourriture, boissons, déplacements, heures, famille, logement, santé, émotions, lieux
• Oreille des prix : écoute un prix en thaï et choisis le nombre, de 1 à 20 000 bahts
• Chaque mot appris passe en révision espacée

LA VRAIE VIE
• 12 scènes du quotidien : dîner en famille, taxi, restaurant, propriétaire, bureau des visas, marché, pharmacie, 7-Eleven, massage, arrivée à l'hôtel, location de scooter, café
• La bonne particule de politesse pour toi : khráp ou khâ

10 MINUTES PAR JOUR
• Un programme clair chaque matin
• Révision espacée à deux boutons
• Romanisation activée ou non, police thaïe avec ou sans boucles
• En français, anglais, allemand, espagnol, russe, japonais, coréen et chinois

SIANG PREMIUM
Annuel avec 7 jours d'essai gratuit, mensuel, ou achat unique à vie. Le paiement est débité sur ton identifiant Apple à la confirmation. Les abonnements se renouvellent automatiquement, sauf annulation au moins 24 heures avant la fin de la période en cours. Gère-les ou annule-les dans les réglages de ton compte App Store.

Conditions d'utilisation : {TERMS}
Politique de confidentialité : {PRIVACY}""",
)

L["es-ES"] = dict(
    name="Siang: aprende tailandés",
    subtitle="Tonos, letras y frases útiles",
    keywords="tailandia,idioma,alfabeto,vocabulario,palabras,pronunciación,leer,bangkok,phuket,viaje,curso",
    promo="Escucha los cinco tonos del tailandés, lee las 44 consonantes, aprende más de 350 palabras y practica 12 escenas reales, del taxi a la oficina de visados.",
    description=f"""Siang te enseña el tailandés que oyes cada día: primero los tonos, luego la escritura y después las palabras y conversaciones que necesitas.

TONOS
• Un test de tonos gratuito muestra cuáles de los cinco tonos se te escapan
• Los ejercicios diarios de Oído tonal repasan los tonos que fallas
• El Espejo tonal dibuja tu entonación sobre la voz modelo para que veas la diferencia

ESCRITURA
• Las 44 consonantes en 24 lecciones cortas, con un color por clase
• Cada letra con su palabra clave y palabras de ejemplo
• Vocales, marcas de tono y reglas de tono, paso a paso
• Lee carteles, menús y mensajes reales

PALABRAS
• 12 temas con 288 palabras y frases cotidianas: básico, números, compras, comida, bebidas, moverse, hora, familia, casa, salud, sentimientos, lugares
• Oído para precios: escucha un precio en tailandés y elige el número, de 1 a 20.000 bahts
• Cada palabra que aprendes pasa al repaso espaciado

VIDA REAL
• 12 escenas cotidianas: cena familiar, taxi, restaurante, casero, oficina de visados, mercado, farmacia, 7-Eleven, masaje, check-in en el hotel, alquiler de moto, cafetería
• La partícula de cortesía adecuada para ti: khráp o khâ

10 MINUTOS AL DÍA
• Un plan claro cada mañana
• Repaso espaciado con dos botones
• Romanización activada o no, fuente tailandesa con o sin bucles
• En español, inglés, alemán, francés, ruso, japonés, coreano y chino

SIANG PREMIUM
Anual con 7 días de prueba gratis, mensual o compra única de por vida. El pago se carga a tu ID de Apple al confirmar. Las suscripciones se renuevan automáticamente salvo que se cancelen al menos 24 horas antes del final del periodo actual. Gestiónalas o cancélalas en los ajustes de tu cuenta del App Store.

Condiciones de uso: {TERMS}
Política de privacidad: {PRIVACY}""",
)

L["ru"] = dict(
    name="Siang: тайский язык и тоны",
    subtitle="Тоны, письмо и живые фразы",
    keywords="таиланд,тайланд,алфавит,слова,лексика,произношение,чтение,бангкок,пхукет,паттайя,курс",
    promo="Услышь пять тайских тонов, прочитай все 44 согласные, выучи больше 350 слов и потренируйся в 12 реальных сценах — от такси до визового офиса.",
    description=f"""Siang учит тому тайскому, который ты слышишь каждый день: сначала тоны, потом письмо, затем слова и разговоры, которые нужны в жизни.

ТОНЫ
• Бесплатный тест покажет, какие из пяти тонов ты не различаешь
• Ежедневные упражнения «Слух на тоны» возвращают тоны, в которых ты ошибаешься
• «Зеркало тонов» рисует твою интонацию поверх голоса-образца, чтобы увидеть разницу

ПИСЬМО
• Все 44 согласные в 24 коротких уроках, у каждого класса свой цвет
• Каждая буква с ключевым словом и примерами
• Гласные, тоновые знаки и правила тонов — шаг за шагом
• Настоящие вывески, меню и сообщения

СЛОВА
• 12 тем, 288 слов и фраз на каждый день: самое нужное, числа, покупки, еда, напитки, транспорт, время, семья, жильё, здоровье, чувства, места
• «Слух на цены»: услышь цену на тайском и выбери число — от 1 до 20 000 бат
• Каждое выученное слово попадает в интервальное повторение

РЕАЛЬНАЯ ЖИЗНЬ
• 12 сцен из жизни: ужин с семьёй, такси, ресторан, хозяин квартиры, визовый офис, рынок, аптека, 7-Eleven, массаж, заселение в отель, аренда байка, кофейня
• Нужная вежливая частица для тебя: khráp или khâ

10 МИНУТ В ДЕНЬ
• Понятный план каждое утро
• Повторение двумя кнопками
• Транслитерация вкл. или выкл., тайский шрифт с петлями или без
• На русском, английском, немецком, французском, испанском, японском, корейском и китайском

SIANG PREMIUM
Годовая подписка с 7 днями бесплатно, месячная подписка или разовая покупка навсегда. Оплата списывается с Apple ID при подтверждении покупки. Подписка продлевается автоматически, если её не отменить минимум за 24 часа до конца текущего периода. Управлять подпиской и отменить её можно в настройках учётной записи App Store.

Условия использования: {TERMS}
Политика конфиденциальности: {PRIVACY}""",
)

L["ja"] = dict(
    name="Siang: タイ語と声調を学ぶ",
    subtitle="声調・タイ文字・使えるフレーズ",
    keywords="タイ,文字,単語,発音,会話,旅行,バンコク,プーケット,チェンマイ,勉強,初心者,読み方,独学",
    promo="タイ語の5つの声調を聞き分け、44の子音を読み、350以上の日常単語を覚え、タクシーからビザオフィスまで12の場面で練習しよう。",
    description=f"""Siangは、毎日耳にするタイ語を学ぶアプリです。まず声調、次に文字、そして必要な単語と会話へ。

声調
• 無料の声調テストで、5つの声調のうちどれを聞き逃しているかがわかります
• 毎日のトーン聞き取りドリルで、間違えた声調をくり返し練習
• トーンミラーがあなたの音の高さをお手本の声に重ねて表示し、違いが見えます

文字
• 44の子音すべてを24の短いレッスンで。クラスごとに色分け
• 各文字にキーワードと例となる単語つき
• 母音、声調記号、声調ルールを一歩ずつ
• 本物の看板、メニュー、メッセージを読む

単語
• 12のテーマ、288の日常単語とフレーズ:サバイバル、数字、買い物、食べ物、飲み物、移動、時間、家族、住まい、健康、気持ち、街の場所
• 値段リスニング:タイ語で値段を聞いて数字を選ぶ。1バーツから20,000バーツまで
• 覚えた単語はすべて間隔反復の復習へ

リアルな場面
• 12の日常シーン:家族との夕食、タクシー、レストラン、大家さん、ビザオフィス、市場、薬局、セブン-イレブン、マッサージ、ホテルのチェックイン、バイクのレンタル、カフェ
• あなたに合った丁寧な語尾:khráp または khâ

1日10分
• 毎朝わかりやすいプラン
• 2つのボタンで間隔反復の復習
• ローマ字表記のオン・オフ、ループ付き/ループなしのタイ文字フォント
• 日本語、英語、ドイツ語、フランス語、スペイン語、ロシア語、韓国語、中国語に対応

SIANG PREMIUM
7日間の無料トライアル付き年間プラン、月間プラン、または一度きりの買い切り。お支払いは購入確認時にApple IDに請求されます。サブスクリプションは、現在の期間が終了する24時間以上前に解約しない限り自動的に更新されます。管理と解約はApp Storeのアカウント設定から行えます。

利用規約: {TERMS}
プライバシーポリシー: {PRIVACY}""",
)

L["ko"] = dict(
    name="Siang: 태국어와 성조 배우기",
    subtitle="성조, 태국 문자, 실전 표현",
    keywords="태국,태국어공부,알파벳,단어,발음,회화,여행,방콕,푸켓,치앙마이,읽기,초보,독학",
    promo="태국어의 다섯 성조를 듣고, 자음 44개를 읽고, 일상 단어 350개 이상을 익히고, 택시부터 비자 사무소까지 12가지 상황을 연습하세요.",
    description=f"""Siang은 매일 듣는 태국어를 가르쳐요. 먼저 성조, 다음은 문자, 그리고 꼭 필요한 단어와 대화까지.

성조
• 무료 성조 테스트로 다섯 성조 중 무엇을 놓치는지 알 수 있어요
• 매일 하는 성조 듣기 연습이 틀린 성조를 다시 불러와요
• 성조 거울이 내 음높이를 모델 음성 위에 그려 차이를 보여 줘요

문자
• 자음 44개 전부를 짧은 레슨 24개로, 자음 등급별 색상 구분
• 글자마다 핵심 단어와 예시 단어
• 모음, 성조 부호, 성조 규칙을 차근차근
• 실제 간판, 메뉴, 메시지 읽기

단어
• 12가지 주제, 일상 단어와 표현 288개: 생존 태국어, 숫자, 쇼핑, 음식, 음료, 이동, 시간, 가족, 집, 건강, 감정, 장소
• 가격 듣기: 태국어로 가격을 듣고 숫자를 골라요. 1밧부터 20,000밧까지
• 배운 단어는 모두 간격 반복 복습으로

실생활
• 12가지 일상 장면: 가족 저녁 식사, 택시, 식당, 집주인, 비자 사무소, 시장, 약국, 세븐일레븐, 마사지, 호텔 체크인, 오토바이 대여, 카페
• 나에게 맞는 공손한 어미: khráp 또는 khâ

하루 10분
• 매일 아침 명확한 학습 계획
• 버튼 두 개로 하는 간격 반복 복습
• 로마자 표기 켜기/끄기, 고리 있는/없는 태국어 글꼴
• 한국어, 영어, 독일어, 프랑스어, 스페인어, 러시아어, 일본어, 중국어 지원

SIANG PREMIUM
7일 무료 체험이 포함된 연간 구독, 월간 구독 또는 1회 평생 구매. 결제는 구매 확인 시 Apple ID로 청구됩니다. 구독은 현재 기간이 끝나기 최소 24시간 전에 해지하지 않으면 자동으로 갱신됩니다. App Store 계정 설정에서 관리하거나 해지할 수 있어요.

이용 약관: {TERMS}
개인정보 처리방침: {PRIVACY}""",
)

L["zh-Hans"] = dict(
    name="Siang:学泰语和声调",
    subtitle="声调、泰文字母与实用短语",
    keywords="泰国,泰文,字母,单词,发音,口语,会话,旅游,曼谷,普吉岛,清迈,入门,自学",
    promo="听懂泰语的五个声调,读懂全部 44 个辅音,学会 350 多个日常单词,并在从出租车到签证处的 12 个真实场景中练习。",
    description=f"""Siang 教你每天都会听到的泰语:先学声调,再学文字,然后是你需要的单词和对话。

声调
• 免费声调测试,找出五个声调中你听不出的那几个
• 每日声调听力练习,反复巩固你听错的声调
• 声调镜把你的音高画在示范语音上,差别一目了然

文字
• 全部 44 个辅音,分成 24 节短课,按辅音类别用颜色区分
• 每个字母都配有关键词和例词
• 元音、声调符号和声调规则,循序渐进
• 读懂真实的招牌、菜单和消息

单词
• 12 个主题,288 个日常单词和短语:生存泰语、数字、购物、食物、饮品、出行、时间、家人、住房、健康、感受、城里的地方
• 价格听力:听泰语说出的价格,选出数字,从 1 到 20,000 泰铢
• 学过的每个单词都会进入间隔复习

真实生活
• 12 个日常场景:家庭晚餐、出租车、餐厅、房东、签证处、市场、药店、7-Eleven、按摩、酒店入住、租摩托车、咖啡店
• 适合你的礼貌语气词:khráp 或 khâ

每天 10 分钟
• 每天早上一份清晰的计划
• 两个按钮完成间隔复习
• 罗马音可开可关,泰文字体可选带圈或无圈
• 支持中文、英语、德语、法语、西班牙语、俄语、日语和韩语

SIANG PREMIUM
包年订阅(含 7 天免费试用)、包月订阅,或一次性终身购买。确认购买时将从你的 Apple ID 扣款。除非在当前周期结束前至少 24 小时取消,订阅将自动续订。你可以在 App Store 账户设置中管理或取消订阅。

使用条款: {TERMS}
隐私政策: {PRIVACY}""",
)

# --- 1.2 ASO update (see the ASO analysis, 25.12.2026) ---------------------------------
# Title carries the exact phrase "Thai Tones" (low competition); subtitle carries "Thai Alphabet",
# "Words", "Phrases"; keywords never repeat a word already in title or subtitle.
ASO_12 = {
    "en-US": ("Siang: Learn Thai Tones", "Thai Alphabet, Words & Phrases",
              "language,speak,read,script,vocabulary,pronunciation,beginners,lessons,offline,travel,expat,bangkok"),
    "de-DE": ("Siang: Thai lernen & Töne", "Thai Alphabet, Wörter & Sätze",
              "thailändisch,sprache,vokabeln,aussprache,lesen,sprechen,anfänger,offline,reise,urlaub,bangkok,kurs"),
    "fr-FR": ("Siang : apprendre le thaï", "Tons, alphabet, mots, phrases",
              "thaïlandais,langue,thaïlande,vocabulaire,prononciation,lecture,parler,débutant,cours,voyage,bangkok"),
    "es-ES": ("Siang: aprende tailandés", "Tonos, alfabeto y frases",
              "idioma,tailandia,vocabulario,palabras,pronunciación,leer,hablar,principiantes,curso,viaje,bangkok"),
    "ru": ("Siang: тайский язык и тоны", "Алфавит, слова и фразы",
           "таиланд,тайланд,учить,лексика,произношение,чтение,разговорник,курс,офлайн,паттайя,пхукет,бангкок"),
    "ja": ("Siang：タイ語と声調を学ぶ", "タイ文字・単語・使えるフレーズ",
           "タイ,文字,語彙,発音,会話,旅行,勉強,初心者,読み方,独学,オフライン,バンコク,プーケット,チェンマイ"),
    "ko": ("Siang: 태국어와 성조 배우기", "태국 문자, 단어, 회화 표현",
           "태국어공부,알파벳,발음,말하기,여행,방콕,푸켓,치앙마이,읽기,초보,독학,오프라인,단어장"),
    "zh-Hans": ("Siang：学泰语和声调", "泰文字母、单词与实用短语",
                "泰国,泰文,发音,口语,会话,旅游,曼谷,普吉岛,清迈,入门,自学,离线,零基础"),
}
for _loc, (_n, _s, _k) in ASO_12.items():
    L[_loc]["name"], L[_loc]["subtitle"], L[_loc]["keywords"] = _n, _s, _k

# English storefronts outside the US read their own locale; without one they fall back to en-US
# and its keywords. UK and Australia are top source markets for Thailand.
for _loc, _k in (("en-GB", "language,speak,read,script,vocabulary,pronunciation,beginners,offline,holiday,phrasebook,phuket"),
                 ("en-AU", "language,speak,read,script,vocabulary,pronunciation,beginners,offline,holiday,phrasebook,phuket")):
    L[_loc] = dict(L["en-US"], keywords=_k)
# Mexico (and US Spanish speakers) get the Spanish listing.
L["es-MX"] = dict(L["es-ES"])

WHATS_NEW = {'en-US': 'New in 1.1\n• Words: 12 topic decks with 288 everyday words and phrases, all feeding your spaced review\n• Price Ear: hear a price in Thai and pick the number, from 1 to 20,000 baht\n• Six new scenes: pharmacy, 7-Eleven, massage, hotel check-in, motorbike rental, coffee shop\n• Siang now also speaks German, French, Spanish, Russian, Japanese, Korean and Chinese', 'de-DE': 'Neu in 1.1\n• Wörter: 12 Themen mit 288 Alltagswörtern und -sätzen, alle in deiner verteilten Wiederholung\n• Preis-Ohr: Hör einen Preis auf Thai und wähle die Zahl, von 1 bis 20.000 Baht\n• Sechs neue Szenen: Apotheke, 7-Eleven, Massage, Hotel-Check-in, Rollerverleih, Café\n• Siang gibt es jetzt auch auf Deutsch, Französisch, Spanisch, Russisch, Japanisch, Koreanisch und Chinesisch', 'fr-FR': "Nouveautés de la 1.1\n• Mots : 12 thèmes, 288 mots et expressions du quotidien, tous intégrés à ta révision espacée\n• Oreille des prix : écoute un prix en thaï et choisis le nombre, de 1 à 20 000 bahts\n• Six nouvelles scènes : pharmacie, 7-Eleven, massage, arrivée à l'hôtel, location de scooter, café\n• Siang parle désormais aussi français, allemand, espagnol, russe, japonais, coréen et chinois", 'es-ES': 'Novedades de la 1.1\n• Palabras: 12 temas con 288 palabras y frases cotidianas, todas en tu repaso espaciado\n• Oído para precios: escucha un precio en tailandés y elige el número, de 1 a 20.000 bahts\n• Seis escenas nuevas: farmacia, 7-Eleven, masaje, check-in en el hotel, alquiler de moto, cafetería\n• Siang ya está también en español, alemán, francés, ruso, japonés, coreano y chino', 'ru': 'Новое в 1.1\n• Слова: 12 тем, 288 слов и фраз на каждый день — все попадают в интервальное повторение\n• «Слух на цены»: услышь цену на тайском и выбери число — от 1 до 20 000 бат\n• Шесть новых сцен: аптека, 7-Eleven, массаж, заселение в отель, аренда байка, кофейня\n• Siang теперь есть на русском, немецком, французском, испанском, японском, корейском и китайском', 'ja': 'バージョン1.1の新機能\n• 単語:12のテーマ、288の日常単語とフレーズ。すべて間隔反復の復習に追加されます\n• 値段リスニング:タイ語で値段を聞いて数字を選ぶ。1バーツから20,000バーツまで\n• 6つの新しいシーン:薬局、セブン-イレブン、マッサージ、ホテルのチェックイン、バイクのレンタル、カフェ\n• 日本語、ドイツ語、フランス語、スペイン語、ロシア語、韓国語、中国語に対応しました', 'ko': '1.1의 새로운 기능\n• 단어: 12가지 주제, 일상 단어와 표현 288개. 모두 간격 반복 복습에 추가돼요\n• 가격 듣기: 태국어로 가격을 듣고 숫자를 골라요. 1밧부터 20,000밧까지\n• 새로운 장면 6가지: 약국, 세븐일레븐, 마사지, 호텔 체크인, 오토바이 대여, 카페\n• 이제 한국어, 독일어, 프랑스어, 스페인어, 러시아어, 일본어, 중국어를 지원해요', 'zh-Hans': '1.1 版新内容\n• 单词:12 个主题,288 个日常单词和短语,全部进入你的间隔复习\n• 价格听力:听泰语说出的价格,选出数字,从 1 到 20,000 泰铢\n• 6 个新场景:药店、7-Eleven、按摩、酒店入住、租摩托车、咖啡店\n• Siang 现已支持中文、德语、法语、西班牙语、俄语、日语和韩语'}
for _loc, _text in WHATS_NEW.items():
    L[_loc]["whats_new"] = _text
for _loc, _src in (("en-GB", "en-US"), ("en-AU", "en-US"), ("es-MX", "es-ES")):
    L[_loc]["whats_new"] = WHATS_NEW[_src]

import importlib.util as _ilu
_spec = _ilu.spec_from_file_location("l10n", pathlib.Path(__file__).resolve().parent.parent / "scripts" / "l10n.py")
_l10n = _ilu.module_from_spec(_spec); _spec.loader.exec_module(_l10n)
for _loc in ("ja", "zh-Hans"):
    for _field in ("name", "subtitle", "promo", "description", "whats_new"):  # keywords keep ASCII commas
        L[_loc][_field] = _l10n.cjk_punct(_loc, L[_loc][_field])

LIMITS = dict(name=30, subtitle=30, keywords=100, promo=170, description=4000, whats_new=4000)

def check():
    bad = []
    for loc, f in L.items():
        for k, lim in LIMITS.items():
            n = len(f[k])
            if n > lim:
                bad.append(f"{loc} {k}: {n} > {lim}")
        kw = f["keywords"]
        if ", " in kw:
            bad.append(f"{loc} keywords: spaces after commas waste characters")
        words = set(w.lower() for w in kw.split(","))
        if len(words) != len(kw.split(",")):
            bad.append(f"{loc} keywords: duplicates")
        shown = set(re.findall(r"[^\W\d_]+", (f["name"] + " " + f["subtitle"]).lower()))
        repeated = [k for k in kw.lower().split(",") if k in shown]
        if repeated:
            bad.append(f"{loc} keywords repeat title/subtitle words (wasted characters): {repeated}")
        for url in (TERMS, PRIVACY):
            if url not in f["description"]:
                bad.append(f"{loc} description: missing {url}")
        if "24" not in f["description"]:
            bad.append(f"{loc} description: renewal terms missing")
        for word in ("native", "recorded", "Muttersprachler", "natif", "nativo", "носител", "ネイティブ", "원어민", "母语"):
            if word.lower() in f["description"].lower():
                bad.append(f"{loc} description: claims native audio ({word})")
    return bad

if __name__ == "__main__":
    out = pathlib.Path(__file__).with_name("listing.json")
    out.write_text(json.dumps(L, ensure_ascii=False, indent=2) + "\n")
    for loc, f in L.items():
        print(f"{loc:8} name {len(f['name']):2}  sub {len(f['subtitle']):2}  kw {len(f['keywords']):3}  promo {len(f['promo']):3}  desc {len(f['description']):4}")
    problems = check()
    print("\n".join(problems) or "store listing: OK")
    sys.exit(1 if problems else 0)
