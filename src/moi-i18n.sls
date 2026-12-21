(library (moi-i18n)
  (export language direction orient translate locale-chain
          plural plural-category number-text date-text)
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

  (define (digits lang s)
    (define zero (case lang [(fa) #x6f0] [(ar) #x660] [else 48]))
    (if (= 48 zero) s
        (string-map
          (lambda (c)
            (if (char<=? #\0 c #\9)
                (integer->char (+ zero (- (char->integer c) 48))) c)) s)))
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
