;;;; lint.lisp -- the checks between the compiler's passes find what they
;;;; are for (flic/lint-flic.mumble, grin/grin-lint.mumble).  Each piece of
;;;; code here is wrong in one way, but for the last of each group.  In
;;;; mumble, as the compiler.

(cl:in-package :mumble-user)

(cl:eval-when (:compile-toplevel :load-toplevel :execute)
  (cl:setf cl:*readtable* mumble-implementation::*mumble-readtable*))

(define (lint-report name check)
  (let* ((out (lisp:make-string-output-stream))
	 (ok? (dynamic-let ((*error-output-port* out))
		(lisp:handler-case (begin (funcall check) '#t)
		  (lisp:error () '#f))))
	 (text (lisp:substitute #\space #\newline
				(lisp:get-output-stream-string out)))
	 (at (lisp:search ", in f: " text)))
    (lisp:format lisp:t "~a: ~a~%" name
		 (cond (ok? "nothing wrong")
		       (at (lisp:subseq text (+ at 8) (1- (lisp:length text))))
		       (else text)))))

(define (lint-var name)
  (make var (name name) (module '|Main|) (unit '|Main|)))

(define (lint-let x value body)
  (setf (var-value x) value)
  (make-flic-let (list x) body '#f))

;;; Check the module whose only definition is f = BODY.
(define (lint-f body final?)
  (lambda ()
    (let ((f (lint-var '|f|)))
      (setf (var-toplevel? f) '#t)
      (setf (var-value f) body)
      (lint-flic (make-flic-let (list f) (make-flic-void) '#t) "here" final?))))

(define-syntax (lint-case name final? body)
  `(lint-report ,name (lint-f ,body ,final?)))

(define (lint-tests)
  (let ((x (lint-var '|x|))
	(y (lint-var '|y|))
	(z (lint-var '|z|))
	(g (lint-var '|g|)))
    (lint-case "a variable from nowhere" '#f
      (make-flic-lambda (list x) (make-flic-ref y)))
    (lint-case "a variable after its let" '#f
      (make-flic-app (lint-let y (make-flic-const 1) (make-flic-ref y))
		     (list (make-flic-ref y)) '#f))
    (lint-case "a variable bound twice" '#f
      (lint-let y (make-flic-lambda (list x) (make-flic-ref x))
		(make-flic-lambda (list x) (make-flic-ref y))))
    (lint-case "an expression in two places" '#f
      (let ((call (make-flic-app (make-flic-ref x) (list (make-flic-ref x)) '#f)))
	(make-flic-lambda (list x) (make-flic-if (make-flic-ref x) call call))))
    (lint-case "a return from a block that may be over" '#f
      (make-flic-case-block 'b
	(list (make-flic-lambda (list x)
		(make-flic-return-from 'b (make-flic-ref x))))))
    (lint-case "a call marked saturated" '#t
      (lint-let g (make-flic-lambda (list x z) (make-flic-ref x))
		(make-flic-app (make-flic-ref g) (list (make-flic-const 1)) '#t)))
    (lint-case "right" '#t
      (lint-let g (make-flic-lambda (list x z) (make-flic-ref x))
		(make-flic-app (make-flic-ref g)
			       (list (make-flic-const 1) (make-flic-const 2)) '#t)))))

;;; A function f of one lazy parameter x.
(define (grin-lint-f body)
  (lambda ()
    (grin-lint
      (make-grin-prog
	(list (make-grin-def 'fun '|f| '|f/OPT| '(x) '() '(#f) '#f '#f body
			     '(#f) '#f '#f)))
      "here")))

(define (grin-lint-tests)
  (lint-report "a thunk as a function's result"
	       (grin-lint-f (make-grin-var 'x 'ptr)))
  (lint-report "a thunk marked evaluated"
	       (grin-lint-f (make-grin-var 'x 'whnf)))
  (lint-report "a call with an argument too many"
	       (grin-lint-f (make-grin-call '|f/OPT|
			      (list (make-grin-var 'x 'ptr) (make-grin-var 'x 'ptr)))))
  (lint-report "evaluated first"
	       (grin-lint-f (make-grin-eval (make-grin-var 'x 'ptr) '#f))))

(lint-tests)
(grin-lint-tests)
