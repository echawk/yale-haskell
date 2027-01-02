;;;; package.lisp -- the command line's package, and how its files, plain
;;;; Common Lisp, call the compiler, which is mumble's.

(defpackage :yale-haskell-cli
  (:use :cl)
  (:export #:main))

(in-package :yale-haskell-cli)

(defun mumble-fn (name)
  (symbol-function (find-symbol name "MUMBLE-USER")))

(defun mumble-call (name &rest args)
  (apply (mumble-fn name) args))

(defun mumble-set (name value)
  (setf (symbol-value (find-symbol name "MUMBLE-USER")) value))

(defun mumble-value (name)
  (symbol-value (find-symbol name "MUMBLE-USER")))
