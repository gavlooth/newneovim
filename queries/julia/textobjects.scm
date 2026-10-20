; extends

; The upstream comma-pair pattern misses ordinary and single-argument calls.
; Eval needs the expression itself, without separator punctuation.
(argument_list
  (_) @parameter.inner)
