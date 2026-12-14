# moi-i18n

Translate messages, choose English and Persian plurals and mirror layout direction.

Requires moi 0.34.0 or later in 0.x. Supports Windows x64, Android ARM64 and Android x86_64. Uses public moi libraries with no native plugins, permissions or external dependencies.

```sh
moi add moi-i18n@0.1.0
```

```scheme
(import (prefix (moi-i18n) lang/))
(lang/plural 'fa 3 "یادداشت" "یادداشت‌ها")
```

Use `(lang/translate '((en (hello . "Hello ~a")) (fa (hello . "سلام ~a"))) "fa-IR" 'hello "رضا")` for trusted format strings. Locale tags resolve to a base language, then English for missing keys. Missing translations in both languages raise an error.

`plural` selects between two **integer** cardinal forms for English or Persian. `number-text` groups integers and substitutes Persian digits for fa. `direction` returns rtl for fa, ar, he and ur. `orient` mirrors a list of layout children for those languages. Keep text in logical order and let the renderer shape it. This release has no date, currency, fractional plural or general CLDR data.

## Development

Run the host checks with `scheme --libdirs "src;../moi/scheme" --script tests/check.ss` from this repository beside a moi checkout. On Unix use a colon between directories. Build a deterministic archive with `moi publish . --output out`. The [MIT license](LICENSE) covers this package.
