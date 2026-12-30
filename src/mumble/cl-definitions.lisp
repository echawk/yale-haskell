;;; cl-definitions.lisp -- mumble compatibility package for Common Lisp
;;;
;;; author :  Sandra Loosemore
;;; date   :  11 Oct 1991
;;;
;;; You must load cl-setup and cl-support before trying to compile this 
;;; file.

(in-package "MUMBLE-IMPLEMENTATION")


;;;=====================================================================
;;; Syntax
;;;=====================================================================

(define-mumble-import quote)
(define-mumble-import function)

;;; Lambda lists have to have dot syntax converted to &rest.

(define-mumble-macro mumble::lambda (lambda-list &rest body)
  `(function (lambda ,(mung-lambda-list lambda-list) ,@body)))

(defun mung-lambda-list (lambda-list)
  (cond ((consp lambda-list)
	 (let ((last  (last lambda-list)))
	   (if (null (cdr last))
	       lambda-list
	       `(,@(ldiff lambda-list last) ,(car last) &rest ,(cdr last)))))
	((null lambda-list)
	 '())
	(t
	 `(&rest ,lambda-list))))


;;; We only funcall and apply things that are real functions.


;;; Gag.  Lucid needs to see the procedure declaration to avoid putting
;;; a coerce-to-procedure check in, but there's a compiler bug that causes
;;; it to barf if the function is a lambda form.

#+lucid
(define-mumble-macro mumble::funcall (fn . args)
  (if (and (consp fn) (eq (car fn) 'mumble::lambda))
      `(funcall ,fn ,@args)
      `(funcall (the system::procedure ,fn) ,@args)))

#+(or sbcl ecl abcl ccl cmu allegro akcl lispworks mcl)
(define-mumble-macro mumble::funcall (fn . args)
  `(funcall (the function ,fn) ,@args))

#+wcl
(define-mumble-macro mumble::funcall (fn . args)
  `(funcall (the lisp:procedure ,fn) ,@args))

#-(or sbcl ecl abcl ccl lucid cmu allegro akcl mcl lispworks wcl)
(missing-mumble-definition mumble::funcall)


;;; Could make this declare its fn argument too

(define-mumble-import apply)

(define-mumble-synonym mumble::map mapcar)
(define-mumble-synonym mumble::for-each mapc)
(define-mumble-import some)
(define-mumble-import every)
(define-mumble-import notany)
(define-mumble-import notevery)
(define-mumble-synonym mumble::procedure? functionp)


(define-mumble-import if)
(define-mumble-import when)
(define-mumble-import unless)


;;; COND and CASE differ from Common Lisp because of using "else" instead 
;;; of "t" as the fall-through case.

(define-mumble-import mumble::else)

(define-mumble-macro mumble::cond (&rest cases)
  (let ((last    (car (last cases))))
    (if (eq (car last) 'mumble::else)
	`(cond ,@(butlast cases) (t ,@(cdr last)))
	`(cond ,@cases))))

(define-mumble-macro mumble::case (data &rest cases)
  (let ((last  (car (last cases))))
    (if (eq (car last) 'mumble::else)
	`(case ,data ,@(butlast cases) (t ,@(cdr last)))
	`(case ,data ,@cases))))


(define-mumble-import and)
(define-mumble-import or)
(define-mumble-import not)

(define-mumble-macro mumble::set! (variable value)
  `(setq ,variable ,value))
(define-mumble-import setf)


;;; AKCL's SETF brokenly tries to macroexpand the place
;;; form before looking for a define-setf-method.  Redefine the
;;; internal function to do the right thing.

#+akcl
(defun system::setf-expand-1 (place newvalue env)
  (multiple-value-bind (vars vals stores store-form access-form)
      (get-setf-method place env)
    (declare (ignore access-form))
    `(let* ,(mapcar #'list
                    (append vars stores)
                    (append vals (list newvalue)))
       ,store-form)))


;;; Allegro has renamed this stuff as per ANSI CL.

#+allegro
(eval-when (:compile-toplevel :load-toplevel :execute)
  (setf (macro-function 'define-setf-method)
	(macro-function 'define-setf-expander))
  (setf (symbol-function 'get-setf-method)
	(symbol-function 'get-setf-expansion))
  )

(define-mumble-import let)
(define-mumble-import let*)

(define-mumble-macro mumble::letrec (bindings &rest body)
  `(let ,(mapcar #'car bindings)
     ,@(mapcar #'(lambda (b) (cons 'setq b)) bindings)
     (locally ,@body)))

(define-mumble-import flet)
(define-mumble-import labels)

;;; COMMON-LISP's variables are already special, and declaring them
;;; special again violates SBCL's package lock, so they are left out of
;;; the declarations.

(defun special-declaration (names)
  `(declare (special ,@(remove-if #'(lambda (name)
				       (eq (symbol-package name)
					   (find-package "COMMON-LISP")))
				   names))))

(define-mumble-macro mumble::dynamic-let (bindings &rest body)
  `(let ,bindings
     ,(special-declaration (mapcar #'car bindings))
     ,@body))

(define-mumble-macro mumble::dynamic (name)
  `(locally ,(special-declaration (list name)) ,name))

(define-setf-method mumble::dynamic (name)
  (let ((store  (gensym)))
    (values nil
	    nil
	    (list store)
	    `(locally ,(special-declaration (list name)) (setf ,name ,store))
	    `(locally ,(special-declaration (list name)) ,name))))


(define-mumble-macro mumble::begin (&rest body)
  `(progn ,@body))

(define-mumble-import block)
(define-mumble-import return-from)

(define-mumble-import do)
(define-mumble-import dolist)
(define-mumble-import dotimes)

(define-mumble-import values)
(define-mumble-import multiple-value-bind)

(define-mumble-macro mumble::let/cc (variable &rest body)
  (let ((tagvar  (gensym)))
    `(let* ((,tagvar   (gensym))
	    (,variable (let/cc-aux ,tagvar)))
	(catch ,tagvar (locally ,@body)))))

(defun let/cc-aux (tag)
  #'(lambda (&rest values)
      (throw tag (values-list values))))


(define-mumble-import unwind-protect)

(define-mumble-import declare)
(define-mumble-import ignore)


;;; IGNORABLE is part of ANSI CL but not implemented by Lucid yet.
;;; IGNORE in Lucid seems to behave like what ANSI CL says IGNORABLE 
;;; should do, but there doesn't seem to be any way to rename it.

#+(or lucid akcl lispworks wcl)
(progn
  (proclaim '(declaration mumble::ignorable))
  (define-mumble-import mumble::ignorable))

#+(or sbcl ecl abcl ccl cmu mcl allegro)
(define-mumble-import cl:ignorable)

#-(or sbcl ecl abcl ccl lucid cmu allegro akcl mcl lispworks wcl)
(missing-mumble-definition mumble::ignorable)


(define-mumble-import type)



;;;=====================================================================
;;; Definitions
;;;=====================================================================


;;; *** This shouldn't really do a DEFPARAMETER, since that proclaims
;;; *** the variable SPECIAL and makes any LETs of the variable do
;;; *** special binding rather than lexical binding.  But if you just
;;; *** SETF the variable, you'll get a compiler warning about an
;;; *** undeclared free variable on every reference!!!  Argggh.

(define-mumble-macro mumble::define (pattern &rest value)
  (if (consp pattern)
      `(defun ,(car pattern) ,(mung-lambda-list (cdr pattern)) ,@value)
      ;; ABCL's compile-file leaves a defparameter's initform to be
      ;; evaluated, unexpanded, at load time, when compile-time-only
      ;; macros (define-local-syntax) are gone; a setq is compiled.
      #+abcl `(progn (defparameter ,pattern nil) (setq ,pattern ,(car value)))
      #-abcl `(defparameter ,pattern ,(car value))))

(define-mumble-macro mumble::define-integrable (pattern &rest value)
  (if (consp pattern)
      `(progn
	 (eval-when (:compile-toplevel :load-toplevel :execute)
	   (proclaim '(inline ,(car pattern))))
	 (defun ,(car pattern) ,(mung-lambda-list (cdr pattern)) ,@value))
      `(define-mumble-constant ,pattern ,(car value))))


(define-mumble-macro mumble::define-syntax (pattern . body)
  `(defmacro ,(car pattern) ,(mung-lambda-list (cdr pattern)) ,@body))

(define-mumble-macro mumble::define-local-syntax (pattern . body)
  `(eval-when (:compile-toplevel :execute)
     (defmacro ,(car pattern) ,(mung-lambda-list (cdr pattern)) ,@body)))


(define-mumble-macro mumble::define-setf (getter setter)
  `(define-setf-method ,getter (&rest subforms)
     (define-setf-aux ',setter ',getter subforms)))

(defun define-setf-aux (setter getter subforms)
  (let ((temps    nil)
	(tempvals nil)
	(args     nil)
	(store  (gensym)))
    (dolist (x subforms)
      (if (constantp x)
	  (push x args)
	  (let ((temp  (gensym)))
	    (push temp temps)
	    (push x tempvals)
	    (push temp args))))
    (setq temps (nreverse temps))
    (setq tempvals (nreverse tempvals))
    (setq args (nreverse args))
    (values temps
	    tempvals
	    (list store)
	    `(,setter ,store ,@args)
	    `(,getter ,@args))))


;;; Declaring variables special will make the compiler not proclaim
;;; about references to them.
;;; A proclamation works to disable undefined function warnings in 
;;; most Lisps.  Harlequin seems to offer no way to shut up these warnings.
;;; In allegro, we have to work around a bug in the compiler's handling
;;; of PROCLAIM.

(define-mumble-macro mumble::predefine (pattern)
  `(eval-when (:compile-toplevel :execute)
     #+allegro (let ((excl::*compiler-environment* nil))
		 (do-predefine ',pattern))
     #-allegro (do-predefine ',pattern)
     ))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun do-predefine (pattern)
    (if (consp pattern)
        (proclaim `(ftype (function ,(mung-decl-lambda-list (cdr pattern)) t)
			  ,(car pattern)))
	(proclaim `(special ,pattern))))
  (defun mung-decl-lambda-list (lambda-list)
    (cond ((consp lambda-list)
	   (cons 't (mung-decl-lambda-list (cdr lambda-list))))
	  ((null lambda-list)
	   '())
	  (t
	   '(&rest t))))
  )


;;; CMUCL doesn't complain about function redefinitions, but Lucid does.

#+(or sbcl ecl abcl ccl cmu akcl mcl lispworks wcl)
(define-mumble-macro mumble::redefine (pattern . value)
  `(mumble::define ,pattern ,@value))

#+lucid
(define-mumble-macro mumble::redefine (pattern . value)
  `(let ((lcl:*redefinition-action*  nil))
     (mumble::define ,pattern ,@value)))

#+allegro
(define-mumble-macro mumble::redefine (pattern . value)
  `(let ((excl:*redefinition-warnings*  nil))
     (mumble::define ,pattern ,@value)))

#-(or sbcl ecl abcl ccl cmu lucid allegro akcl mcl lispworks wcl)
(missing-mumble-definition mumble::redefine)


#+(or sbcl ecl abcl ccl cmu akcl mcl lispworks wcl)
(define-mumble-macro mumble::redefine-syntax (pattern . body)
  `(mumble::define-syntax ,pattern ,@body))

#+lucid
(define-mumble-macro mumble::redefine-syntax (pattern . body)
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (let ((lcl:*redefinition-action*  nil))
       (mumble::define-syntax ,pattern ,@body))))

#+allegro
(define-mumble-macro mumble::redefine-syntax (pattern . body)
  `(eval-when (:compile-toplevel :load-toplevel :execute)
     (let ((excl:*redefinition-warnings*  nil))
       (mumble::define-syntax ,pattern ,@body))))
  
#-(or sbcl ecl abcl ccl cmu lucid allegro akcl mcl lispworks wcl)
(missing-mumble-definition mumble::redefine-syntax)



;;;=====================================================================
;;; Equivalence
;;;=====================================================================

(define-mumble-function-inline mumble::eq? (x y)
  (eq x y))
(define-mumble-function-inline mumble::eqv? (x y)
  (eql x y))

(define-mumble-function mumble::equal? (x1 x2)
  (cond ((eql x1 x2)
	 t)
	((consp x1)
	 (and (consp x2)
	      (mumble::equal? (car x1) (car x2))
	      (mumble::equal? (cdr x1) (cdr x2))))
	((simple-string-p x1)
	 (and (simple-string-p x2)
	      (string= x1 x2)))
	((simple-vector-p x1)
	 (and (simple-vector-p x2)
	      (eql (length (the simple-vector x1))
		   (length (the simple-vector x2)))
	      (every #'mumble::equal?
		     (the simple-vector x1)
		     (the simple-vector x2))))
	(t nil)))


;;;=====================================================================
;;; Lists
;;;=====================================================================

(define-mumble-function-inline mumble::pair? (x)
  (consp x))

(define-mumble-import cons)


;;; Can't import this directly because of type problems.

(define-mumble-synonym mumble::list list)

(define-mumble-function-inline mumble::make-list (length &optional (init nil))
  (the list
       (make-list length :initial-element init)))

(define-mumble-import car)
(define-mumble-import cdr)
(define-mumble-import caar)
(define-mumble-import cadr)
(define-mumble-import cadr)
(define-mumble-import cddr)
(define-mumble-import caaar)
(define-mumble-import caadr)
(define-mumble-import caadr)
(define-mumble-import caddr)
(define-mumble-import cdaar)
(define-mumble-import cdadr)
(define-mumble-import cdadr)
(define-mumble-import cdddr)
(define-mumble-import caaaar)
(define-mumble-import caaadr)
(define-mumble-import caaadr)
(define-mumble-import caaddr)
(define-mumble-import cadaar)
(define-mumble-import cadadr)
(define-mumble-import cadadr)
(define-mumble-import cadddr)
(define-mumble-import cdaaar)
(define-mumble-import cdaadr)
(define-mumble-import cdaadr)
(define-mumble-import cdaddr)
(define-mumble-import cddaar)
(define-mumble-import cddadr)
(define-mumble-import cddadr)
(define-mumble-import cddddr)

(define-mumble-function-inline mumble::null? (x)
  (null x))

(define-mumble-function mumble::list? (x)
  (cond ((null x) t)
	((consp x) (mumble::list? (cdr x)))
	(t nil)))

(define-mumble-function-inline mumble::length (x)
  (the fixnum (length (the list x))))

(define-mumble-import append)
(define-mumble-import nconc)

(define-mumble-function-inline mumble::reverse (x)
  (the list (reverse (the list x))))
(define-mumble-function-inline mumble::nreverse (x)
  (the list (nreverse (the list x))))

(define-mumble-function-inline mumble::list-tail (list n)
  (nthcdr n list))
(define-mumble-function-inline mumble::list-ref (list n)
  (nth n list))

(define-mumble-import last)
(define-mumble-import butlast)

(define-setf-method mumble::list-ref (list n)
  (get-setf-method `(nth ,n ,list)))

(define-mumble-function-inline mumble::memq (object list)
  (member object list :test #'eq))
(define-mumble-function-inline mumble::memv (object list)
  (member object list))
(define-mumble-function-inline mumble::member (object list)
  (member object list :test #'mumble::equal?))

;;; *** The Lucid compiler is not doing anything inline for assq so
;;; *** I'm rewriting this  -- jcp
(define-mumble-function mumble::assq (object list)
  (if (null list)
      nil
      (if (eq object (caar list))
          (car list)
	  (mumble::assq object (cdr list)))))
	
(define-mumble-function-inline mumble::assv (object list)
  (assoc object list))
(define-mumble-function-inline mumble::assoc (object list)
  (assoc object list :test #'mumble::equal?))

(define-mumble-import push)
(define-mumble-import pop)

(define-mumble-synonym mumble::list-copy copy-list)


;;;=====================================================================
;;; Symbols
;;;=====================================================================

(define-mumble-function-inline mumble::symbol? (x)
  (symbolp x))
(define-mumble-synonym mumble::symbol->string symbol-name)

(define-mumble-function-inline mumble::string->symbol (x)
  (intern x))


;;; We want a gensym that follows the new ANSI CL gensym-name-stickiness
;;; decision.

#+(or lucid akcl wcl)
(define-mumble-function mumble::gensym (&optional (prefix "G"))
  (gensym prefix))

#+(or sbcl ecl abcl ccl cmu allegro mcl lispworks)
(define-mumble-import gensym)

#-(or sbcl ecl abcl ccl lucid akcl wcl cmu allegro mcl lispworks)
(missing-mumble-definition mumble::gensym)

(define-mumble-function mumble::gensym? (x)
  (and (symbolp x)
       (not (symbol-package x))))

(defun symbol-append (&rest symbols)
  (intern (apply #'concatenate 'string (mapcar #'symbol-name symbols))))
(define-mumble-import symbol-append)


;;;=====================================================================
;;; Characters
;;;=====================================================================

(define-mumble-function-inline mumble::char? (x)
  (characterp x))

(define-mumble-synonym mumble::char=? char=)
(define-mumble-synonym mumble::char<? char<)
(define-mumble-synonym mumble::char>? char>)
(define-mumble-synonym mumble::char>=? char>=)
(define-mumble-synonym mumble::char<=? char<=)

(define-mumble-synonym mumble::char-ci=? char-equal)
(define-mumble-synonym mumble::char-ci<? char-lessp)
(define-mumble-synonym mumble::char-ci>? char-greaterp)
(define-mumble-synonym mumble::char-ci>=? char-not-lessp)
(define-mumble-synonym mumble::char-ci<=? char-not-greaterp)

(define-mumble-synonym mumble::char-alphabetic? alpha-char-p)
(define-mumble-synonym mumble::char-numeric? digit-char-p)

(define-mumble-function mumble::char-whitespace? (c)
  (member c '(#\space #\tab #\newline #\linefeed #\page #\return)))

(define-mumble-synonym mumble::char-upper-case? upper-case-p)
(define-mumble-synonym mumble::char-lower-case? lower-case-p)

(define-mumble-synonym mumble::char->integer char-code)
(define-mumble-synonym mumble::integer->char code-char)

(define-mumble-import char-upcase)
(define-mumble-import char-downcase)
(define-mumble-import char-name)

(define-mumble-synonym mumble::char->digit digit-char-p)


;;;=====================================================================
;;; Strings
;;;=====================================================================

(define-mumble-function-inline mumble::string? (x)
  (simple-string-p x))

(define-mumble-function-inline mumble::make-string
      (length &optional (init nil init-p))
  (the simple-string
       (if init-p
	   (make-string length :initial-element init)
	   (make-string length))))

(define-mumble-function-inline mumble::string (char &rest more-chars)
  (the simple-string (coerce (cons char more-chars) 'string)))

(define-mumble-function-inline mumble::string-length (string)
  (the fixnum (length (the simple-string string))))

(define-mumble-function-inline mumble::string-ref (x n)
  (the character (schar (the simple-string x) (the fixnum n))))

(define-setf-method mumble::string-ref (string n)
  (get-setf-method `(schar ,string ,n)))

(define-mumble-synonym mumble::string=? string=)
(define-mumble-synonym mumble::string<? string<)
(define-mumble-synonym mumble::string>? string>)
(define-mumble-synonym mumble::string<=? string<=)
(define-mumble-synonym mumble::string>=? string>=)

(define-mumble-synonym mumble::string-ci=? string-equal)
(define-mumble-synonym mumble::string-ci<? string-lessp)
(define-mumble-synonym mumble::string-ci>? string-greaterp)
(define-mumble-synonym mumble::string-ci<=? string-not-greaterp)
(define-mumble-synonym mumble::string-ci>=? string-not-lessp)

(define-mumble-function-inline mumble::substring (string start end)
  (the simple-string (subseq (the simple-string string) start end)))

(define-mumble-function-inline mumble::string-append
      (string &rest more-strings)
  (declare (type simple-string string))
  (the simple-string (apply #'concatenate 'string string more-strings)))

(define-mumble-function-inline mumble::string->list (string)
  (the list (coerce (the simple-string string) 'list)))

(define-mumble-function-inline mumble::list->string (list)
  (the simple-string (coerce (the list list) 'string)))

(define-mumble-function-inline mumble::string-copy (string)
  (the simple-string (copy-seq (the simple-string string))))

(define-mumble-import string-upcase)
(define-mumble-import string-downcase)


;;;=====================================================================
;;; Vectors
;;;=====================================================================

(define-mumble-function-inline mumble::vector? (x)
  (simple-vector-p x))

(define-mumble-function-inline mumble::make-vector
      (length &optional (init nil init-p))
  (declare (type fixnum length))
  (the simple-vector
       (if init-p
	   (make-array length :initial-element init)
	   (make-array length))))


;;; Can't import directly because types are incompatible.

(define-mumble-synonym mumble::vector vector)

(define-mumble-function-inline mumble::vector-length (vector)
  (the fixnum (length (the simple-vector vector))))

(define-mumble-function-inline mumble::vector-ref (x n)
  (svref (the simple-vector x) (the fixnum n)))

(define-setf-method mumble::vector-ref (vector n)
  (get-setf-method `(svref ,vector ,n)))

(define-mumble-function-inline mumble::vector->list (vector)
  (the list (coerce (the simple-vector vector) 'list)))

(define-mumble-function-inline mumble::list->vector (list)
  (the simple-vector (coerce (the list list) 'simple-vector)))

(define-mumble-function-inline mumble::vector-copy (vector)
  (the simple-vector (copy-seq (the simple-vector vector))))


;;;=====================================================================
;;; Numbers
;;;=====================================================================

(define-mumble-synonym mumble::number? numberp)
(define-mumble-synonym mumble::integer? integerp)
(define-mumble-synonym mumble::rational? rationalp)
(define-mumble-synonym mumble::float? floatp)

(define-mumble-function-inline mumble::fixnum? (x)
  (typep x 'fixnum))

(define-mumble-synonym mumble::exact->inexact float)

(define-mumble-import =)
(define-mumble-import <)
(define-mumble-import >)
(define-mumble-import <=)
(define-mumble-import >=)

(define-mumble-synonym mumble::zero? zerop)
(define-mumble-function-inline mumble::positive? (x)
  (> x 0))
(define-mumble-function-inline mumble::negative? (x)
  (< x 0))

(define-mumble-import min)
(define-mumble-import max)

(define-mumble-import +)
(define-mumble-import *)
(define-mumble-import -)
(define-mumble-import /)

(define-mumble-synonym mumble::quotient floor)
(define-mumble-synonym mumble::remainder rem)
(define-mumble-synonym mumble::modulo mod)

(define-mumble-function-inline mumble::floor (x)
  (if (floatp x) (ffloor x) (floor (the rational x))))
(define-mumble-function-inline mumble::ceiling (x)
  (if (floatp x) (fceiling x) (ceiling (the rational x))))
(define-mumble-function-inline mumble::truncate (x)
  (if (floatp x) (ftruncate x) (truncate (the rational x))))
(define-mumble-function-inline mumble::round (x)
  (if (floatp x) (fround x) (round (the rational x))))

(define-mumble-synonym mumble::floor->exact floor)
(define-mumble-synonym mumble::ceiling->exact ceiling)
(define-mumble-synonym mumble::truncate->exact truncate)
(define-mumble-synonym mumble::round->exact round)

(define-mumble-import 1+)
(define-mumble-import 1-)
(define-mumble-import incf)
(define-mumble-import decf)

(define-mumble-function mumble::number->string (number &optional (radix 10))
  (let ((*print-base*  radix))
    (prin1-to-string number)))

(define-mumble-function mumble::string->number (string &optional (radix 10))
  (let ((*read-base* radix))
    (read-from-string string)))

(define-mumble-import expt)



;;;=====================================================================
;;; Tables
;;;=====================================================================

(define-mumble-synonym mumble::table? hash-table-p)

(define-mumble-function-inline mumble::make-table ()
  (make-hash-table :test #'eq))

(define-mumble-function-inline mumble::table-entry (table key)
  (gethash key table))

(define-setf-method mumble::table-entry (table key)
  (get-setf-method `(gethash ,key ,table)))

(define-mumble-synonym mumble::table-for-each maphash)

(define-mumble-function mumble::copy-table (old-table)
  (let ((new-table  (make-hash-table :test #'eq
				     :size (1+ (hash-table-count old-table)))))
    (maphash #'(lambda (key val) (setf (gethash key new-table) val))
	     old-table)
    new-table))


;;;=====================================================================
;;; I/O
;;;=====================================================================

;;; A device (-o /dev/null) is written to, not superseded: a superseded file
;;; is a new one put in the old one's place, which root may do in /dev too.
(define-mumble-function mumble::output-if-exists (path)
  (let ((name (namestring path)))
    (if (and (> (length name) 5) (string= "/dev/" name :end2 5))
	:append
	:supersede)))

;;; Source files are UTF-8; an invalid byte (a Latin-1 comment in an old
;;; program, nofib's veritas) reads as U+FFFD instead of an error, as GHC
;;; accepts them in comments.
(define-mumble-function-inline mumble::call-with-input-file (string proc)
  (with-open-file (stream (expand-filename string) :direction :input
			  #+sbcl :external-format
			  #+sbcl '(:utf-8 :replacement #\U+FFFD))
    (funcall (the function proc) stream)))

(define-mumble-function-inline mumble::call-with-output-file (string proc)
  (with-open-file (stream (ensure-directories-exist (expand-filename string))
			  :direction :output :if-exists (mumble::output-if-exists string))
    (funcall (the function proc) stream)))

(define-mumble-function-inline mumble::call-with-input-string (string proc)
  (with-input-from-string (stream string)
     (funcall (the function proc) stream)))

(define-mumble-function-inline mumble::call-with-output-string (proc)
  (with-output-to-string (stream)
    (funcall (the function proc) stream)))

(define-mumble-synonym mumble::input-port? input-stream-p)
(define-mumble-synonym mumble::output-port? output-stream-p)

(define-mumble-function-inline mumble::current-input-port ()
  *standard-input*)
(define-mumble-function-inline mumble::current-output-port ()
  *standard-output*)

(define-mumble-function-inline mumble::open-input-file (string)
  (open (expand-filename string) :direction :input
	#+sbcl :external-format #+sbcl '(:utf-8 :replacement #\U+FFFD)))

(define-mumble-function-inline mumble::open-output-file (string)
  (open (ensure-directories-exist (expand-filename string))
	:direction :output :if-exists (mumble::output-if-exists string)))


(define-mumble-synonym mumble::close-input-port close)
(define-mumble-synonym mumble::close-output-port close)

(defvar *eof-object* (make-symbol "EOF"))

(define-mumble-function-inline mumble::read
      (&optional (port *standard-input*))
  (read port nil *eof-object*))

(define-mumble-function-inline mumble::read-char
      (&optional (port *standard-input*))
  (read-char port nil *eof-object*))

(define-mumble-function-inline mumble::peek-char
      (&optional (port *standard-input*))
  (peek-char nil port nil *eof-object*))

(define-mumble-function-inline mumble::read-line
      (&optional (port *standard-input*))
  (read-line port nil *eof-object*))

(define-mumble-function-inline mumble::eof-object? (x)
  (eq x *eof-object*))


;;;=====================================================================
;;; Printer
;;;=====================================================================

(define-mumble-function mumble::internal-write (object port)
  (write object :stream port))
(define-mumble-function-inline mumble::internal-output-width (port)
  (declare (ignore port))
  nil)
(define-mumble-function-inline mumble::internal-output-position (port)
  (declare (ignore port))
  nil)
(define-mumble-synonym mumble::internal-write-char write-char)
(define-mumble-function-inline mumble::internal-write-string
                               (string port start end)
  (write-string string port :start start :end end))
(define-mumble-synonym mumble::internal-newline terpri)
(define-mumble-synonym mumble::internal-fresh-line fresh-line)
(define-mumble-synonym mumble::internal-finish-output finish-output)
(define-mumble-synonym mumble::internal-force-output force-output)
(define-mumble-synonym mumble::internal-clear-output clear-output)

(define-mumble-function mumble::internal-write-to-string (object)
  (write-to-string object))


(define-mumble-function-inline mumble::internal-warning (string)
  (warn "~a" string))

(define-mumble-function-inline mumble::internal-error (string)
  (error "~a" string))


;;; Printer stuff used directly by the pretty printer

(define-mumble-import *print-escape*)
(define-mumble-import *print-circle*)
(define-mumble-import *print-pretty*)
(define-mumble-import *print-level*)
(define-mumble-import *print-length*)
(define-mumble-import *print-base*)
(define-mumble-import *print-radix*)


;;; These functions and variables are all defined with the XP stuff.  But,
;;; let's export all the symbols from the mumble package.

(define-mumble-import mumble::write)
(define-mumble-import mumble::print)
(define-mumble-import mumble::prin1)
(define-mumble-import mumble::princ)
(define-mumble-import mumble::pprint)
(define-mumble-import mumble::prin1-to-string)
(define-mumble-import mumble::princ-to-string)
(define-mumble-import mumble::write-char)
(define-mumble-import mumble::write-string)
(define-mumble-import mumble::write-line)
(define-mumble-import mumble::terpri)
(define-mumble-import mumble::fresh-line)
(define-mumble-import mumble::finish-output)
(define-mumble-import mumble::force-output)
(define-mumble-import mumble::clear-output)
(define-mumble-import mumble::display)
(define-mumble-import mumble::newline)
(define-mumble-import mumble::*print-shared*)
(define-mumble-import mumble::*print-dispatch*)
(define-mumble-import mumble::*print-right-margin*)
(define-mumble-import mumble::*print-miser-width*)
(define-mumble-import mumble::*print-lines*)
(define-mumble-import mumble::*default-right-margin*)
(define-mumble-import mumble::*last-abbreviated-printing*)
(define-mumble-import mumble::*print-structure*)
(define-mumble-import mumble::*print-structure-slots*)
(define-mumble-import mumble::standard-print-dispatch)
(define-mumble-import mumble::pprint-newline)
(define-mumble-import mumble::pprint-logical-block)
(define-mumble-import mumble::pprint-pop)
(define-mumble-import mumble::pprint-exit-if-list-exhausted)
(define-mumble-import mumble::pprint-indent)
(define-mumble-import mumble::pprint-tab)
(define-mumble-import mumble::pprint-fill)
(define-mumble-import mumble::pprint-linear)
(define-mumble-import mumble::pprint-tabular)
(define-mumble-import mumble::format)
(define-mumble-import mumble::warning)
(define-mumble-import mumble::error)


;;; These are keywords for pprint-newline.

(define-mumble-import mumble::linear)
(define-mumble-import mumble::fill)
(define-mumble-import mumble::miser)
(define-mumble-import mumble::mandatory)

;;; These are keywords for pprint-indent

;; (define-mumble-import mumble::block)  ; already imported as special form
(define-mumble-import mumble::current)

;;; These are keywords for pprint-tab

(define-mumble-import mumble::line)
(define-mumble-import mumble::section)
(define-mumble-import mumble::line-relative)
(define-mumble-import mumble::section-relative)


;;;=====================================================================
;;; System Interface
;;;=====================================================================

(define-mumble-import macroexpand-1)
(define-mumble-import macroexpand)


;;; WITH-COMPILATION-UNIT is an ANSI CL feature that isn't yet
;;; supported by all Lisps.

#+lucid
(define-mumble-macro mumble::with-compilation-unit (options &body body)
  (declare (ignore options))
  `(lcl:with-deferred-warnings ,@body))

#+(or sbcl ecl abcl ccl cmu mcl allegro lispworks)
(define-mumble-import with-compilation-unit)

#+(or akcl wcl)
(define-mumble-macro mumble::with-compilation-unit (options &body body)
  (declare (ignore options))
  `(progn ,@body))

#-(or sbcl ecl abcl ccl lucid allegro cmu akcl mcl lispworks wcl)
(missing-mumble-definition mumble::with-compilation-unit)


(define-mumble-function mumble::eval (form &optional compile-p)
  (if compile-p
      (call-with-code-quality
       (lambda ()
         (mumble::with-compilation-unit ()
           (eval-compiling-functions form))))
      (eval form)))

;;; In-core compilation uses *code-quality* like compile-file does
;;; (mumble-compile-file-1), but only for its own extent where the host
;;; can scope a policy.

(defun call-with-code-quality (thunk)
  (cond ((null *code-quality*)
         (funcall thunk))
        #+sbcl
        (t
         (with-compilation-unit (:policy (code-quality-declaration *code-quality*))
           (funcall thunk)))
        #-sbcl
        (t
         (code-quality-hack *code-quality*)
         (funcall thunk))))


;;; Simply doing (funcall (compile nil `(lambda () ,form))) would work
;;; except that top-level-ness actions would be lost (causing extraneous
;;; warning messages about global variables whose references are compiled
;;; before a previous predefine is executed, etc).  So make an attempt
;;; to process nested top-level forms in order.  This doesn't look for
;;; all of the common-lispy things that might show up in macro expansions,
;;; but it's close enough.

(defun eval-compiling-functions (form)
  (if (atom form)
      (eval form)
      (let ((fn  (car form)))
	(cond ((or (eq fn 'mumble::begin)
		   (eq fn 'progn))
	       (do ((forms (cdr form) (cdr forms)))
		   ((null (cdr forms)) (eval-compiling-functions (car forms)))
		   (eval-compiling-functions (car forms))))
	      ((eq fn 'mumble::define)
	       (if (consp (cadr form))
		   (compile-define form)
		   (compile-other form)))
	      ((eq fn 'mumble::define-integrable)
	       (if (consp (cadr form))
		   (progn
		     (proclaim `(inline ,(car (cadr form))))
		     (compile-define form))
		   (compile-other form)))
	      ((eq fn 'mumble::predefine)
	       (do-predefine (cadr form)))
	      ((macro-function fn)
	       (eval-compiling-functions (macroexpand-1 form)))
	      (t
	       (compile-other form))))))

(defun compile-define (form)
  (let ((name  (car (cadr form)))
	(args  (mung-lambda-list (cdr (cadr form))))
	(body  (cddr form)))
    (compile name `(lambda ,args ,@body))
    name))

(defun compile-other (form)
  (funcall (compile nil `(lambda () ,form))))


;;; Load and compile-file aren't directly imported from the host
;;; Common Lisp because we want to do our own defaulting of file
;;; name extensions.

(define-mumble-function mumble::load (filename)
  (let ((*readtable* *mumble-readtable*))
    (mumble-load-1 filename)))

(defun mumble-load-1 (filename)
  (setq filename (expand-filename filename))
  (if (string= (mumble::filename-type filename) "")
      (let ((source-file  (build-source-filename filename))
	    (binary-file  (build-binary-filename filename)))
	(if (and (probe-file binary-file)
		 (> (file-write-date binary-file)
		    (file-write-date source-file)))
	    (load binary-file)
	    (load source-file)))
      (load filename)))


;;; This is used to control OPTIMIZE declarations in a somewhat more
;;; portable way -- different implementations may need slightly different
;;; combinations.
;;; 0 = do as little as possible when compiling code
;;; 1 = use "default" compiler settings
;;; 2 = omit safety checks and do "easy" speed optimizations.
;;; 3 = do as much as possible; type inference, inlining, etc.  May be slow.
;;; #f = don't mess with optimize settings.

(defvar *code-quality* nil)
(define-mumble-import *code-quality*)

;;; ABCL generates code the JVM rejects (VerifyError) for some functions
;;; compiled with (safety 0), e.g. Prelude's formatRealFloat; it gets
;;; (safety 1) instead.  ECL's (safety 1) reads the car of a number without
;;; a check, which is what level 1 is for; it gets (safety 2).

(defun code-quality-declaration (q)
  #+abcl (subst '(safety 1) '(safety 0) (code-quality-declaration-1 q)
                :test #'equal)
  #+ecl (subst '(safety 2) '(safety 1) (code-quality-declaration-1 q)
               :test #'equal)
  #-(or abcl ecl) (code-quality-declaration-1 q))

(defun code-quality-declaration-1 (q)
  (case q
    (0 '(optimize (speed 1) (safety 3) (compilation-speed 3) (debug 1)))
    (1 '(optimize (speed 1) (safety 1) (compilation-speed 3) (debug 1)))
    (2 '(optimize (speed 3) (safety 0) (compilation-speed 3) (debug 0)))
    (3 '(optimize (speed 3) (safety 0) (compilation-speed 0) (debug 0)))
    (t (warn "Bogus *code-quality* setting ~s." q) nil)))

;;; A form beyond the size where SBCL's constraint propagation, quadratic
;;; in the function's blocks and constraints, takes gigabytes (GHC's
;;; PrimOp.primOpInfo, a case of 1053 alternatives): compiled without it
;;; (dump-interface.mumble's write-compiled-code-file).  The phase itself
;;; still happens, with nothing done in it: SBCL puts some transforms off
;;; until after it, and a structure test (%INSTANCE-TYPEP) that is never
;;; transformed is an error, which is what sb-c::*constraint-propagate* off
;;; gives.
(defvar *big-form* nil)

(defun big-form-compile-mode (on)
  #+sbcl
  (progn
    (unless (sb-int:encapsulated-p 'sb-c::constraint-propagate 'big-form)
      (sb-int:encapsulate 'sb-c::constraint-propagate 'big-form
                          (lambda (f component)
                            (unless *big-form* (funcall f component)))))
    (setf *big-form* on))
  #-sbcl (declare (ignore on))
  nil)
(define-mumble-import big-form-compile-mode)

;;; Calls THUNK, which compiles a file of data (a unit's interface: code
;;; that builds a structure once, when it is loaded).  ECL compiles through
;;; the C compiler, whose optimizers take minutes and gigabytes over such
;;; long straight-line code (the prelude's interface: 2 minutes and more
;;; than 10 GB at -O1 and above, 10 seconds at -O0), so there it is told
;;; not to optimize.
(defun call-compiling-data (thunk)
  #+ecl
  (let ((c::*cc-flags* (concatenate 'string c::*cc-flags*
                                    " -O0 -g0 -U_FORTIFY_SOURCE"))
        (c::*cc-optimize* "-O0"))
    (funcall thunk))
  #-ecl
  (funcall thunk))
(define-mumble-import call-compiling-data)

(defun code-quality-hack (q)
  (let ((decl (code-quality-declaration q)))
    (when decl (proclaim decl))
    ;; each function checks the stack on entry, at (safety 0) too: without
    ;; that a stack overflow is a memory fault, which ends the process
    #+ecl (when decl (proclaim '(ext:check-stack-overflow 3)))))


;;; If we don't do this, code generated with high code-quality settings
;;; can't be interrupted with ^C.

#+allegro
(setf compiler:generate-interrupt-checks-switch
      #'(lambda (safety space speed debug)
	  (declare (ignore safety space speed debug))
	  t))


;;; Note that we expect the binary filename (if supplied) to be
;;; relative to the current directory, not to the source filename.
;;; Lucid and AKCL (and maybe other implementations) merge the :output-file
;;; pathname with the source filename, but the merge by expand-filename
;;; should prevent it from doing anything.

(define-mumble-function mumble::compile-file (filename &optional binary)
  (let ((*readtable* *mumble-readtable*))
    (mumble-compile-file-1 filename binary)))

(defun mumble-compile-file-1 (filename binary)
  (if *code-quality* (code-quality-hack *code-quality*))
  (setq filename (expand-filename filename))
  (if (string= (mumble::filename-type filename) "")
      (setq filename (build-source-filename filename)))
  ;; Generated code: the host compiler's optimization notes are noise
  ;; (and would land in a batch program's output).
  (let ((*compile-verbose* nil)
	(*compile-print* nil))
    (handler-bind (#+sbcl (sb-ext:compiler-note #'muffle-warning))
      ;; NIL is a file that could not be compiled (ECL): an old one's
      ;; output is not to be taken for it
      (or (if binary
	      (compile-file filename
			    :output-file
			    (ensure-directories-exist (expand-filename binary)))
	      (compile-file filename))
	  (error "~A could not be compiled." filename)))))


;;; See cl-init.lisp for initialization of *lisp-binary-file-type*.

(define-mumble-constant source-file-type ".mumble")
(define-mumble-constant binary-file-type *lisp-binary-file-type*)
(define-mumble-import source-file-type)
(define-mumble-import binary-file-type)


(defun build-source-filename (filename)
  (mumble::assemble-filename filename filename source-file-type))

(defun build-binary-filename (filename)
  (mumble::assemble-filename filename filename binary-file-type))

(proclaim '(ftype (function (simple-string) simple-string)
		  mumble::filename-place
		  mumble::filename-name
		  mumble::filename-type
		  expand-filename))

(proclaim '(ftype (function (simple-string simple-string simple-string)
			    simple-string)
		  mumble::assemble-filename))

(define-mumble-function mumble::assemble-filename (place name type)
  (concatenate 'string
	       (mumble::filename-place place)
	       (mumble::filename-name name)
	       (mumble::filename-type type)))

(define-mumble-function mumble::filename-place (filename)
  (declare (simple-string filename))
  (let ((slash  (position #\/ filename :from-end t)))
    (if slash
	(subseq filename 0 (1+ slash))
	"")))

;;; The type is what follows the last dot, when it is one the compiler
;;; reads or writes: x.y.hs is the file x.y of type .hs, and x.y, a name
;;; put together from it, has no type.
(defparameter *file-types*
  (append '(".hs" ".lhs" ".hu" ".hi" ".h" ".lisp" ".mumble" ".scm" ".c" ".o" ".fasl")
	  (list source-file-type binary-file-type)))

(defun filename-type-position (filename)
  (declare (simple-string filename))
  (let* ((slash  (position #\/ filename :from-end t))
	 (dot    (position #\. filename :start (if slash (1+ slash) 0) :from-end t)))
    (and dot
	 (member (subseq filename dot) *file-types* :test #'string=)
	 dot)))

(define-mumble-function mumble::filename-name (filename)
  (declare (simple-string filename))
  (let ((slash  (position #\/ filename :from-end t)))
    (subseq filename (if slash (1+ slash) 0) (filename-type-position filename))))

(define-mumble-function mumble::filename-type (filename)
  (declare (simple-string filename))
  (let ((dot (filename-type-position filename)))
    (if dot (subseq filename dot) "")))


;;; This function is called by all functions that pass filenames down
;;; to the operating system.  It does environment variable substitution
;;; and merging with *default-pathname-defaults* (set by the cd function).
;;; Since this function translates mumble's notion of pathnames into
;;; a lower-level representation, this function should never need to
;;; be called outside of this file.

(defun expand-filename (filename)
  (declare (simple-string filename))
  ;; (ECL's namestring returns a non-simple string; mumble strings are simple)
  (coerce-to-simple-string
   (namestring
    (merge-pathnames
      (fix-filename-syntax 
        (if (eql (schar filename 0) #\$)
	    (let* ((end    (length filename))
		   (slash  (or (position #\/ filename) end))
		   (new    (mumble::getenv (subseq filename 1 slash))))
	      (if new
		  (concatenate 'string new (subseq filename slash end))
		  filename))
	    filename)
        )))))

(defun coerce-to-simple-string (string)
  (if (simple-string-p string) string (coerce string 'simple-string)))


;;; On non-unix machines, may need to change the mumble unix-like filename
;;; syntax to whatever the normal syntax used by the implementation is.

#+mcl
(defun fix-filename-syntax (filename)
  (substitute #\: #\/ filename))

#-mcl
(defun fix-filename-syntax (filename)
  filename)


;;; AKCL's compile-file merges the output pathname against the input
;;; pathname.  If the output pathname doesn't have an explicit directory
;;; but the input pathname does, the wrong thing will happen.  This
;;; hack is so that expand-filename will always put a directory
;;; specification on both pathnames.
;;; Lucid CL does similar merging, but *default-pathname-defaults*
;;; already defaults to the truename of the current directory.

#+akcl
(setf *default-pathname-defaults* (truename "./"))


;;; WCL's *default-pathname-defaults* is OK except that it has a
;;; type of .lisp, which is inappropriate.

#+wcl
(setf *default-pathname-defaults*
      (make-pathname :directory
		     (pathname-directory *default-pathname-defaults*)))

#+(or mcl lispworks)
(setf *default-pathname-defaults*
      (truename *default-pathname-defaults*))


(define-mumble-function mumble::file-exists? (filename)
  (probe-file (expand-filename filename)))

;;; As file-exists?, but on a case-insensitive file system (macOS) the
;;; directory entry must also match the name's case: foo.hs is not Foo.hs.
(define-mumble-function mumble::file-exists-exactly? (filename)
  (let* ((path  (pathname (expand-filename filename)))
	 (found (probe-file path)))
    (and found
	 (let ((name (pathname-name path))
	       (type (pathname-type path)))
	   (some (lambda (p)
		   (and (equal (pathname-name p) name)
			(equal (pathname-type p) type)))
		 (directory (make-pathname :name :wild :type type
					   :defaults found))))
	 found)))

(define-mumble-function mumble::file-write-date (filename)
  (file-write-date (expand-filename filename)))

(define-mumble-synonym mumble::current-date get-universal-time)

(define-mumble-function mumble::get-run-time ()
  (/ (get-internal-run-time) (float internal-time-units-per-second)))


;;; Get environment variables

#+lucid
(progn
  (mumble::predefine (mumble::getenv string))
  (define-mumble-synonym mumble::getenv lcl:environment-variable))

#+cmu
(define-mumble-function mumble::getenv (string)
  (let ((symbol  (intern string (find-package "KEYWORD"))))
    (cdr (assoc symbol extensions:*environment-list*))))

#+(or akcl allegro lispworks)
(define-mumble-function mumble::getenv (string)
  (system::getenv string))

#+wcl
(define-mumble-function mumble::getenv (string)
  (lisp:getenv string))

#+sbcl
(define-mumble-function mumble::getenv (string)
  (sb-ext:posix-getenv string))

#+ccl
(define-mumble-function mumble::getenv (string)
  (ccl:getenv string))

#+(or ecl abcl)
(define-mumble-function mumble::getenv (string)
  (ext:getenv string))


;;; Hmmm.  The Mac doesn't have environment variables, so we'll have to
;;; roll our own.

#+mcl
(progn
  (defvar *environment-alist* '())
  (define-mumble-function mumble::getenv (string)
    (cdr (assoc string *environment-alist* :test #'string=)))
  )


#-(or sbcl ecl abcl ccl lucid allegro cmu akcl mcl lispworks wcl)
(missing-mumble-definition mumble::getenv)


;;; Run a subprocess and capture its output and exit status.  UIOP provides
;;; the same interface on SBCL, ECL, ABCL and CCL, unlike their process APIs.

#+(or sbcl ecl abcl ccl)
(lisp:eval-when (:compile-toplevel :load-toplevel :execute)
  (lisp:require :asdf))

#+(or sbcl ecl abcl ccl)
(define-mumble-function mumble::host-run-program-captured (program arguments)
  (multiple-value-bind (output error-output status)
      (uiop:run-program (cons program arguments)
                        :output :string :error-output :string
                        :ignore-error-status t)
    (declare (ignore error-output))
    (values output status)))


;;; Change working directory.
;;; This stores a directory pathname in *default-pathname-defaults*.
;;; See also expand-filename.

(define-mumble-function mumble::cd (filename)
  (if (not (eql (schar filename (1- (length filename))) #\/))
      (setq filename (concatenate 'string filename "/")))
  (setq *default-pathname-defaults* (pathname (expand-filename filename))))
 

;;; Leave Lisp

#+lucid
(define-mumble-synonym mumble::exit lcl:quit)

#+allegro
(define-mumble-synonym mumble::exit excl:exit)

#+cmu
(define-mumble-synonym mumble::exit  extensions:quit)

#+akcl
(define-mumble-synonym mumble::exit lisp:bye)

#+mcl
(define-mumble-synonym mumble::exit ccl:quit)

#+lispworks
(define-mumble-synonym mumble::exit lw:bye)

#+wcl
(define-mumble-synonym mumble::exit lisp:quit)

;;; What C code called through the FFI wrote with stdio (fflush (NULL)):
;;; :abort skips C's own exit.
#+sbcl
(cl:defun cl-user::flush-c-output ()
  (sb-alien:alien-funcall
    (sb-alien:extern-alien "fflush" (function sb-alien:int sb-sys:system-area-pointer))
    (sb-sys:int-sap 0)))

#+sbcl
(define-mumble-function mumble::exit (&optional (code 0))
  (cl-user::flush-c-output)
  (sb-ext:exit :code code :abort t))

#+ccl
(define-mumble-function mumble::exit (&optional (code 0))
  ;; CCL's process-exit cleanup emits a fresh-line on *STDOUT*. Mark the
  ;; stream column as zero after Haskell output so cleanup adds no byte.
  (ccl::stream-set-column lisp:*standard-output* 0)
  (ccl:quit code))

#+ecl
(define-mumble-function mumble::exit (&optional (code 0))
  (ext:quit code))

#+abcl
(define-mumble-function mumble::exit (&optional (code 0))
  (ext:exit :status code))

    
#-(or sbcl ecl abcl ccl lucid allegro cmu akcl mcl lispworks wcl)
(missing-mumble-definition mumble::exit)



;;;=====================================================================
;;; Reader support
;;;=====================================================================


;;; Mumble source reads #f and #t with a private readtable, so the
;;; standard readtable stays untouched and other CL systems can be loaded
;;; into the same image.  mumble::load and mumble::compile-file bind
;;; *readtable* to it; files loaded with the host's LOAD (tools/build/*)
;;; switch to it themselves.

#+(or sbcl ecl abcl ccl cmu mcl allegro lispworks)
(defparameter *mumble-readtable* (copy-readtable nil))

#+(or lucid akcl wcl)
(progn
  (defparameter *mumble-readtable* (copy-readtable nil))
  (setq *readtable* *mumble-readtable*)
  )

#-(or sbcl ecl abcl ccl lucid allegro cmu akcl mcl lispworks wcl)
(missing-mumble-definition *mumble-readtable*)


;;; Lucid's debugger uses the standard readtable rather than *readtable*
;;; unless you do this magic trick.

#+lucid
(sys:add-debugger-binding '*readtable* *mumble-readtable*)



(set-dispatch-macro-character #\# #\f
    #'(lambda (stream subchar arg)
	(declare (ignore stream subchar arg))
	nil)
    *mumble-readtable*)

(set-dispatch-macro-character #\# #\t
    #'(lambda (stream subchar arg)
	(declare (ignore stream subchar arg))
	t)
    *mumble-readtable*)

(export '*mumble-readtable*)



;;;=====================================================================
;;; Random stuff
;;;=====================================================================

(define-mumble-constant mumble::lisp-implementation-name *lisp-implementation-name*)
(define-mumble-import mumble::lisp-implementation-name)

(define-mumble-function mumble::identify-system ()
  (format nil "~a version ~a on ~a"
	  (or (lisp-implementation-type)
	      "Generic Common Lisp")
	  (or (lisp-implementation-version)
	      "Generic")
	  (or (machine-type)
	      "Generic Machine")))

(define-mumble-constant mumble::left-to-right-evaluation t)
(define-mumble-import mumble::left-to-right-evaluation)


#+excl
(define-mumble-function mumble::gc-messages (onoff)
  (setf (sys:gsgc-switch :print) onoff))
#+cmu
(define-mumble-function mumble::gc-messages (onoff)
  (setf extensions:*gc-verbose* onoff))
#+(or sbcl ecl abcl ccl)
(define-mumble-function mumble::gc-messages (onoff)
  onoff)
#+(or lispworks akcl wcl mcl)
(define-mumble-function mumble::gc-messages (onoff)
  onoff)   ; can't figure out if they have a hook or not
#+lucid
(define-mumble-function mumble::gc-messages (onoff)
  (setf lcl:*gc-silence* (not onoff))
  onoff)


#-(or sbcl ecl abcl ccl lucid cmu allegro akcl mcl lispworks wcl)
(missing-mumble-definition mumble::gc-messages)


(define-mumble-import identity)


;;;=====================================================================
;;; Host extensions
;;;=====================================================================

;;; The Unicode general category of a character, as a keyword (:Lu, :Sm,
;;; ...).  SBCL and the JVM know the Unicode database; elsewhere it is
;;; approximated from the CL character predicates, which is exact for
;;; ASCII.

#+abcl
(defparameter *java-general-categories*
  ;; indexed by java.lang.Character.getType
  #(:Cn :Lu :Ll :Lt :Lm :Lo :Mn :Me :Mc :Nd :Nl :No :Zs :Zl :Zp :Cc
    :Cf :Cn :Co :Cs :Pd :Ps :Pe :Pc :Po :Sm :Sc :Sk :So :Pi :Pf))

(defparameter *ascii-general-categories*
  (let ((table (make-array 128 :initial-element :Cc)))
    (flet ((set-all (category chars)
             (loop for ch across chars
                   do (setf (svref table (char-code ch)) category))))
      (loop for code from 32 below 127
            for ch = (code-char code)
            do (setf (svref table code)
                     (cond ((upper-case-p ch) :Lu)
                           ((lower-case-p ch) :Ll)
                           ((digit-char-p ch) :Nd)
                           (t :Po))))
      (set-all :Zs " ")
      (set-all :Sm "+<=>|~")
      (set-all :Sc "$")
      (set-all :Sk "^`")
      (set-all :Pd "-")
      (set-all :Ps "([{")
      (set-all :Pe ")]}")
      (set-all :Pc "_"))
    table))

(define-mumble-function mumble::char-general-category (ch)
  (let ((code (char-code ch)))
    (cond ((< code 128)
           (svref *ascii-general-categories* code))
          #+sbcl
          (t (sb-unicode:general-category ch))
          #+abcl
          (t (svref *java-general-categories*
                    (java:jstatic "getType" "java.lang.Character" code)))
          #-(or sbcl abcl)
          (t (cond ((upper-case-p ch) :Lu)
                   ((lower-case-p ch) :Ll)
                   ((alpha-char-p ch) :Lo)
                   ((digit-char-p ch) :Nd)
                   ((<= code 159) :Cc)
                   ((or (= code 160) (<= #x2000 code #x200a)
                        (= code #x202f) (= code #x205f) (= code #x3000))
                    :Zs)
                   ((= code #x2028) :Zl)
                   ((= code #x2029) :Zp)
                   ((member code '(172 177 215 247)) :Sm)
                   ((or (<= 162 code 165) (<= #x20a0 code #x20cf)) :Sc)
                   ((<= #x2200 code #x22ff) :Sm)
                   ((graphic-char-p ch) :So)
                   (t :Cn))))))

;;; The Unicode upper/lower-case mapping of a one-character string, where
;;; the host has one (#f otherwise).

(define-mumble-function mumble::host-unicode-case-function (upper?)
  #+sbcl (if upper? #'sb-unicode:uppercase #'sb-unicode:lowercase)
  #+abcl (lambda (string)
           (let ((code (char-code (char string 0))))
             (string (code-char
                      (if upper?
                          (java:jstatic "toUpperCase" "java.lang.Character" code)
                          (java:jstatic "toLowerCase" "java.lang.Character" code))))))
  #-(or sbcl abcl)
  (lambda (string)
    (let ((entry (assoc (char-code (char string 0))
                        (if upper? *upcase-exceptions* *downcase-exceptions*))))
      (if entry (string (code-char (cdr entry))) string))))

;;; Letters whose Unicode upper or lower case is not their CL char-upcase
;;; or char-downcase (the mapping is not inverse), for hosts without a
;;; Unicode database; and Georgian's (Unicode 11), newer than their tables.
(defparameter *upcase-exceptions*
  (append
   '((181 . 924) (305 . 73) (383 . 83) (837 . 921) (962 . 931) (976 . 914)
     (977 . 920) (981 . 934) (982 . 928) (1008 . 922) (1009 . 929)
     (1013 . 917) (7835 . 7776) (8126 . 921)
     (453 . 452) (456 . 455) (459 . 458) (498 . 497))
   (loop for c from #x10D0 to #x10FF
         unless (<= #x10FB c #x10FC) collect (cons c (+ c #xBC0)))))
(defparameter *downcase-exceptions*
  (append
   '((304 . 105) (453 . 454) (456 . 457) (459 . 460) (498 . 499)
     (1012 . 952) (7838 . 223) (8486 . 969) (8490 . 107) (8491 . 229))
   (mapcar (lambda (p) (cons (cdr p) (car p)))
           (remove #x10D0 *upcase-exceptions* :key #'car :test #'>))))

;;; Wrap an integer to a signed BITS-bit two's-complement value.

(define-mumble-function mumble::wrap-signed (bits x)
  (declare (type (integer 1 128) bits) (type integer x))
  #+sbcl (sb-c::mask-signed-field bits x)
  #-sbcl (let ((u (ldb (byte bits 0) x)))
           (if (logbitp (1- bits) u) (- u (ash 1 bits)) u)))

;;; Wrap an integer to the fixnum range: Haskell's Int arithmetic.

(defconstant +fixnum-bits+ (1+ (integer-length most-positive-fixnum)))

(define-mumble-function mumble::wrap-fixnum (x)
  (declare (type integer x))
  #+sbcl (sb-c::mask-signed-field sb-vm:n-fixnum-bits x)
  #-sbcl (if (typep x 'fixnum) x (mumble::wrap-signed +fixnum-bits+ x)))

;;; (wrapping-op op a b) and (wrapping-op op a), OP one of CL's + - *
;;; and abs, A and B fixnums evaluated once: the result wrapped.  SBCL's
;;; modular arithmetic and ECL's C compute it without a bignum.

#+ecl
(defun c-wrapping-form (op args)
  (let ((expr (case op
                (+ "((cl_index)(#0))+((cl_index)(#1))")
                (- (if (rest args)
                       "((cl_index)(#0))-((cl_index)(#1))"
                       "-((cl_index)(#0))"))
                (* "((cl_index)(#0))*((cl_index)(#1))")))
        ;; the fixnum's bits to the top of the word and back, with the sign
        (shift (- (* 8 (ext:array-element-type-byte-size 'ext:cl-fixnum)) +fixnum-bits+)))
    (and expr
         `(ffi:c-inline ,args ,(mapcar (constantly :fixnum) args) :fixnum
                        ,(format nil "((cl_fixnum)((~A)<<~D))>>~D" expr shift shift)
                        :one-liner t :side-effects nil))))

(define-mumble-macro mumble::wrapping-op (op &rest args)
  #+sbcl
  `(sb-c::mask-signed-field
    ,sb-vm:n-fixnum-bits (,op ,@(mapcar (lambda (a) `(the fixnum ,a)) args)))
  #-sbcl
  (let ((portable `(the fixnum (mumble::wrap-fixnum
                                (,op ,@(mapcar (lambda (a) `(the fixnum ,a)) args))))))
    #+ecl
    (let ((c (c-wrapping-form op args)))
      ;; (the interactive system may evaluate code in ECL's interpreter,
      ;; which has no C)
      (if c
          `(ext:with-backend :c/c++ ,c :bytecodes ,portable)
          portable))
    #-ecl
    portable))

;;; Mumble strings are simple strings.  Some hosts' pathname functions
;;; (ECL's namestring) return strings with fill pointers.

(define-mumble-function mumble::simple-string-of (string)
  (coerce-to-simple-string string))

;;; The process id, for unique file names.

(define-mumble-function mumble::host-pid ()
  #+sbcl (sb-unix:unix-getpid)
  #+ecl (ext:getpid)
  #+abcl (java:jcall "pid" (java:jstatic "current" "java.lang.ProcessHandle"))
  #+ccl (ccl::getpid)
  #-(or sbcl ecl abcl ccl) 0)

;;; Weak pointers used by System.Mem.Weak.

(define-mumble-function mumble::host-make-weak-pointer (object)
  #+sbcl (sb-ext:make-weak-pointer object)
  #+ecl (ext:make-weak-pointer object)
  #+abcl (java:jnew "java.lang.ref.WeakReference" object)
  #+ccl (let ((table (make-hash-table :test #'eq :weak :key)))
         (setf (gethash object table) t)
         table)
  #-(or sbcl ecl abcl ccl) (error "Weak pointers are unsupported on ~A"
                              (lisp:lisp-implementation-type)))

(define-mumble-function mumble::host-weak-pointer-value (pointer)
  #+sbcl (sb-ext:weak-pointer-value pointer)
  #+ecl (ext:weak-pointer-value pointer)
  #+abcl (let ((value (java:jcall "get" pointer)))
           (values value (not (null value))))
  #+ccl (let ((referent nil) (found nil))
         (maphash (lambda (key value)
                    (declare (ignore value))
                    (setf referent key found t))
                  pointer)
         (values referent found))
  #-(or sbcl ecl abcl ccl) (error "Weak pointers are unsupported on ~A"
                              (lisp:lisp-implementation-type)))

;;; An eq table that does not keep its keys alive (System.Mem.StableName);
;;; where the host has none, a plain one, which does.

(define-mumble-function mumble::host-make-weak-key-table ()
  #+(or sbcl ecl abcl) (make-hash-table :test #'eq :weakness :key)
  #+ccl (make-hash-table :test #'eq :weak :key)
  #-(or sbcl ecl abcl ccl) (make-hash-table :test #'eq))

;;; Waiting for a file descriptor: SBCL's; elsewhere poll(2), through
;;; src/base/host-posix.lisp (prim.wait-fd).

(define-mumble-function mumble::host-wait-fd (fd read?)
  #+sbcl (progn (sb-sys:wait-until-fd-usable fd (if read? :input :output)) t)
  #-(or sbcl) nil)

;;; System.Posix.createPipe: elsewhere through src/base/host-posix.lisp
;;; (prim.create-pipe).

#+sbcl
(lisp:eval-when (:compile-toplevel :load-toplevel :execute)
  (lisp:require :sb-posix))

(define-mumble-function mumble::host-create-pipe ()
  #+sbcl (sb-posix:pipe)
  #-(or sbcl) (values nil nil))

;;; Compare-and-swap for IORef cells.  On other hosts than these it is a
;;; store, which only a program with one thread can rely on.

(define-mumble-function mumble::host-compare-and-swap-ref (ref old new)
  #+sbcl (sb-ext:compare-and-swap (svref ref 0) old new)
  #+ecl (mp:compare-and-swap (svref ref 0) old new)
  #-(or sbcl ecl) (progn (setf (svref ref 0) new) old))

;;; FILENAME with $VARIABLE expanded, as an absolute name.  When its
;;; directory exists, symbolic links and ".." in the directory are
;;; resolved.

(define-mumble-function mumble::absolute-filename (filename)
  (let* ((path  (pathname (expand-filename filename)))
	 (dir   (probe-file (make-pathname :name nil :type nil :version nil
					   :defaults path))))
    (coerce-to-simple-string
     (namestring (if dir
		     (make-pathname :name (pathname-name path)
				    :type (pathname-type path)
				    :defaults dir)
		     (merge-pathnames path))))))

;;; Renames FROM to TO, replacing TO: on Unix the replacement is atomic,
;;; so that another process reads either the old file or the new one.

(define-mumble-function mumble::rename-file-replacing (from to)
  (rename-file (expand-filename from) (expand-filename to)
	       #+ecl :if-exists #+ecl :supersede))

;;; A rational as the nearest float of TYPE (ties to even).  ECL rounds
;;; ties away from zero when converting large integers (10^23 becomes
;;; 1.0000000000000001d23), so the rounding is done here with integers;
;;; subnormal and overflowing results are left to the host.

(define-mumble-function mumble::rational->float (r type)
  ;; (1e400 is infinity, also while the compiler folds constants)
  #+sbcl (sb-int:with-float-traps-masked (:overflow :underflow :inexact)
           (coerce r type))
  #-sbcl
  (if (zerop r)
      (coerce 0 type)
      (let* ((digits (float-digits (coerce 1 type)))
             (a (abs r))
             (p (numerator a))
             (q (denominator a))
             (k (- digits (- (integer-length p) (integer-length q))))
             (m 0))
        (flet ((quotient (k) (round (ash p (max k 0)) (ash q (max (- k) 0)))))
          (setf m (quotient k))
          (when (>= m (ash 1 digits))
            (decf k)
            (setf m (quotient k))))
        (multiple-value-bind (lo hi)
            (if (eq type 'single-float)
                (values -125 128)
                (values -1021 1024))
          (let ((e (- (integer-length m) k)))
            (if (< lo e hi)
                (let ((f (scale-float (coerce m type) (- k))))
                  (if (minusp r) (- f) f))
                (coerce r type)))))))
