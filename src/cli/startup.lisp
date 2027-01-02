;;;; startup.lisp -- what the saved executable does before the command
;;;; line is parsed (SBCL; src/cli/cli.lisp calls startup).  It replaces
;;;; the shell script bin/yale-haskell used to be:
;;;;
;;;; 1. The environment the compiler reads ($Y2, $PRELUDE, $PRELUDEBIN,
;;;;    $HASKELL_LIBRARY, $LIBRARYBIN, $HASKELL), from where the
;;;;    executable is: <root>/build/<lisp>/<dialect>/yale-haskell.
;;;; 2. The image: one holds one dialect, so a leading --haskell98 or
;;;;    --haskell1.2, or $YALE_HASKELL_DIALECT, naming another dialect
;;;;    (or $YALE_HASKELL_LISP another Lisp) runs that build's executable
;;;;    in place of this process.
;;;; 3. Line editing: the interactive system on a terminal runs under
;;;;    rlwrap, when it is installed, with history in
;;;;    ~/.yale_haskell_history; YALE_HASKELL_RLWRAP=no turns it off.

(in-package :yale-haskell-cli)

(defun nonempty (s) (and s (plusp (length s)) s))

;;; The dialect of this image and the source tree it was built from,
;;; fixed when the image is built.
(defvar *image-dialect*
  (or (uiop:getenv "YALE_HASKELL_DIALECT") "haskell98"))
(defvar *build-root* (namestring (uiop:getcwd)))
;;; The build's directory under build/: sbcl, or sbcl-safe (make SAFE=1).
(defvar *image-build*
  (or (nonempty (uiop:getenv "YALE_HASKELL_BUILD_NAME")) "sbcl"))

(defun startup (argv)
  "Sets up the environment and returns the arguments left for the command
line, or replaces this process with the executable that should run them."
  (let* ((root (or (root-from-executable) *build-root*))
         (flag (dialect-flag (first argv)))
         (argv (if flag (rest argv) argv))
         ;; Haskell 2010, the modern Prelude and GHC's languages are
         ;; Haskell 98's dialect (the flag stays)
         (dialect (or flag
                      (and (member (first argv) '("--ghc2021" "--ghc2024" "--haskell2010"
                                                  "--modern-prelude")
                                   :test #'equal)
                           "haskell98")
                      (nonempty (uiop:getenv "YALE_HASKELL_DIALECT"))
                      *image-dialect*))
         (lisp (or (nonempty (uiop:getenv "YALE_HASKELL_LISP")) *image-build*)))
    (unless (and (string= dialect *image-dialect*) (string= lisp *image-build*))
      (let ((exe (format nil "~abuild/~a/~a/yale-haskell" root lisp dialect)))
        (unless (probe-file exe)
          (format *error-output* "yale-haskell: ~a not found; run make~@[ LISP=~a~]~@[ ~a~] first.~%"
                  exe (and (string/= lisp "sbcl")
                           (if (string= lisp "sbcl-safe") "sbcl SAFE=1" lisp))
                  (and (string/= dialect "haskell98") dialect))
          (uiop:quit 1))
        ;; the other image reads the dialect from here, not the flag
        (setenv "YALE_HASKELL_DIALECT" dialect)
        (exec exe argv)))
    (set-dialect-environment root dialect)
    (mumble-set "*RUN-PLAIN-IMAGE*"
                (lambda ()
                  (setenv "YALE_HASKELL_LIBRARY_IMAGE" "no")
                  (exec (plain-image-path) argv)))
    (when (library-image-helps-p argv)
      (exec (library-image-path) argv))
    (when (and (interactive-args-p argv)
               (isatty 0) (isatty 1)
               (string/= (or (uiop:getenv "YALE_HASKELL_RLWRAP") "") "no"))
      (let ((rlwrap (find-on-path "rlwrap")))
        (when rlwrap
          ;; and not again, in the process rlwrap starts
          (setenv "YALE_HASKELL_RLWRAP" "no")
          (exec rlwrap
                (list* "-H" (namestring (merge-pathnames ".yale_haskell_history"
                                                         (user-homedir-pathname)))
                       "-s" "1000" "-b" "(){}[],;\"'"
                       (executable-path) argv)))))
    argv))

;;; The library image, <root>/build/<lisp>/<dialect>/yale-haskell-library,
;;; is this executable with the common library modules loaded
;;; (src/compiler/csys/unit-cache.mumble, tools/build/warm).  A program runs
;;; in it when it was made from this very build; not the interactive system,
;;; where a program's module may take a library module's name at any time, nor
;;; build, whose executables would all hold those modules.
;;; $YALE_HASKELL_LIBRARY_IMAGE=no leaves it out.

(defun library-image-path ()
  (namestring (merge-pathnames "yale-haskell-library" (executable-path))))

(defun plain-image-path ()
  (namestring (merge-pathnames "yale-haskell" (executable-path))))

(defun library-image-helps-p (argv)
  (and (not (mumble-value "*LIBRARY-IMAGE*"))
       (not (equal (uiop:getenv "YALE_HASKELL_LIBRARY_IMAGE") "no"))
       (intersection argv '("--ghc2021" "--ghc2024" "--modern-prelude") :test #'equal)
       (not (interactive-args-p argv))
       (not (member "build" argv :test #'equal))
       (let ((image (ignore-errors (file-write-date (library-image-path)))))
         (and image (<= (file-write-date (plain-image-path)) image)))))

(defun dialect-flag (arg)
  (cond ((equal arg "--haskell98") "haskell98")
        ((equal arg "--haskell1.2") "haskell-1.2")))

(defun executable-path ()
  (namestring (truename sb-ext:*runtime-pathname*)))

;;; <root>/build/<lisp>/<dialect>/yale-haskell, if the root has this
;;; dialect's library (the tree may have moved since the build).

(defun root-from-executable ()
  (ignore-errors
   (let* ((dir (pathname-directory (truename sb-ext:*runtime-pathname*)))
          (root (make-pathname :directory (butlast dir 3) :name nil :type nil
                               :defaults (truename sb-ext:*runtime-pathname*))))
     (and (string= (nth (- (length dir) 3) dir) "build")
          (probe-file (merge-pathnames
                       (format nil "lib/~a/prelude/" *image-dialect*) root))
          (namestring root)))))

;;; As the Makefile's dialect_env.
(defun set-dialect-environment (root dialect)
  (let* ((root (string-right-trim "/" root))
         (build (format nil "~a/build/~a/~a" root *image-build* dialect)))
    (setenv "HASKELL" root)
    (setenv "Y2" root)
    (setenv "PRELUDE" (format nil "~a/lib/~a/prelude" root dialect))
    (setenv "PRELUDEBIN" (format nil "~a/prelude" build))
    (setenv "HASKELL_LIBRARY" (format nil "~a/lib/~a" root dialect))
    (setenv "LIBRARYBIN" (format nil "~a/lib" build))))

;;; The interactive system: no program file, or the repl command (not
;;; -e, --help, --version or run).
(defun interactive-args-p (argv)
  (loop with skip = nil
        for a in argv
        do (cond (skip (setf skip nil))
                 ((string= a "repl") (return t))
                 ((member a '("-e" "--eval" "--help" "--version" "--numeric-version" "run" "compile" "build")
                          :test #'string=)
                  (return nil))
                 ((member a *value-options* :test #'string=) (setf skip t))
                 ((and (plusp (length a)) (char= (char a 0) #\-)))
                 (t (return nil)))
        finally (return t)))

(defun find-on-path (name)
  (dolist (dir (uiop:split-string (or (uiop:getenv "PATH") "") :separator ":"))
    (let ((file (format nil "~a/~a" (if (string= dir "") "." dir) name)))
      (when (and (probe-file file) (not (uiop:directory-pathname-p (probe-file file))))
        (return file)))))

(defun setenv (name value)
  (cffi:foreign-funcall "setenv" :string name :string value :int 1 :int))

(defun isatty (fd)
  (= 1 (cffi:foreign-funcall "isatty" :int fd :int)))

;;; execv: replaces this process (it returns only on failure).

(defun exec (program args)
  (finish-output *standard-output*)
  (finish-output *error-output*)
  (let* ((all (cons program args))
         (argv (cffi:foreign-alloc :pointer :count (1+ (length all)))))
    (loop for a in all
          for i from 0
          do (setf (cffi:mem-aref argv :pointer i) (cffi:foreign-string-alloc a)))
    (setf (cffi:mem-aref argv :pointer (length all)) (cffi:null-pointer))
    (cffi:foreign-funcall "execv" :string program :pointer argv :int)
    (format *error-output* "yale-haskell: cannot run ~a~%" program)
    (uiop:quit 1)))
