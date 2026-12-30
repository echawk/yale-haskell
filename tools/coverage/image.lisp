;;; image.lisp -- a yale-haskell that writes down which of the compiler's
;;; functions it calls (tools/coverage/run builds it and reports).
;;;
;;; Every (define (NAME ..) ..) of src/compiler is encapsulated: its first
;;; call writes NAME to the file $YALE_COVERAGE_DIR/PID and takes the
;;; encapsulation off again, so a program is not slowed after that.  The
;;; list of the names, "FILE:LINE NAME", is in $YALE_COVERAGE_NAMES.

(load "tools/build/image-setup.lisp")
(asdf:load-system :yale-haskell/executable)

(in-package :cl-user)

(defvar *seen-stream* nil)
(defvar *seen-pid* nil "The process that opened it: not one it saved an image for.")
(defvar *seen-lock* (sb-thread:make-mutex :name "coverage"))

(defun note-call (name)
  "Write NAME to this process's file, if a directory for such files is given."
  (let ((dir (uiop:getenv "YALE_COVERAGE_DIR")))
    (when dir
      (sb-sys:without-interrupts
        (sb-thread:with-recursive-lock (*seen-lock*)
          (unless (eql *seen-pid* (sb-posix:getpid))
            (setf *seen-pid* (sb-posix:getpid)
                  *seen-stream*
                  (open (format nil "~a/~d" dir (sb-posix:getpid))
                        :direction :output :if-exists :append
                        :if-does-not-exist :create)))
          (write-line (symbol-name name) *seen-stream*)
          ;; the program may end by a signal or an abort
          (finish-output *seen-stream*))))))

(defun watch (name)
  "Have the first call of the function NAME noted."
  (sb-int:encapsulate name 'coverage
                      (lambda (function &rest args)
                        (sb-int:unencapsulate name 'coverage)
                        (note-call name)
                        (apply function args))))

(with-open-file (in (uiop:getenv "YALE_COVERAGE_NAMES"))
  (loop for line = (read-line in nil)
        while line
        do (let ((name (find-symbol (string-upcase (subseq line (1+ (position #\Space line))))
                                    "MUMBLE-USER")))
             (when (and name (fboundp name) (not (macro-function name)))
               (watch name)))))

(asdf:make :yale-haskell/executable)
