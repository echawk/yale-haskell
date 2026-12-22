;;; cl-config.lisp -- the host Lisp's file types and name, which the
;;; mumble support layer needs before cl-support and cl-definitions load.
;;; Loaded by cl-init.lisp (the Makefile build) and by mumble.asd.

(in-package "MUMBLE-IMPLEMENTATION")

(defvar *lisp-source-file-type* ".lisp")
(defvar *lisp-binary-file-type*
  #+lucid
  (namestring (make-pathname :type (car lcl:*load-binary-pathname-types*)))
  #+allegro
  (concatenate 'string "." excl:*fasl-default-type*)
  #+cmu
  (concatenate 'string "." (c:backend-fasl-file-type c:*backend*))
  #+sbcl
  (concatenate 'string "." sb-fasl:*fasl-file-type*)
  #+ccl
  (concatenate 'string "." (pathname-type (compile-file-pathname "x.lisp")))
  #+akcl
  ".o"
  #+mcl
  ".fasl"
  #+lispworks
  ".wfasl"
  #+wcl
  ".o"
  ;; ECL's compile-file writes an intermediate .o beside the output,
  ;; so the fasl must have its own type; other hosts use their default.
  #-(or sbcl ccl lucid allegro cmu akcl mcl lispworks wcl)
  (concatenate 'string "." (pathname-type (compile-file-pathname "x.lisp")))
  )

;;; Also the build's directory, build/<name>/; the Makefile's SAFE=1
;;; build on SBCL has one of its own ($YALE_HASKELL_BUILD_NAME).
(defvar *lisp-implementation-name*
  #+lucid "lucid"
  #+(and allegro next) "allegro-next"
  #+(and allegro (not next)) "allegro"
  #+cmu "cmu"
  #+sbcl
  (let ((name (sb-ext:posix-getenv "YALE_HASKELL_BUILD_NAME")))
    (if (and name (plusp (length name))) name "sbcl"))
  #+ccl "ccl"
  #+akcl "akcl"
  #+mcl "mcl"
  #+lispworks "lispworks"
  #+wcl "wcl"
  #+ecl "ecl"
  #+abcl "abcl"
  #-(or ecl abcl sbcl ccl lucid allegro cmu akcl mcl lispworks wcl)
  (error "Don't know how to initialize *LISP-IMPLEMENTATION-NAME*.")
  )
