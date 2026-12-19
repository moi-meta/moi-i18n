# moi-i18n

Translate messages, choose English and Persian plurals and mirror layout direction.

This Scheme package uses public moi libraries. It adds no native plugin or permissions.

**[0.2.1](https://github.com/moi-meta/moi-i18n/releases/tag/v0.2.1)** · [moi SDK](https://github.com/moi-meta/moi#installation) 0.71.0 or later in the 0.x series

**Targets** Windows x64, Linux x64, macOS ARM64 and x64, Android ARM64 and x86-64

The [editor metadata](moi-editor.json) ships with this version. Run `moi deps .` in your project to load it in VS Code and Zed. For an older SDK, keep the [previous release](https://github.com/moi-meta/moi-i18n/releases/tag/v0.2.0).

## Use in a project

Run from the directory containing `moi.json`.

```sh
moi add moi-i18n@0.2.1
```

```scheme
(import moi-i18n:language)

(def messages
  '((en (hello . "Hello ~a"))
    (fa (hello . "سلام ~a"))))

(language/translate messages "fa-IR" 'hello "رضا")
(language/plural 'fa 3 "یادداشت" "یادداشت‌ها")
```

Use trusted format strings. The first call formats the Persian greeting. Locale tags resolve to a base language, then English for missing keys. Missing translations in both languages raise an error.

`plural` selects between two **integer** cardinal forms for English or Persian. `number-text` groups integers and substitutes Persian digits for fa. `direction` returns rtl for fa, ar, he and ur. `orient` mirrors a list of layout children for those languages. Keep text in logical order and let the renderer shape it. This release has no date, currency, fractional plural or general CLDR data.

See [Folio](https://github.com/moi-meta/moi/tree/main/examples/folio) for a working example.

## Development

For the host checks, use [moi 0.61.0 or later](https://github.com/moi-meta/moi/blob/main/docs/testing.md#testing-an-app). Run `scheme --libdirs "src;../moi/scheme" --script tests/check.ss` from this repository beside a moi checkout. On Unix use a colon between directories. Build a deterministic archive with `moi publish . --output out`. The [MIT license](LICENSE) covers this package.
