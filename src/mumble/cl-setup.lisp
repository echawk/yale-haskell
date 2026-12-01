;;; cl-setup.lisp -- set up mumble environment in Common Lisp
;;;
;;; author :  Sandra Loosemore
;;; date   :  10 Oct 1991
;;;
;;; This file must be loaded before either compiling or loading
;;; the cl-definitions file.


;;; The mumble package exports only those symbols that have definitions
;;; in mumble.  Many of these symbols shadow built-in CL definitions.
;;; Programs that use mumble should use the mumble package in place of
;;; (rather than in addition to) the CL package.

;;; SBCL doesn't provide the old CLtL1 "LISP" package name; the sources
;;; use lisp: prefixes all over, so add it as a nickname for COMMON-LISP.

#+sbcl
(unless (find-package "LISP")
  (sb-ext:without-package-locks
   (rename-package "COMMON-LISP" "COMMON-LISP"
                   (cons "LISP" (package-nicknames "COMMON-LISP")))))

;;; Clozure CL has no legacy LISP nickname for COMMON-LISP.
#+ccl
(unless (find-package "LISP")
  (rename-package "COMMON-LISP" "COMMON-LISP"
                  (cons "LISP" (package-nicknames "COMMON-LISP"))))

#+ecl
(unless (find-package "LISP")
  (handler-bind
      ((package-error
         (lambda (condition)
           (declare (ignore condition))
           (let ((restart (find-restart 'continue)))
             (when restart
               (invoke-restart restart))))))
    (rename-package "COMMON-LISP" "COMMON-LISP"
                    (cons "LISP"
                          (package-nicknames "COMMON-LISP")))))

;;; ABCL has its own package named LISP, which uses COMMON-LISP; its
;;; autoloader refers to it by name, so instead of being renamed it
;;; exports all of COMMON-LISP, making lisp:car and the rest work.
#+abcl
(let ((lisp (find-package "LISP")))
  (do-external-symbols (sym "COMMON-LISP")
    (export (list sym) lisp)))

;;; COMMON-LISP stays locked: mumble never redefines its symbols (see
;;; dynamic-let in cl-definitions.lisp and the printer variables in
;;; pprint.mumble).

(unless (find-package "MUMBLE")
  (make-package "MUMBLE" :use nil))


;;; The actual implementation of the mumble compatibility library happens
;;; in the MUMBLE-IMPLEMENTATION package.  We'll explicitly package-qualify
;;; all symbols from the MUMBLE package that it references, and rely
;;; on the definitional macros to arrange to export them from the MUMBLE
;;; package.

(unless (find-package "MUMBLE-IMPLEMENTATION")
  (make-package "MUMBLE-IMPLEMENTATION" :use '("LISP")))




