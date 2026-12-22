# moi-i18n

Translate regional messages, choose integer plurals and format localized numbers and Gregorian dates.

**0.6.0** for moi 2.0.0-beta.1 · [API reference](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0) · [Registry](https://moi-meta.github.io/moi-registry/?package=moi-i18n@0.6.0) · [For moi 1.1](https://github.com/moi-meta/moi-i18n/tree/v0.5.0)

Translate messages, select integer plural forms, mirror layout and format numbers and Gregorian dates.

This Scheme package uses public moi libraries. It adds no native plugin or permissions.

**Targets** Windows x64, Linux x64, macOS ARM64 and x64, Android ARM64 and x86-64

The [editor metadata](moi-editor.json) ships with this version. Run `moi deps .` in your project to load it in VS Code and Zed.

## Use in a project

Run from the directory containing `moi.json`.

```sh
moi add moi-i18n@0.6.0
```

```scheme
(import moi-i18n:language)

(def messages
  '((en (hello . "Hello ~a"))
    (fa (hello . "سلام ~a"))))

(language/translate messages "fa-IR" 'hello "رضا")
(language/plural 'fa 3 "یادداشت" "یادداشت‌ها")
(language/plural-category 'ar 3)  ; few
(language/number-text 'fa 1234.5 2)  ; "۱٬۲۳۴٫۵۰"
(language/date-text 'en-GB 2024 2 29)  ; "29/02/2024"
```

Use trusted format strings. The first call formats the Persian greeting. Lookup runs separately for each message. `(language/locale-chain "zh_Hant_TW")` returns `(zh-hant-tw zh-hant zh en)`. Matching ignores case and treats underscores as hyphens. Use one row per normalized tag. A missing key after English raises an error. This performs tag truncation, with no inferred regions or scripts.

## Supported formats

| Language | Integer categories | Digits and numeric Gregorian date |
| --- | --- | --- |
| English and fallback | one, other | Latin, MM/DD/YYYY or DD/MM/YYYY for en-GB |
| Persian | one (0 or 1), other | Persian, YYYY/MM/DD |
| Arabic | zero, one, two, few, many, other | Arabic-Indic, DD/MM/YYYY |
| Chinese, Japanese | other | Latin, YYYY/MM/DD |
| Korean | other | Latin, YYYY. MM. DD. |

`plural-category` uses the absolute count and the integer subset of the [Unicode cardinal rules](https://www.unicode.org/cldr/charts/49/supplemental/language_plural_rules.html). `plural` maps every category except one to its last argument. Use a case on the category when more forms are needed. Fractions are unsupported for plurals.

`number-text` groups integers in threes. Supply 0–12 decimal places for a finite real, with ties rounded to even. For exact decimal rounding use a rational such as `19999/20`. Dates require a valid Gregorian day in years 1–9999. The package does no time zone, currency, Solar Hijri or Islamic calendar conversion.

`direction` returns rtl for fa, ar, he and ur. `orient` mirrors a list of layout children for those languages. Keep text in logical order and let the renderer shape it.

See [Folio](https://github.com/moi-meta/moi/tree/main/examples/folio) for a working example.

## Development

For the host checks, use [moi 2.0.0-beta.1](https://github.com/moi-meta/moi/blob/v2.0.0-beta.1/docs/testing.md#testing-an-app). Run `scheme --libdirs "src;../moi/scheme" --script tests/check.ss` from this repository beside a moi checkout. On Unix use a colon between directories. Build a deterministic archive with `moi publish . --output out`. The [MIT license](LICENSE) covers this package.

## Public API

Select a call for its parameters, return value, examples and source. For local help use `moi api list moi-i18n`.

### `moi-i18n`

`(import moi-i18n:i18n)`

| Call | Purpose |
| --- | --- |
| [`(i18n/date-text locale year month day)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/date-text) | Format a validated Gregorian year (1–9999), month and day with localized digits and order. No calendar conversion. |
| [`(i18n/direction locale)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/direction) | Choose reading direction for a locale. |
| [`(i18n/language locale)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/language) | Extract the lowercase base language of a locale string or symbol. |
| [`(i18n/locale-chain locale)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/locale-chain) | Normalize a string or symbol locale, then visit successively shorter tags and finally English. |
| [`(i18n/number-text locale integer)`<br>`(i18n/number-text locale number places)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/number-text) | Group an exact integer or round a finite real to 0–12 decimal places, ties to even. Localize Persian and Arabic digits. |
| [`(i18n/orient locale items)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/orient) | Arrange a list for a locale's reading direction. |
| [`(i18n/plural locale count one other)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/plural) | Choose one for an exact integer in the one category, otherwise other. For all six Arabic forms use plural-category. |
| [`(i18n/plural-category locale count)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/plural-category) | Classify an exact integer for en, fa, ar, zh, ja or ko. Other languages use English rules. |
| [`(i18n/translate catalog locale key args ...)`](https://moi-meta.github.io/moi/v2.0.0-beta.1/#moi-i18n@0.6.0/translate) | Look up a key from the most specific locale through its parents and English. Use trusted catalog format strings. |
