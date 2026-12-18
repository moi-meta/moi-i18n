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
