;; Host microbenchmark. Include result allocation and exclude formatting of
;; the report. Compare medians on the same host, never gate CI on a clock.
(import (chezscheme) (prefix (moi-i18n) i18n/))

(define (now)
  (let ([t (current-time 'time-monotonic)])
    (+ (* (time-second t) 1000000000) (time-nanosecond t))))
(define (bench name count work expected)
  (define (batch)
    (let loop ([i count] [last #f])
      (if (= i 0) last (loop (- i 1) (work)))))
  (unless (equal? (batch) expected) (error 'benchmark "unexpected result" name))
  (let loop ([n 7] [times '()] [sizes '()])
    (if (zero? n)
        (printf "~a: ~d ns/op, ~d bytes/op~%" name
          (div (list-ref (sort < times) 3) count) (div (list-ref (sort < sizes) 3) count))
        (begin
          (collect)
          (let* ([before (sstats-bytes (statistics))] [start (now)] [value (batch)]
                 [elapsed (- (now) start)] [bytes (- (sstats-bytes (statistics)) before)])
            (unless (equal? value expected) (error 'benchmark "changed result" name))
            (loop (- n 1) (cons elapsed times) (cons bytes sizes)))))))
(printf "~a, ~a, seven batches per case~%" (scheme-version) (machine-type))
(bench "unchanged search key" 50000 (lambda () (i18n/ascii-digits "Order 2345")) "Order 2345")
(bench "mixed search key" 50000 (lambda () (i18n/ascii-digits "Order ۲٣4۵")) "Order 2345")
(bench "localize" 50000 (lambda () (i18n/localize-digits 'ar "Order ۲٣4۵")) "Order ٢٣٤٥")
(bench "parse en" 50000 (lambda () (i18n/parse-number 'en "-1,234.50")) -2469/2)
(bench "parse fa" 50000 (lambda () (i18n/parse-number 'fa "−۱٬۲۳۴٫۵۰")) -2469/2)
(bench "parse ar" 50000 (lambda () (i18n/parse-number 'ar "١٢٣٬٤٥٦٫٧٠")) 1234567/10)
(bench "bad group" 50000 (lambda () (i18n/parse-number 'fa "۱٬۲۳٫۵۰")) #f)
(bench "format and parse" 20000
  (lambda () (i18n/parse-number 'fa (i18n/number-text 'fa -2469/2 2))) -2469/2)
(let ([long (make-string 4096 #\9)] [n (- (expt 10 4096) 1)])
  (bench "4096 digits" 10 (lambda () (i18n/parse-number 'en long)) n))
