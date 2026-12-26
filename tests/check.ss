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

(test "Digit conversion preserves punctuation, signs, scripts outside the three sets and user text"
  (define source (string-copy "USB 3.۰ | −١٢٫۵ V 👩‍💻 ०"))
  (expect (i:ascii-digits source) => "USB 3.0 | −12٫5 V 👩‍💻 ०")
  (expect (i:localize-digits "FA_IR" source) => "USB ۳.۰ | −۱۲٫۵ V 👩‍💻 ०")
  (expect (i:localize-digits 'ar-EG source) => "USB ٣.٠ | −١٢٫٥ V 👩‍💻 ०")
  (expect (i:localize-digits 'fr source) => (i:ascii-digits source))
  (expect source => "USB 3.۰ | −١٢٫۵ V 👩‍💻 ०")
  (expect (i:ascii-digits "") => "")
  (let ([ascii (string-copy "0123456789")])
    (expect (eq? ascii (i:ascii-digits ascii)))
    (for-each
      (lambda (s)
        (expect (i:ascii-digits s) => ascii)
        (expect (i:localize-digits 'fa s) => "۰۱۲۳۴۵۶۷۸۹")
        (expect (i:localize-digits 'ar s) => "٠١٢٣٤٥٦٧٨٩"))
      (list ascii "۰۱۲۳۴۵۶۷۸۹" "٠١٢٣٤٥٦٧٨٩"))))

(test "Whole fields use exact decimals, signed directional prefixes and one punctuation convention"
  (expect (i:parse-number "FA_ir" "  −۱٬۲۳۴٫۵۰  ") => -2469/2)
  (expect (i:parse-number 'ar "\x61c;-١٢٣٬٤٥٦٫٧٠") => -1234567/10)
  (expect (i:parse-number 'fa "\x200e;−۳٫۰") => -3)
  (expect (i:parse-number 'en "\x200f;+42") => 42)
  (expect (i:parse-number 'en-US "1,23٤,۵۶۷.۸۹") => 123456789/100)
  (expect (i:parse-number 'ar-EG "+.5") => 1/2)
  (expect (i:parse-number 'fa "-٫۲۵") => -1/4)
  (expect (i:parse-number 'fa "1,200.20") => 6001/5)
  (expect (i:parse-number 'en "-0.00") => 0)
  (expect (i:parse-number 'fr "9007199254740993.01") => 900719925474099301/100)
  (expect (i:parse-number 'fa (make-string 4096 #\۰)) => 0)
  (expect (i:parse-number 'en (make-string 4096 #\9)) => (- (expt 10 4096) 1))
  (expect (i:parse-number 'ar (string-append "٫" (make-string 4094 #\٠) "١")) => (/ 1 (expt 10 4095)))
  (expect (i:parse-number 'fa "۰۰۰۰۰۰۰۰۰۰۰۰۰۰۰۴۲٫۰۰۰۰۱") => 4200001/100000)
  (expect (not (i:parse-number 'fa (make-string 4097 #\0))))
  (expect (not (i:parse-number 'en "١٬٢٣٤")))
  (expect (not (i:parse-number 'en "۴٫۲")))
  (expect-raises condition? (i:parse-number 'en 42)))

(test "Invalid group widths, syntax, suffixes and incomplete edits stay invalid"
  (for-each
    (lambda (s)
      (for-each (lambda (lang) (expect (not (i:parse-number lang s)))) '(fa ar en)))
    '("" " " "+" "-" "−" "." "٫" "1." "۱٫" ".-" "++2" "1−2" "- 2" "2-"
      "12,34" "1234,567" ",123" "1,234," "1,,234" "1,23,456" "1,2345" "1,2.3" "1.2,345"
      "٬۱۲۳" "۱٬۲۳" "۱٬۲۳٫۴" "۱٬۲۳۴٬" "۱٬۲۳۴.۰۰" "1,234٫50" "1٬234,567" "۱٫۲٫۳"
      "1.2.3" "3 000" "1\x200e;2" "\x61c;123" "1\x0;2" "1e9" "1/2" "0x20" "#e3" "+nan.0"
      "-inf.0" "12 V" "10k" "5%" "٫" "۱،۲۳۴" "०")))

(test "Every formatted scale round-trips exactly after rounding"
  (for-each
    (lambda (locale)
      (do ([places 0 (+ places 1)]) ((> places 12))
        (let ([factor (expt 10 places)])
          (for-each
            (lambda (x)
              (let* ([text (i:number-text locale x places)]
                     [value (i:parse-number locale text)])
                (expect (and value (exact? value)))
                (expect value => (/ (round (* (exact x) factor)) factor))
                (expect (i:number-text locale value places) => text)))
            '(0 -1 999 1000 1000000 123456789012345678901234567890
              1/3 -19999/20 1/200 -3/200 2.5 -1234.125)))))
    '(en fa ar)))
