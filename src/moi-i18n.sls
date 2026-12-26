(library (moi-i18n)
  (export language direction orient translate locale-chain
          plural plural-category number-text date-text ascii-digits
          localize-digits parse-number)
  (import (chezscheme))
  (define (string-map proc s)
    (let ([out (make-string (string-length s))])
      (do ([i 0 (+ i 1)]) ((= i (string-length s)) out)
        (string-set! out i (proc (string-ref s i))))))

  (define (tag locale)
    (let ([s (string-downcase (if (symbol? locale) (symbol->string locale) locale))])
      (string-map (lambda (c) (if (char=? c #\_) #\- c)) s)))
  (define (language locale)
    (let ([s (tag locale)])
      (let loop ([i 0])
        (if (or (= i (string-length s)) (char=? (string-ref s i) #\-))
            (string->symbol (substring s 0 i)) (loop (+ i 1))))))
  (define (direction locale)
    (if (memq (language locale) '(fa ar he ur)) 'rtl 'ltr))
  (define (orient locale items)
    (if (eq? 'rtl (direction locale)) (reverse items) items))

  ;; Drop a trailing extension singleton along with its last subtag.
  (define (locale-chain locale)
    (define s (tag locale))
    (define (parent end)
      (let loop ([i (- end 1)])
        (cond [(<= i 0) 0]
              [(not (char=? (string-ref s i) #\-)) (loop (- i 1))]
              [(and (>= i 2) (char=? (string-ref s (- i 2)) #\-)) (loop (- i 2))]
              [else i])))
    (let loop ([end (string-length s)])
      (if (zero? end) '(en)
          (let ([name (string->symbol (substring s 0 end))])
            (if (eq? name 'en) '(en) (cons name (loop (parent end))))))))

  (define (translate catalog locale key . args)
    (define (lookup lang)
      (let* ([row (or (assq lang catalog)
                      (find (lambda (r) (string=? (tag (car r)) (symbol->string lang))) catalog))]
             [entry (and row (assq key (cdr row)))])
        (and entry (cdr entry))))
    (let ([message (or (exists lookup (locale-chain locale))
                       (error 'translate "unknown message" key))])
      (if (null? args) message (apply format message args))))

  ;; Integer cardinal rules from Unicode CLDR. Keep named categories
  ;; available to callers with more than two forms.
  (define (plural-category locale count)
    (unless (and (integer? count) (exact? count))
      (assertion-violation 'plural-category "expected an exact integer" count))
    (let ([n (abs count)])
      (case (language locale)
        [(fa) (if (<= n 1) 'one 'other)]
        [(ar) (cond [(= n 0) 'zero] [(= n 1) 'one] [(= n 2) 'two]
                    [(<= 3 (mod n 100) 10) 'few] [(<= 11 (mod n 100) 99) 'many]
                    [else 'other])]
        [(zh ja ko) 'other]
        [else (if (= n 1) 'one 'other)])))
  (define (plural locale count one other)
    (if (eq? (plural-category locale count) 'one) one other))

  (define (decimal-value c)
    (let ([n (char->integer c)])
      (cond [(<= 48 n 57) (- n 48)]
            [(<= #x6f0 n #x6f9) (- n #x6f0)]
            [(<= #x660 n #x669) (- n #x660)]
            [else #f])))
  ;; Search keys often need no conversion. Allocate a copy only when
  ;; the first differing digit appears, preserving all other characters.
  (define (digits lang s)
    (define zero (case lang [(fa) #x6f0] [(ar) #x660] [else 48]))
    (define end (string-length s))
    (let loop ([i 0] [out #f])
      (if (= i end) (or out s)
          (let* ([c (string-ref s i)] [d (decimal-value c)])
            (if (and d (not (= (char->integer c) (+ zero d))))
                (let ([out (or out (string-copy s))])
                  (string-set! out i (integer->char (+ zero d)))
                  (loop (+ i 1) out))
                (loop (+ i 1) out))))))
  (define (ascii-digits text) (digits 'en text))
  (define (localize-digits locale text) (digits (language locale) text))

  ;; Parse a complete field, keeping decimals exact. Never pass user
  ;; input to a Scheme reader or strip group separators before validation.
  (define (parse-number locale text)
    (define arabic? (memq (language locale) '(fa ar)))
    (define len (string-length text))
    (define (at i) (and (< i len) (string-ref text i)))
    (define (sign? c) (memv c '(#\+ #\- #\−)))
    (define (prefix i)
      (cond [(and (< i len) (char-whitespace? (at i))) (prefix (+ i 1))]
            [(and (memv (at i) '(#\x61c #\x200e #\x200f)) (sign? (at (+ i 1)))) (+ i 1)]
            [else i]))
    (define (end? i)
      (or (= i len) (and (char-whitespace? (at i)) (end? (+ i 1)))))
    ;; Grow the bignum once per 15 digits. The current block and its
    ;; multiplier fit in a fixnum on all supported 64-bit targets.
    (define high 0)
    (define block 0)
    (define factor 1)
    (define (push! d)
      (when (= factor 1000000000000000)
        (set! high (+ (* high factor) block))
        (set! block 0)
        (set! factor 1))
      (set! block (+ (* block 10) d))
      (set! factor (* factor 10)))
    (define (value)
      (if (zero? high) block (+ (* high factor) block)))
    (define (fraction i places)
      (cond [(and (< i len) (decimal-value (at i)))
             => (lambda (d) (push! d) (fraction (+ i 1) (+ places 1)))]
            [else (and (> places 0) (end? i) (/ (value) (expt 10 places)))]))
    ;; After a separator, require groups of exactly three. The first
    ;; separator selects the punctuation convention for the entire field.
    (define (whole i count group)
      (define c (at i))
      (define complete? (or (not group) (= count 3)))
      (cond [(and c (decimal-value c))
             => (lambda (d)
                  (and (or (not group) (< count 3))
                       (begin (push! d) (whole (+ i 1) (+ count 1) group))))]
            [(or (eqv? c #\,) (and arabic? (eqv? c #\٬)))
             (and (if group (and (eqv? group c) complete?) (<= 1 count 3))
                  (whole (+ i 1) 0 c))]
            [(or (eqv? c #\.) (and arabic? (eqv? c #\٫)))
             (and complete?
                  (or (not group) (eqv? c (if (char=? group #\,) #\. #\٫)))
                  (fraction (+ i 1) 0))]
            [else (and complete? (> count 0) (end? i) (value))]))
    (and (<= 1 len 4096)
         (let* ([start (prefix 0)] [sign (at start)]
                [n (whole (if (sign? sign) (+ start 1) start) 0 #f)])
           (and n (if (memv sign '(#\- #\−)) (- n) n)))))
  (define (padded n width)
    (let ([s (number->string n)])
      (string-append (make-string (max 0 (- width (string-length s))) #\0) s)))

  (define number-text
    (case-lambda
      [(locale n)
       (unless (and (integer? n) (exact? n))
         (assertion-violation 'number-text "supply decimal places for a fraction" n))
       (number-text locale n 0)]
      [(locale n places)
       (unless (and (real? n) (finite? n) (fixnum? places) (<= 0 places 12))
         (assertion-violation 'number-text "expected a finite number and 0 to 12 places" n places))
       (let* ([lang (language locale)] [arabic? (memq lang '(fa ar))]
              [factor (expt 10 places)] [scaled (round (* (abs (exact n)) factor))]
              [whole (number->string (div scaled factor))] [len (string-length whole)]
              [out (open-output-string)])
         (when (and (< n 0) (positive? scaled)) (write-char #\- out))
         (do ([i 0 (+ i 1)]) ((= i len))
           (when (and (> i 0) (zero? (mod (- len i) 3)))
             (write-char (if arabic? #\٬ #\,) out))
           (write-char (string-ref whole i) out))
         (when (> places 0)
           (write-char (if arabic? #\٫ #\.) out)
           (display (padded (mod scaled factor) places) out))
         (digits lang (get-output-string out)))]))

  ;; This formats a civil date. No implicit time zone or calendar conversion.
  (define (date-text locale year month day)
    (define (leap? y)
      (and (zero? (mod y 4)) (or (not (zero? (mod y 100))) (zero? (mod y 400)))))
    (unless (and (fixnum? year) (<= 1 year 9999) (fixnum? month) (<= 1 month 12)
                 (fixnum? day) (<= 1 day (case month [(2) (if (leap? year) 29 28)]
                                                    [(4 6 9 11) 30] [else 31])))
      (assertion-violation 'date-text "invalid Gregorian date" year month day))
    (let ([lang (language locale)] [y (padded year 4)] [m (padded month 2)] [d (padded day 2)])
      (digits lang
        (cond [(or (eq? lang 'ar) (memq 'en-gb (locale-chain locale))) (string-append d "/" m "/" y)]
              [(memq lang '(fa zh ja)) (string-append y "/" m "/" d)]
              [(eq? lang 'ko) (string-append y ". " m ". " d ".")]
              [else (string-append m "/" d "/" y)])))))
