;;; start.lisp -- the yale-haskell executable on Lisps that cannot save
;;; an image (see launcher.lisp): load the system built by launcher.lisp from
;;; $Y2, quietly, then run the command line with this process's
;;; arguments.

#+ccl (require :asdf)

(let ((cwd *default-pathname-defaults*)
      (y2 (let ((dir (or #+ecl (ext:getenv "Y2")
                         #+abcl (ext:getenv "Y2")
                         #+ccl (ccl:getenv "Y2")
                         (error "Y2 is not set"))))
            (pathname (if (char= (char dir (1- (length dir))) #\/)
                          dir
                          (concatenate 'string dir "/"))))))
  ;; The build files use paths relative to $Y2.
  (setf *default-pathname-defaults* y2)
  #+ecl (ext:chdir y2)
  (let* ((stderr *error-output*)
         (*standard-output* (make-broadcast-stream))
         (*error-output* (make-broadcast-stream))
         (*load-verbose* nil)
         (*compile-verbose* nil))
    ;; (the load's own messages are noise, but not what stops it)
    (handler-case (load (merge-pathnames "tools/build/runtime.lisp" y2))
      (error (c)
        (format stderr "~&yale-haskell: cannot start: ~A~%" c)
        (finish-output stderr)
        #+ccl (ccl:quit 1)
        #+ecl (ext:quit 1)
        #+abcl (ext:quit :status 1))))
  (setf *default-pathname-defaults* cwd)
  #+ecl (ext:chdir cwd))

;; Quiet loads while the program runs too: a cached unit's load would
;; otherwise print ";;; Loading ..." on the program's standard output
;; (the build turns *load-verbose* on, src/mumble/cl-init.lisp).
(setf *load-verbose* nil
      *compile-verbose* nil)

(funcall (find-symbol "MAIN" "YALE-HASKELL-CLI")
         ;; the arguments after --, which the launcher passes
         #+ecl (rest (member "--" ext:*command-args* :test #'string=))
         #+ccl ccl:*unprocessed-command-line-arguments*
         #+abcl (rest (member "--" ext:*command-line-argument-list*
                              :test #'string=)))
#+ccl (mumble:exit 0)
#-ccl (uiop:quit 0)
