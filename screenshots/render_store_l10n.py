"""Localized App Store screenshots: the six boards of render_store.py in de, fr, es, ru, ja, ko, zh-Hans.

  python3 render_store_l10n.py [lang ...]     # default: all seven

Captions are written for the store; app UI words come from the app's own table (l10n/strings.psv),
so the screenshots say what the app says. Chinese and Japanese get full-width punctuation the same way
the app does (scripts/l10n.py cjk_punct). Headlines shrink to stay on two lines and the subline stays
clear of the mascot. Output: out/store63_<lang>/Siang-AppStore-63-<lang>-<n>.png at 1206x2622,
the size of the en-US set in App Store Connect, plus a 1320x2868 copy in out/store_<lang>/.
"""
import importlib.util
import sys
from pathlib import Path

from PIL import Image
from playwright.sync_api import sync_playwright

import render_store as rs

ROOT = Path(__file__).resolve().parent
REPO = Path("/home/claude/siang-ios")
LANGS = ["de", "fr", "es", "ru", "ja", "ko", "zh-Hans"]
COL = {l: i for i, l in enumerate(LANGS)}
CJK = {"ja": "Noto Sans CJK JP", "ko": "Noto Sans CJK KR", "zh-Hans": "Noto Sans CJK SC"}

spec = importlib.util.spec_from_file_location("l10n", REPO / "scripts" / "l10n.py")
l10n = importlib.util.module_from_spec(spec)
spec.loader.exec_module(l10n)


def app_table():
    rows = {}
    for line in (REPO / "l10n" / "strings.psv").read_text(encoding="utf-8").splitlines():
        if "|" not in line or line.startswith("#"):
            continue
        p = [x.strip() for x in line.split("|")]
        rows[p[0]] = p[1:]
    return rows


APP = app_table()


def app(key, lang, *args):
    text = APP[key][COL[lang]]
    for a in args:
        text = text.replace("%ld", str(a), 1)
    return text


# Board captions: (line 1, line 2, subline) per board and language.
CAPTIONS = {
    1: {"de": ("Sieh deine Töne.", "Korrigier sie.", "Deine Tonhöhe über der Vorbildstimme"),
        "fr": ("Vois tes tons.", "Corrige-les.", "Ta voix sur la voix modèle"),
        "es": ("Ve tus tonos.", "Corrígelos.", "Tu entonación sobre la voz modelo"),
        "ru": ("Видь свои тоны.", "Исправляй их.", "Твоя интонация поверх образца"),
        "ja": ("声調が見える。", "だから直せる。", "お手本の声にあなたの音程を重ねて表示"),
        "ko": ("성조를 보고", "바로잡으세요", "원어민 목소리 위에 내 음높이를 표시"),
        "zh-Hans": ("看见你的声调,", "马上纠正。", "你的音高叠在示范声音上")},
    2: {"de": ("Hör alle 5", "Thai-Töne", "3 Minuten am Tag, mehrere Stimmen"),
        "fr": ("Entends les 5", "tons thaïs", "3 minutes par jour, plusieurs voix"),
        "es": ("Oye los 5", "tonos tailandeses", "3 minutos al día, varias voces"),
        "ru": ("Различай все 5", "тайских тонов", "3 минуты в день, разные голоса"),
        "ja": ("タイ語の5声調を", "聞き分けよう", "1日3分、複数の声で"),
        "ko": ("태국어 성조 5개를", "구별하세요", "하루 3분, 여러 목소리로"),
        "zh-Hans": ("听清泰语的", "全部5个声调", "每天3分钟,多种声音")},
    3: {"de": ("Thai lesen in", "24 Lektionen", "Jeder Buchstabe mit einem Merkwort"),
        "fr": ("Lis le thaï en", "24 leçons", "Chaque lettre avec un mot pour la retenir"),
        "es": ("Lee tailandés en", "24 lecciones", "Cada letra con una palabra para recordarla"),
        "ru": ("Читай по-тайски", "за 24 урока", "Каждая буква со словом-подсказкой"),
        "ja": ("24レッスンで", "タイ文字が読める", "どの文字にも覚えやすい単語つき"),
        "ko": ("24개 레슨으로", "태국 문자 읽기", "모든 글자에 기억용 단어가 함께"),
        "zh-Hans": ("24节课", "读懂泰文", "每个字母都配一个助记词")},
    4: {"de": ("Farbcodiert", "nach Klasse", "Die Tonregel auf einen Blick"),
        "fr": ("Des couleurs", "par classe", "La règle du ton en un coup d'œil"),
        "es": ("Colores", "por clase", "La regla del tono de un vistazo"),
        "ru": ("Цвет", "по классам", "Правило тона с первого взгляда"),
        "ja": ("子音の分類を", "色で区別", "声調のルールがひと目でわかる"),
        "ko": ("자음 등급을", "색으로 구분", "성조 규칙을 한눈에"),
        "zh-Hans": ("辅音分类", "颜色区分", "一眼看懂声调规则")},
    5: {"de": ("Thai für dein", "echtes Leben", "Vermieter, Taxi, Visabüro, Familie"),
        "fr": ("Le thaï pour ta", "vraie vie", "Propriétaire, taxi, visa, famille"),
        "es": ("Tailandés para", "tu vida real", "Casero, taxi, oficina de visados, familia"),
        "ru": ("Тайский для", "реальной жизни", "Арендодатель, такси, визы, семья"),
        "ja": ("暮らしで使う", "タイ語", "大家さん、タクシー、ビザ窓口、家族"),
        "ko": ("실생활", "태국어", "집주인, 택시, 비자 사무소, 가족"),
        "zh-Hans": ("生活中", "用得上的泰语", "房东、出租车、签证处、家人")},
    6: {"de": ("10 Minuten", "am Tag", "Jeden Morgen ein klarer Plan"),
        "fr": ("10 minutes", "par jour", "Un plan clair chaque matin"),
        "es": ("10 minutos", "al día", "Un plan claro cada mañana"),
        "ru": ("10 минут", "в день", "Чёткий план каждое утро"),
        "ja": ("1日", "10分", "毎朝、やることがはっきり"),
        "ko": ("하루", "10분", "매일 아침 명확한 계획"),
        "zh-Hans": ("每天", "10分钟", "每天早上一个清晰的计划")},
}
EN_CAPTIONS = {
    1: ("See your tones.", "Fix them.", "Your pitch over the model voice"),
    2: ("Hear all 5", "Thai tones", "3 minutes a day, several voices"),
    3: ("Read Thai in", "24 lessons", "Every letter with a word to remember it"),
    4: ("Color-coded", "by class", "Know the tone rule at a glance"),
    5: ("Thai for your", "real life", "Landlord, taxi, visa office, family"),
    6: ("10 minutes", "a day", "A clear plan every morning"),
}

# Words the app does not have in this exact form, written for these screens.
OWN = {
    "doesnt_burn": {"de": "Brennt neues Holz nicht?", "fr": "Le bois neuf ne brûle pas ?",
                    "es": "¿No arde la madera nueva?", "ru": "Новое дерево не горит?",
                    "ja": "新しい木は燃えないの?", "ko": "새 나무는 안 타요?", "zh-Hans": "新木头不会烧吗?"},
    "start_hi": {"de": ("Beginne ", " höher"), "fr": ("Commence ", " plus haut"), "es": ("Empieza ", " más alto"),
                 "ru": ("Начни ", " выше"), "ja": ("", "は高めに始めて"), "ko": ("", "는 더 높게 시작"),
                 "zh-Hans": ("", " 起音再高一点")},
    "next_high": {"de": "Als Nächstes: Hochklasse", "fr": "Ensuite : classe haute", "es": "Siguiente: clase alta",
                  "ru": "Далее: высокий класс", "ja": "次は: 高子音", "ko": "다음: 고자음", "zh-Hans": "下一步: 高辅音"},
    "new_scene": {"de": "Neue Szene", "fr": "Nouvelle scène", "es": "Escena nueva", "ru": "Новая сцена",
                  "ja": "新しいシーン", "ko": "새 장면", "zh-Hans": "新场景"},
    "refusal": {"de": "Klingt nach Ablehnung. Versuch", "fr": "On dirait un refus. Essaie",
                "es": "Suena a negativa. Prueba", "ru": "Похоже на отказ. Попробуй",
                "ja": "断っているように聞こえます。こう言ってみて:", "ko": "거절처럼 들려요. 이렇게 해 보세요:",
                "zh-Hans": "听起来像拒绝。试试:"},
}


def pairs(lang):
    """(English source snippet, localized snippet) for every board and screen."""
    o = {k: v[lang] for k, v in OWN.items()}
    out = []
    for n, by_lang in CAPTIONS.items():
        a, b, sub = by_lang[lang]
        ea, eb, esub = EN_CAPTIONS[n]
        a2, b2, sub2 = (l10n.cjk_punct(lang, t) for t in (a, b, sub))
        out += [(f">{ea}<br>{eb}</h1>", f">{a2}<br>{b2}</h1>"), (f">{esub}</p>", f">{sub2}</p>")]
    ui = {
        "Tone Mirror": app("Tone Mirror", lang), "Model voice": app("Model voice", lang), "You": app("You", lang),
        "Which tone?": app("Which tone?", lang), "not": app("not", lang),
        "Mid": app("Mid", lang), "Low": app("Low", lang), "Falling": app("Falling", lang),
        "High": app("High", lang), "Rising": app("Rising", lang),
        "Continue": app("Continue", lang), "Script": app("Script", lang),
        "High class": app("High class", lang), "Middle class": app("Middle class", lang),
        "Low class": app("Low class", lang), "Say it aloud": app("Say it aloud", lang),
        "TONE EAR": app("TONE EAR", lang), "Letters": app("Letters", lang), "Review": app("Review", lang),
        "Partner's family": app("Partner's family", lang), "Today": app("Today", lang),
        "bag": app("bag", lang), "charcoal": app("charcoal", lang), "if": app("if", lang),
        "near": app("near", lang), "far": app("far", lang),
        "Have you eaten yet?": app("Have you eaten yet?", lang), "I've eaten.": app("I've eaten.", lang),
        "Not yet, very hungry.": app("Not yet, very hungry.", lang), "No.": app("No.", lang),
        "3 min": app("%ld min", lang, 3), "6 min": app("%ld min", lang, 6),
        "Lesson 10": app("Lesson %ld", lang, 10),
        "Start · 3 min": f'{app("Start", lang)} · {app("%ld min", lang, 3)}',
        "Next: high class": o["next_high"], "New scene": o["new_scene"],
        "Doesn't new wood burn?": o["doesnt_burn"],
        "thǒ thǔng · bag": f'thǒ thǔng · {app("bag", lang)}',
        "High class · th": f'{app("High class", lang)} · th',
    }
    for en, loc in ui.items():
        out.append((f">{en}<", f">{l10n.cjk_punct(lang, loc)}<"))
    letters = app("%ld/44 letters", lang, 18)
    out += [(">18 of 44 letters<", f">{letters}<"), ('aria-label="18 of 44 letters"', f'aria-label="{letters}"'),
            ("'Correct! Continue'", repr(l10n.cjk_punct(lang, app("Correct! Continue", lang)))),
            ("'Continue'", repr(l10n.cjk_punct(lang, app("Continue", lang)))),
            ("<span>Start <span", f"<span>{o['start_hi'][0]}<span"),
            ("</span> higher</span>", f"</span>{l10n.cjk_punct(lang, o['start_hi'][1])}</span>"),
            ("Sounds like a refusal. Try <span", f"{l10n.cjk_punct(lang, o['refusal'])} <span")]
    return out


FIT = """() => {
  const h1 = document.querySelector('h1'), p = h1.parentElement.querySelector('p');
  let hs = 132;
  while (h1.getBoundingClientRect().height > hs * 2.1 && hs > 72) { hs -= 4; h1.style.fontSize = hs + 'px'; }
  const m = [...document.querySelectorAll('div')].find(d => d.style.position === 'absolute' && d.firstElementChild
      && d.firstElementChild.tagName.toLowerCase() === 'svg' && +d.firstElementChild.getAttribute('width') >= 200
      && +d.firstElementChild.getAttribute('width') <= 260);
  const mb = m ? m.getBoundingClientRect() : null;
  p.style.whiteSpace = 'nowrap';
  p.style.width = 'fit-content';
  let ps = 50;
  const bad = () => {
    const r = p.getBoundingClientRect();
    if (r.right > 1210) return true;
    return !!(mb && r.bottom > mb.top + 40 && r.right > mb.left - 10 && r.left < mb.right);
  };
  while (bad() && ps > 34) { ps -= 2; p.style.fontSize = ps + 'px'; }
  let wrapped = false;
  if (bad()) {
    wrapped = true;
    p.style.whiteSpace = 'normal';
    p.style.maxWidth = (mb && mb.left > 600 ? mb.left - 140 : 1100) + 'px';
  }
  // Long words in the small cards of the Today screen.
  const shrink = (el, box, min) => { let f = parseFloat(getComputedStyle(el).fontSize);
    while (box.scrollWidth > box.clientWidth + 1 && f > min) { f -= 0.5; el.style.fontSize = f + 'px'; } };
  const review = document.querySelector('a[href="Review.dc.html"]');
  if (review) shrink(review.querySelector('span.disp'), review, 12);
  document.querySelectorAll('span, div, p').forEach(el => {
    if (el.children.length === 0 && el.scrollWidth > el.clientWidth + 2 && getComputedStyle(el).overflow === 'hidden')
      el.dataset.clipped = '1';
  });
  return {h1: hs, p: ps, wrapped, bottom: Math.round(p.getBoundingClientRect().bottom),
          clipped: [...document.querySelectorAll('[data-clipped]')].map(e => e.textContent.trim()).slice(0, 4)};
}"""


def main(langs):
    tmp = ROOT / "out" / "render"
    tmp.mkdir(parents=True, exist_ok=True)
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--allow-file-access-from-files"])
        page = browser.new_page(viewport={"width": 1320, "height": 2868}, device_scale_factor=1, reduced_motion="reduce")
        for lang in langs:
            big, small = ROOT / "out" / f"store_{lang}", ROOT / "out" / f"store63_{lang}"
            big.mkdir(parents=True, exist_ok=True)
            small.mkdir(parents=True, exist_ok=True)
            subs = pairs(lang)
            for i in range(1, 7):
                html = rs.build(f"Store{i}")
                for en, loc in subs:
                    html = html.replace(en, loc)
                html = html.replace('<html>', f'<html lang="{lang}">', 1)
                html = html.replace('justify-content: space-between; align-items: baseline"',
                                    'justify-content: space-between; align-items: baseline; gap: 6px"')
                html = html.replace('<a href="Review.dc.html" style="flex-grow: 1; display: flex;',
                                    '<a href="Review.dc.html" style="flex-grow: 1; display: flex; gap: 8px; min-width: 0;')
                if lang in CJK:
                    html = html.replace("system-ui", f"'{CJK[lang]}', system-ui")
                path = tmp / f"Store{i}-{lang}.html"
                path.write_text(html, encoding="utf-8")
                page.goto(path.as_uri())
                page.evaluate("window.__render()")
                page.evaluate("document.fonts.ready")
                page.wait_for_timeout(300)
                fit = page.evaluate(FIT)
                left = page.evaluate("""() => [...document.querySelectorAll('body *')].filter(e =>
                    e.children.length === 0 && /\\b(the|your|and|with|Start|Continue|letters|min)\\b/.test(e.textContent)
                    && !e.closest('svg')).map(e => e.textContent.trim()).slice(0, 5)""")
                out = big / f"Siang-AppStore-{lang}-{i}.png"
                page.screenshot(path=str(out), clip={"x": 0, "y": 0, "width": 1320, "height": 2868})
                Image.open(out).convert("RGB").resize((1206, 2622), Image.LANCZOS).save(
                    small / f"Siang-AppStore-63-{lang}-{i}.png")
                print(lang, i, fit, ("ENGLISH LEFT: " + repr(left)) if left else "")
        browser.close()


if __name__ == "__main__":
    main(sys.argv[1:] or LANGS)
