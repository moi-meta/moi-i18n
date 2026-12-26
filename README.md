# moi-i18n

Translate regional messages, convert digits, parse and format localized numbers, choose integer plurals and display Gregorian dates.

**0.7.0** for moi 2.0.0 · [API reference](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0) · [Registry](https://moi-meta.github.io/moi-registry/?package=moi-i18n@0.7.0) · [For moi 1.1](https://github.com/moi-meta/moi-i18n/tree/v0.5.0)

This Scheme package uses public moi libraries. It adds no native plugin or permissions.

**Targets** Windows x64, Linux x64, macOS ARM64 and x64, Android ARM64 and x86-64

The [editor metadata](moi-editor.json) ships with this version. Run `moi deps .` in your project to load it in VS Code and Zed.

## Use in a project

Run from the directory containing `moi.json`.

```sh
moi add moi-i18n@0.7.0 --registry https://moi-meta.github.io/moi-registry/registry-sdk2.json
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

## Localized numeric input

```scheme
(import moi-i18n:i18n)

(i18n/ascii-digits "A۰١2")               ; "A012"
(i18n/localize-digits :fa "A-007")       ; "A-۰۰۷"
(i18n/parse-number :fa "−۱٬۲۳۴٫۵۰")      ; -2469/2
(i18n/parse-number :ar "١٢٫٥")          ; 25/2
(i18n/parse-number :en "12,34")          ; #f

(defn submitted-amount [locale text]
  (let [n (i18n/parse-number locale text)]
    (and n (<= 0 n 10000) n)))
```

Keep the original string in the field while editing. Parse on submission
or blur, then check the application's range. An incomplete draft such as
`"-"` or `"۱٫"` returns `#f`. Zero is valid. Use `number-text` to display
the result at the desired precision. Parsing preserves its exact numeric
value, so `"1.50"` and `"1.5"` both give `3/2`.

| Input | Accepted |
| --- | --- |
| Digits | Latin `012`, Persian `۰۱۲` and Arabic-Indic `٠١٢`, including mixed keyboards |
| All locales | Optional comma grouping, period decimal point, e.g. `1,234.50` or `.5` |
| Persian and Arabic | Also `۱٬۲۳۴٫۵۰` and `٫۵`. Use a single punctuation convention per number. |
| Grouping | One to three digits in the first group, exactly three in every following group. Ungrouped integers can be longer. |
| Sign | Optional `+`, `-` or `−`. A single Arabic letter mark, LRM or RLM can precede a sign. |
| Limits | Up to 4,096 characters including surrounding whitespace. Require a digit after a decimal point. |

Embedded spaces, exponents, fractions written with a slash, currency and
unit suffixes return `#f`. For identifiers or search, use the digit helpers
instead. They preserve leading zeroes, punctuation, signs and other text,
and may return the input string unchanged. Treat the result as read-only.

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

Run `scheme --libdirs "src;../moi/scheme" --script tests/bench.ss` for
seven-batch medians in nanoseconds and allocated bytes per operation. The
benchmark checks results on every pass and includes a 4,096-digit input.
Run `moi test --suite package-probe --source ../moi-i18n --target windows`
from the SDK checkout for the release probe. For a running emulator use
`--target x86_64 --serial emulator-5590` instead.

For the host checks, use [moi 2.0.0](https://github.com/moi-meta/moi/blob/v2.0.0/docs/testing.md#testing-an-app). Run `scheme --libdirs "src;../moi/scheme" --script tests/check.ss` from this repository beside a moi checkout. On Unix use a colon between directories. Build a deterministic archive with `moi publish . --output out`. The [MIT license](LICENSE) covers this package.

## Public API

Select a call for its parameters, return value, examples and source. For local help use `moi api list moi-i18n`.

### `moi-i18n`

`(import moi-i18n:i18n)`

| Call | Purpose |
| --- | --- |
| [`(i18n/ascii-digits text)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/ascii-digits) | Normalize supported digits for search while preserving all other characters. |
| [`(i18n/localize-digits locale text)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/localize-digits) | Convert supported digits to the locale's script. |
| [`(i18n/parse-number locale text)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/parse-number) | Parse a complete decimal as an exact number or return `#f`. |
| [`(i18n/date-text locale year month day)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/date-text) | Format a validated Gregorian year (1–9999), month and day with localized digits and order. No calendar conversion. |
| [`(i18n/direction locale)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/direction) | Choose reading direction for a locale. |
| [`(i18n/language locale)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/language) | Extract the lowercase base language of a locale string or symbol. |
| [`(i18n/locale-chain locale)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/locale-chain) | Normalize a string or symbol locale, then visit successively shorter tags and finally English. |
| [`(i18n/number-text locale integer)`<br>`(i18n/number-text locale number places)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/number-text) | Group an exact integer or round a finite real to 0–12 decimal places, ties to even. Localize Persian and Arabic digits. |
| [`(i18n/orient locale items)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/orient) | Arrange a list for a locale's reading direction. |
| [`(i18n/plural locale count one other)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/plural) | Choose one for an exact integer in the one category, otherwise other. For all six Arabic forms use plural-category. |
| [`(i18n/plural-category locale count)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/plural-category) | Classify an exact integer for en, fa, ar, zh, ja or ko. Other languages use English rules. |
| [`(i18n/translate catalog locale key args ...)`](https://moi-meta.github.io/moi/v2.11.0/#moi-i18n@0.7.0/translate) | Look up a key from the most specific locale through its parents and English. Use trusted catalog format strings. |
