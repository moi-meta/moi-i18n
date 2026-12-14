(library (moi-i18n)
  (export language direction orient translate plural number-text)
  (import (chezscheme))
  (define (language locale)
    (let ([s (string-downcase (if (symbol? locale) (symbol->string locale) locale))])
      (let loop ([i 0])
        (if (or (= i (string-length s)) (memv (string-ref s i) '(#\- #\_)))
            (string->symbol (substring s 0 i)) (loop (+ i 1))))))
  (define (direction locale)
    (if (memq (language locale) '(fa ar he ur)) 'rtl 'ltr))
  (define (orient locale items)
    (if (eq? 'rtl (direction locale)) (reverse items) items))

  ;; Catalogs and fallback selection are explicit so multiple windows can
  ;; render different locales without changing global process state.
  (define (translate catalog locale key . args)
    (define (lookup lang)
      (let* ([row (assq lang catalog)] [entry (and row (assq key (cdr row)))])
        (and entry (cdr entry))))
    (let ([message (or (lookup (language locale)) (lookup 'en)
                       (error 'translate "unknown message" key))])
      (if (null? args) message (apply format message args))))
  (define (plural locale count one other)
    (unless (and (integer? count) (exact? count))
      (assertion-violation 'plural "expected an exact integer" count))
    (case (language locale)
      [(fa) (if (<= (abs count) 1) one other)]
      [(en) (if (= (abs count) 1) one other)]
      [else (error 'plural "supply English or Persian" locale)]))
  (define (number-text locale n)
    (unless (and (integer? n) (exact? n))
      (assertion-violation 'number-text "expected an exact integer" n))
    (let ([s (number->string (abs n))] [fa? (eq? (language locale) 'fa)])
      (let loop ([i 0] [out (if (< n 0) '(#\-) '())])
        (if (= i (string-length s)) (list->string (reverse out))
            (let* ([digit (string-ref s i)]
                   [ch (if fa? (integer->char (+ #x6c0 (char->integer digit))) digit)]
                   [group? (and (> i 0) (= 0 (mod (- (string-length s) i) 3)))])
              (loop (+ i 1) (cons ch (if group? (cons (if fa? #\٬ #\,) out) out)))))))))
