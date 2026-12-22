;;; executable.lisp -- the first component of yale-haskell/executable
;;; (yale-haskell.asd): settings for the files after it and for the
;;; saved executable.

(in-package :cl-user)

;;; The host compiler's style warnings and notes about generated code are
;;; noise in batch runs and the interactive system.
#+sbcl
(declaim (sb-ext:muffle-conditions style-warning sb-ext:compiler-note))

;;; A safe build's executable (make SAFE=1) compiles programs with the
;;; checks its Prelude has, unless $YALE_HASKELL_SAFETY says otherwise.
(setf (symbol-value (uiop:find-symbol* "*DEFAULT-SAFETY*" "MUMBLE-USER"))
      (uiop:symbol-call "MUMBLE-USER" "SAFETY-LEVEL"))

;;; The statistical profiler, for the interactive system's :profile: a
;;; saved executable cannot find SBCL's contrib modules to require them
;;; later.
#+sbcl
(require :sb-sprof)
