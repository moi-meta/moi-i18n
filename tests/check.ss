(import (chezscheme) (moi test) (prefix (moi-i18n) i:))

(test "Locale fallback and right-to-left ordering"
  (define table '((en (greet . "Hi ~a") (next . "Next")) (fa (greet . "سلام ~a"))))
  (expect (i:translate table "fa-IR" 'greet "رضا") => "سلام رضا")
  (expect (i:translate table 'fa 'next) => "Next")
  (expect (eq? (i:plural 'fa 0 'one 'other) 'one))
  (expect (eq? (i:plural 'en 0 'one 'other) 'other))
  (expect (eq? (i:plural 'en 1 'one 'other) 'one))
  (expect (i:number-text 'fa -1200304) => "-۱٬۲۰۰٬۳۰۴")
  (expect (i:number-text 'en 123) => "123")
  (expect (i:orient "FA_IR" '(back next)) => '(next back)))

(test "Fallback follows regional and script parents per message"
  (define catalog '((zh-Hant-TW (city . "臺北")) (zh-hant (save . "儲存"))
                    (zh (folder . "目录")) (en (open . "Open"))))
  (expect (i:locale-chain "ZH_Hant_TW") => '(zh-hant-tw zh-hant zh en))
  (expect (i:locale-chain 'en-US) => '(en-us en))
  (expect (i:locale-chain "en-US-u-nu-latn") => '(en-us-u-nu-latn en-us-u-nu en-us en))
  (expect (map (lambda (k) (i:translate catalog "zh_Hant_TW" k)) '(city save folder open))
          => '("臺北" "儲存" "目录" "Open"))
  (expect-raises error? (i:translate catalog 'ar 'absent)))

(test "Integer cardinal boundaries and fractional formatting"
  (expect (map (lambda (n) (i:plural-category 'ar n)) '(0 1 2 3 10 11 99 100 102 -103))
          => '(zero one two few few many many other other few))
  (expect (map (lambda (l) (i:plural-category l 1)) '(en fa zh ja ko)) => '(one one other other other))
  (expect (i:number-text 'ar -1234567/10 2) => "-١٢٣٬٤٥٦٫٧٠")
  (expect (i:number-text 'fa 19999/20 1) => "۱٬۰۰۰٫۰")
  (expect (i:number-text 'en -1/200 2) => "0.00")
  (expect-raises assertion-violation? (i:number-text 'fa +inf.0 2))
  (expect-raises assertion-violation? (i:number-text 'fa 1 13))
  (expect-raises assertion-violation? (i:plural-category 'en 1/2)))

(test "Validate Gregorian leap years and localize without changing calendars"
  (expect (i:date-text 'en 2024 2 29) => "02/29/2024")
  (expect (i:date-text "EN_GB" 2024 2 29) => "29/02/2024")
  (expect (i:date-text 'fa 2000 2 29) => "۲۰۰۰/۰۲/۲۹")
  (expect (i:date-text 'ar 2026 9 2) => "٠٢/٠٩/٢٠٢٦")
  (expect-raises assertion-violation? (i:date-text 'en 1900 2 29))
  (expect-raises assertion-violation? (i:date-text 'en 2026 4 31)))
