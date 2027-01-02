;;;; cli.lisp -- the yale-haskell command line (doc/REVIVAL-PLAN.md, M10)
;;;;
;;;;   yale-haskell [OPTIONS] FILE [ARGS...]   compile FILE and run Main.main
;;;;   yale-haskell [OPTIONS] repl [FILE...]   the interactive system
;;;;   yale-haskell [OPTIONS]                  likewise, with no files
;;;;   yale-haskell [OPTIONS] -e EXPR [FILE...] evaluate EXPR and exit
;;;;
;;;; Plain Common Lisp over clingon; the compiler and the interactive
;;;; system (command-interface/repl.mumble) are mumble, in MUMBLE-USER.
;;;; An image holds one dialect; src/cli/startup.lisp picks the image.

(in-package :yale-haskell-cli)

(defun options ()
  (list
   (clingon:make-option :choice :long-name "backend" :short-name #\b
                        :key :backend :items '("grin" "flic") :persistent t
                        :description "code generator (default grin)")
   (clingon:make-option :string :long-name "printers" :short-name #\p
                        :key :printers :persistent t
                        :description "compiler passes to print, comma-separated (e.g. grin,codegen)")
   (clingon:make-option :flag :long-name "haskell2010" :key :haskell2010 :persistent t
                        :description "Haskell 2010 mode: the 2010 Prelude (no catch)")
   (clingon:make-option :flag :long-name "modern-prelude" :key :modern-prelude :persistent t
                        :description "GHC base's Prelude names too (Applicative, MonadFail, Semigroup, ...); implies --haskell2010")
   (clingon:make-option :flag :long-name "ghc2021" :key :ghc2021 :persistent t
                        :description "GHC2021, GHC's default language: its extensions in every module, and --modern-prelude")
   (clingon:make-option :flag :long-name "ghc2024" :key :ghc2024 :persistent t
                        :description "GHC2024: GHC2021 and DataKinds, GADTs, LambdaCase, ...; implies --modern-prelude")
   (clingon:make-option :list :long-name "extension" :short-name #\X :key :extension :persistent t
                        :description "turn on an extension in every module, as -XName does for GHC (repeatable; NoName turns one off)")
   (clingon:make-option :flag :long-name "no-optimize" :short-name #\O
                      :key :no-optimize :persistent t
                      :description "turn off the FLIC optimizer")
   (clingon:make-option :string :long-name "optimizers" :key :optimizers :persistent t
                        :description "FLIC optimizers, comma-separated: names (exactly these), +name, -name, all, none; of foldr,inline,constant,lisp,arity,float,float-in,once")
   (clingon:make-option :flag :long-name "liquid" :key :liquid :persistent t
                        :description "check the {-@ @-} refined signatures with Z3 (doc/plans/LIQUID-HASKELL.md)")
   (clingon:make-option :flag :long-name "cpp" :key :cpp :persistent t
                        :description "run the C preprocessor on every source file (files with {-# LANGUAGE CPP #-} always are)")
   (clingon:make-option :list :long-name "define" :short-name #\D :key :define :persistent t
                        :description "define a CPP macro: NAME or NAME=VALUE (repeatable)")
   (clingon:make-option :list :long-name "include-dir" :short-name #\I :key :include-dir :persistent t
                        :description "a directory for CPP's #include (repeatable)")
   (clingon:make-option :string :long-name "emit" :key :emit :persistent t
                        :description "compile without running and write these stages, comma-separated: scope,depend,cfn,flic,optimize,strictness,grin,codegen,lisp,asm")
   (clingon:make-option :string :long-name "output" :short-name #\o :key :output :persistent t
                        :description "file for --emit's output (default: standard output)")
   (clingon:make-option :string :long-name "grin-optimizations" :short-name #\g
                        :key :grin-optimizations :persistent t
                        :description "GRIN optimizations, comma-separated: names (exactly these), +name, -name, all, none; of fold,speculate,inline-eval,self-local,rep-types,ftype,copy-update")
   (clingon:make-option :string :long-name "jobs" :short-name #\j :key :jobs :persistent t
                        :description "compile in up to this many processes, 0 for one per processor (also $YALE_HASKELL_JOBS; default: one per processor, at most 4)")
   (clingon:make-option :list :long-name "search-dir" :short-name #\i
                        :key :search-dir :persistent t
                        :description "a directory to look for imported modules in (repeatable; also $YALE_HASKELL_PATH)")
   (clingon:make-option :list :long-name "package-db" :key :package-db :persistent t
                        :description "a directory of installed packages (repeatable; also $YALE_HASKELL_PACKAGE_DB)")
   (clingon:make-option :string :long-name "main-is" :key :main-is :persistent t
                        :description "the program to run: a module (its main), a function of Main, or MODULE.FUNCTION (also -main-is, as GHC has it)")
   (clingon:make-option :flag :long-name "numeric-version" :key :numeric-version :persistent t
                        :description "print the version number and exit")
   (clingon:make-option :list :long-name "foreign-library" :short-name #\l
                        :key :foreign-library :persistent t
                        :description "load a C shared library for foreign imports (repeatable)")
   (clingon:make-option :list :long-name "eval" :short-name #\e
                        :key :eval :persistent t
                        :description "evaluate an expression (repeatable) and exit")))

;;; Options that take a value, for splitting the program's own arguments
;;; off the command line.
(defparameter *value-options*
  '("-b" "--backend" "-p" "--printers" "-e" "--eval" "-g" "--grin-optimizations"
    "-l" "--foreign-library" "-D" "--define" "-I" "--include-dir" "--optimizers" "--emit" "-o" "--output"
    "-j" "--jobs" "-i" "--search-dir" "--package-db" "-X" "--extension" "--main-is"))

(defparameter *sub-commands* '("repl" "run" "compile" "build" "help"))

;;; yale-haskell [opts] FILE ARGS...: everything after FILE belongs to the
;;; program, so it is passed after "--" (clingon would parse "-x" as ours).
(defun split-program-args (argv)
  (let ((arg (first argv)))
    (cond ((null argv) '())
          ((string= arg "-main-is")
           (split-program-args (cons "--main-is" (rest argv))))
          ;; GHC's flags for errors put off until the program meets them
          ((string= arg "-fdefer-type-errors")
           (list* "-X" "DeferTypeErrors" (split-program-args (rest argv))))
          ((string= arg "-fdefer-typed-holes")
           (list* "-X" "DeferTypedHoles" (split-program-args (rest argv))))
          ((member arg *value-options* :test #'string=)
           (if (rest argv)
               (list* arg (second argv) (split-program-args (cddr argv)))
               argv))
          ((string= arg "--") argv)
          ((and (plusp (length arg)) (char= (char arg 0) #\-))
           (cons arg (split-program-args (rest argv))))
          ((member arg *sub-commands* :test #'string=) argv)
          (t (list* arg "--" (rest argv))))))

(defun apply-options (cmd)
  ;; a bad $YALE_HASKELL_SAFETY is reported here, before anything is compiled
  (handler-case (mumble-call "SAFETY-LEVEL")
    (error (c)
      (format *error-output* "yale-haskell: ~a~%" c)
      (uiop:quit 1)))
  ;; batch runs print only the program's output; :set printers changes it
  (mumble-set "*PRINTERS*" '())
  (let ((backend (clingon:getopt* cmd :backend))
        (printers (clingon:getopt* cmd :printers)))
    (when backend
      (mumble-set "*BACKEND*" (intern (string-upcase backend) "MUMBLE-USER")))
    (when printers
      (mumble-set "*PRINTERS*"
                  (mumble-call "SET-PRINTERS"
                               (uiop:split-string printers :separator ",")
                               (intern "=" "MUMBLE-USER"))))
    (when (clingon:getopt* cmd :haskell2010)
      (mumble-set "*HASKELL2010?*" t))
    (when (or (clingon:getopt* cmd :modern-prelude)
              (clingon:getopt* cmd :ghc2021)
              (clingon:getopt* cmd :ghc2024))
      (mumble-set "*MODERN-PRELUDE?*" t))
    ;; the language standard's extensions, then -X's, in every module
    ;; that is not an installed package's (src/compiler/parser/lexer.mumble)
    (mumble-set "*DEFAULT-LANGUAGE-EXTENSIONS*"
                (append (cond ((clingon:getopt* cmd :ghc2024) (list "GHC2024"))
                              ((clingon:getopt* cmd :ghc2021) (list "GHC2021"))
                              (t '()))
                        (clingon:getopt* cmd :extension)))
    (when (clingon:getopt* cmd :cpp)
      (mumble-set "*CPP?*" t))
    (when (clingon:getopt* cmd :liquid)
      (mumble-set "*LIQUID?*" t)
      ;; the program's own modules are compiled, so checked, every time
      (setf (uiop:getenv "YALE_HASKELL_CACHE") "library"))
    (when (clingon:getopt* cmd :define)
      (mumble-set "*CPP-DEFINES*" (clingon:getopt* cmd :define)))
    (when (clingon:getopt* cmd :include-dir)
      (mumble-set "*CPP-INCLUDE-DIRS*"
                  (mapcar (lambda (d) (namestring (merge-pathnames
                                                   (uiop:ensure-directory-pathname d)
                                                   (uiop:getcwd))))
                          (clingon:getopt* cmd :include-dir))))
    (when (clingon:getopt* cmd :numeric-version)
      (format t "~a~%" (mumble-value "*HASKELL-COMPILER-VERSION*"))
      (uiop:quit 0))
    (flet ((dirs (key)
             ;; (-i a:b is two directories, as with GHC)
             (loop for dirs in (clingon:getopt* cmd key)
                   nconc (loop for d in (uiop:split-string dirs :separator ":")
                               unless (string= d "")
                                 collect (namestring
                                          (merge-pathnames
                                           (uiop:ensure-directory-pathname d)
                                           (uiop:getcwd)))))))
      (when (clingon:getopt* cmd :search-dir)
        (mumble-set "*MODULE-SEARCH-PATH*" (dirs :search-dir)))
      (when (clingon:getopt* cmd :package-db)
        (mumble-set "*PACKAGE-DBS*" (dirs :package-db))))
    (when (clingon:getopt* cmd :main-is)
      (mumble-call "SET-MAIN-IS" (clingon:getopt* cmd :main-is)))
    (when (clingon:getopt* cmd :no-optimize)
      (mumble-set "*OPTIMIZERS*" '()))
    (let ((opts (clingon:getopt* cmd :optimizers)))
      (when opts
        (mumble-set "*OPTIMIZERS*"
                    (mumble-call "OPTION-LIST"
                                 (uiop:split-string opts :separator ",")
                                 (mumble-value "*OPTIMIZERS*")
                                 (mumble-value "*ALL-OPTIMIZERS*")
                                 "optimizer"))))
    (dolist (lib (clingon:getopt* cmd :foreign-library))
      ;; (a library that does not load has said so by then)
      (let ((loaded nil))
        (unwind-protect
             (setf loaded (nth-value 1 (ignore-errors
                                        (values (mumble-call "PRIM.LOAD-LIBRARY" lib)
                                                t))))
          (unless (eq loaded t)
            (finish-output *error-output*)
            (uiop:quit 1)))))
    (set-up-jobs (clingon:getopt* cmd :jobs))
    (let ((grin (clingon:getopt* cmd :grin-optimizations)))
      (when grin
        (mumble-set "*GRIN-OPTIMIZATIONS*"
                    (mumble-call "GRIN-OPTIMIZATION-LIST"
                                 (uiop:split-string grin :separator ",")
                                 (mumble-value "*GRIN-OPTIMIZATIONS*")))))))

(defun emit-stages (cmd)
  (let ((emit (clingon:getopt* cmd :emit)))
    (and emit (uiop:split-string emit :separator ","))))

(defun top-handler (cmd)
  (apply-options cmd)
  (let ((args (clingon:command-arguments cmd))
        (exprs (clingon:getopt* cmd :eval)))
    (cond (exprs (mumble-call "REPL-BATCH-EVAL" args exprs))
          ((and args (emit-stages cmd)) (compile-handler cmd))
          (args (mumble-call "BATCH-RUN" (first args) (rest args)))
          (t (mumble-call "REPL" '())))))

;;; yale-haskell compile FILE [--emit STAGES] [-o OUT]: compile without
;;; running (src/compiler/command-interface/batch.mumble).  Without
;;; --emit it only reports errors.
(defun compile-handler (cmd)
  (apply-options cmd)
  (let ((args (clingon:command-arguments cmd)))
    (unless (= (length args) 1)
      (format *error-output* "yale-haskell compile: one FILE expected~%")
      (uiop:quit 64))
    (mumble-call "EMIT-RUN" (first args) (emit-stages cmd)
                 (clingon:getopt* cmd :output))))

;;; yale-haskell build FILE [-o EXE]: a standalone executable running
;;; Main.main (batch.mumble's batch-build; main saves it).
(defun build-handler (cmd)
  (apply-options cmd)
  (let ((args (clingon:command-arguments cmd)))
    (unless (= (length args) 1)
      (format *error-output* "yale-haskell build: one FILE expected~%")
      (uiop:quit 64))
    (mumble-call (if (nonempty-environment "YALE_HASKELL_BUILD_LIBRARY_IMAGE")
                     "BATCH-BUILD-LIBRARY-IMAGE"
                     "BATCH-BUILD")
                 (first args) (clingon:getopt* cmd :output))))

(defun run-handler (cmd)
  (apply-options cmd)
  (let ((args (clingon:command-arguments cmd)))
    (if args
        (mumble-call "BATCH-RUN" (first args) (rest args))
        (progn (format *error-output* "yale-haskell run: no file~%")
               (uiop:quit 64)))))

(defun repl-handler (cmd)
  (apply-options cmd)
  (let ((exprs (clingon:getopt* cmd :eval)))
    (if exprs
        (mumble-call "REPL-BATCH-EVAL" (clingon:command-arguments cmd) exprs)
        (mumble-call "REPL" (clingon:command-arguments cmd)))))

(defun command ()
  (clingon:make-command
   :name "yale-haskell"
   :description "the Yale Haskell compiler and interactive system"
   :version (mumble-value "*HASKELL-COMPILER-VERSION*")
   :usage "[options] [FILE [ARGS...] | repl [FILE...] | compile FILE --emit STAGES [-o OUT] | -e EXPR [FILE...]]"
   :options (options)
   :handler #'top-handler
   :sub-commands
   (list (clingon:make-command :name "repl" :usage "[FILE...]"
                               :description "the interactive system (GHCi-like)"
                               :handler #'repl-handler)
         (clingon:make-command :name "compile" :usage "FILE [--emit STAGES] [-o OUT]"
                               :description "compile FILE without running it; --emit writes compiler stages"
                               :handler #'compile-handler)
         (clingon:make-command :name "build" :usage "FILE [-o EXE]"
                               :description "compile FILE into a standalone executable (default: FILE's name)"
                               :handler #'build-handler)
         (clingon:make-command :name "run" :usage "FILE [ARGS...]"
                               :description "compile FILE and run Main.main"
                               :handler #'run-handler))))

;;; The debugging timers the environment asks for (also in a saved
;;; program: saved-program-main).
(defun start-debug-timers ()
  ;; YALE_HASKELL_BACKTRACE_AFTER=N: after N seconds, each thread prints
  ;; its backtrace on standard error (to find where a compile loops), 80
  ;; frames of it, or YALE_HASKELL_BACKTRACE_FRAMES
  #+sbcl
  (let ((after (uiop:getenv "YALE_HASKELL_BACKTRACE_AFTER")))
    (when (and after (plusp (length after)))
      (let ((main-thread sb-thread:*current-thread*))
        (declare (ignore main-thread))
        (sb-thread:make-thread
         (lambda ()
           (sleep (parse-integer after))
           (dolist (th (sb-thread:list-all-threads))
             (unless (or (eq th sb-thread:*current-thread*)
                         (search "finalizer" (or (sb-thread:thread-name th) "")))
               (ignore-errors
                (sb-thread:interrupt-thread
                 th (lambda ()
                      (format *error-output* "~&--- backtrace of ~A ---~%"
                              (sb-thread:thread-name sb-thread:*current-thread*))
                      ;; frame names only, each apart: a frame interrupted
                      ;; where it has no debug information makes
                      ;; print-backtrace signal (an unknown code-location),
                      ;; which would end the compile
                      (ignore-errors
                       (let ((i 0))
                         (sb-debug:map-backtrace
                          (lambda (frame)
                            (format *error-output* "~D: ~A~%" i
                                    (handler-case
                                        (let ((*print-length* 6) (*print-level* 3))
                                          (with-output-to-string (s)
                                            (sb-debug::print-frame-call frame s)))
                                      (error ()
                                        (handler-case
                                            (sb-di:debug-fun-name (sb-di:frame-debug-fun frame))
                                          (error () "?")))))
                            (incf i))
                          :count (parse-integer
                                  (or (uiop:getenv "YALE_HASKELL_BACKTRACE_FRAMES") "80")))))
                      (finish-output *error-output*)))))))
         :name "backtrace timer"))))
  ;; YALE_HASKELL_ROOM_AFTER=N: after N seconds, the heap's contents by
  ;; type on standard error, and the closures by function (to find what a
  ;; program retains; an unevaluated thunk is a closure).  Taken in the
  ;; program's thread, after a full collection, so the heap holds what
  ;; is live and is not changing.  YALE_HASKELL_ROOM_AT_MB=M instead: once
  ;; the heap in use passes M megabytes.
  #+sbcl
  (let ((after (uiop:getenv "YALE_HASKELL_ROOM_AFTER"))
        (at-mb (uiop:getenv "YALE_HASKELL_ROOM_AT_MB")))
    (when (or (and after (plusp (length after))) (and at-mb (plusp (length at-mb))))
      (sb-thread:make-thread
       (lambda ()
         (if (and after (plusp (length after)))
             (sleep (parse-integer after))
             (loop with limit = (* (parse-integer at-mb) 1024 1024)
                   until (> (sb-kernel:dynamic-usage) limit)
                   do (sleep 0.2)))
         (let ((th (or (find "yale-haskell" (sb-thread:list-all-threads)
                             :key #'sb-thread:thread-name :test #'equal)
                       (sb-thread:main-thread))))
           (sb-thread:interrupt-thread
            th (lambda ()
                 (let ((*standard-output* *error-output*))
                   (sb-ext:gc :full t)
                   (format t "~&--- heap at ~A ---~%"
                           (if (and after (plusp (length after)))
                               (format nil "~A s" after)
                               (format nil "~A MB" at-mb)))
                   (sb-vm:instance-usage :dynamic :top-n 25)
                   (room t)
                   (print-closure-census 40)
                   (let ((name (uiop:getenv "YALE_HASKELL_ROOT_PATH")))
                     (when (and name (plusp (length name)))
                       (print-root-path name)))
                   (finish-output))))))
       :name "room timer")))
  nil)

;;; YALE_HASKELL_ROOT_PATH=NAME (with YALE_HASKELL_ROOM_AFTER): the path
;;; from a root to one live closure whose function's name contains NAME
;;; (what keeps it live); then the program exits (the search leaves the
;;; collector unable to go on).
#+sbcl
(defun print-root-path (name)
  (let ((found nil)
        (matches (make-hash-table :test 'eq)))
    (sb-sys:without-gcing
      (sb-vm:map-allocated-objects
       (lambda (obj type size)
         (declare (ignore size))
         (when (and (not found) (= type sb-vm:closure-widetag))
           (let ((f (sb-kernel:%closure-fun obj)))
             (when (multiple-value-bind (m known) (gethash f matches)
                     (if known
                         m
                         (setf (gethash f matches)
                               (and (search name (princ-to-string (sb-kernel:%fun-name f)))
                                    t))))
               (setf found (sb-ext:make-weak-pointer obj))))))
       :dynamic))
    (if found
        (progn
          (format t "~&Path from a root to a closure of ~A:~%" name)
          (sb-ext:search-roots found :criterion :oldest :print :verbose))
        (format t "~&No live closure of ~A.~%" name))
    (finish-output)
    (sb-ext:exit :code 3 :abort t)))

;;; The live closures, counted by the function they close over.
#+sbcl
(defun print-closure-census (n)
  (let ((counts (make-hash-table :test 'eq)))
    (sb-sys:without-gcing
      (sb-vm:map-allocated-objects
       (lambda (obj type size)
         (when (= type sb-vm:closure-widetag)
           (let ((e (or (gethash (sb-kernel:%closure-fun obj) counts)
                        (setf (gethash (sb-kernel:%closure-fun obj) counts)
                              (cons 0 0)))))
             (incf (car e))
             (incf (cdr e) size))))
       :dynamic))
    (let ((rows '()))
      (maphash (lambda (f e) (push (list f (car e) (cdr e)) rows)) counts)
      (setf rows (sort rows #'> :key #'third))
      (format t "~&Top ~A closures by function:~%" n)
      (loop for (f count bytes) in rows
            repeat n
            do (format t "  ~15:D bytes ~12:D  ~A~%" bytes count
                       (let ((name (sb-kernel:%fun-name f)))
                         (subseq (princ-to-string name)
                                 0 (min 200 (length (princ-to-string name))))))))))

(defun main (&optional (argv (uiop:command-line-arguments)))
  ;; The saved executable sets up its environment and picks the image
  ;; (src/cli/startup.lisp); a launcher script does that on other Lisps.
  (when (fboundp 'startup)
    (setf argv (funcall 'startup argv)))
  (setf *arguments* argv)
  ;; The compiler interns symbols in the current package and reads with
  ;; mumble's readtable.
  (setf *package* (find-package "MUMBLE-USER"))
  (setf *readtable* (symbol-value (find-symbol "*MUMBLE-READTABLE*"
                                               "MUMBLE-IMPLEMENTATION")))
  (start-debug-timers)
  (let ((args (split-program-args argv)))
    #+sbcl (run-with-program-stack (lambda () (clingon:run (command) args)))
    #-sbcl (clingon:run (command) args))
  ;; yale-haskell build: the program is compiled and loaded
  #+sbcl (when (mumble-value "*EXECUTABLE-TO-SAVE*")
           (if (save-pass-p)
               (save-executable)
               (rerun-to-save argv)))
  ;; the executable's entry point (uiop:restore-image): true is status 0
  t)

;;; The compiler and the program run in a thread of their own, whose
;;; control stack is $YALE_HASKELL_STACK_MB (default 512) MB: lazy
;;; programs recurse deeply.  The main thread's stack is small (the
;;; Makefile's IMAGE_STACK_MB), because SBCL on macOS makes the main
;;; thread's whole stack resident at startup: with 512 MB there, every
;;; run, hello world included, took 620 MB.  A thread's stack is
;;; resident only as far as it is used.  An interrupt (C-c), which SBCL
;;; delivers to the main thread, is passed on to the worker: the
;;; interactive system handles it; elsewhere it ends the program (130).

#+sbcl
(defun program-stack-bytes ()
  (let* ((env (uiop:getenv "YALE_HASKELL_STACK_MB"))
         (mb (or (and env (ignore-errors (parse-integer env))) 512)))
    ;; (SBCL keeps the size in 32 bits)
    (* (min (max mb 2) 4095) 1048576)))

#+sbcl
(defun interruptible-p ()
  (let ((sym (find-symbol "*REPL-INTERRUPTIBLE?*" "MUMBLE-USER")))
    (and sym (boundp sym) (symbol-value sym))))

;;; yale-haskell build runs in two processes.  The first compiles the
;;; program in the worker thread (filling the unit cache), then runs this
;;; executable again with $YALE_HASKELL_SAVE_PASS set; that one loads the
;;; compiled units in the main thread and saves.  SBCL on macOS faulted
;;; now and then saving an image in a process that had had a thread with
;;; a large stack (64 MB or more), as it did exiting from one.

#+sbcl
(defun save-pass-p ()
  (let ((v (uiop:getenv "YALE_HASKELL_SAVE_PASS")))
    (and v (string= v "1"))))

#+sbcl
(defun rerun-to-save (argv)
  (setenv "YALE_HASKELL_SAVE_PASS" "1")
  (setenv "YALE_HASKELL_DIALECT" *image-dialect*)
  (exec (executable-path) argv))

;;; The standalone executable (yale-haskell build): this image, the
;;; program loaded, saved with its runtime options so that every
;;; argument is the program's (SBCL's runtime would read --help and
;;; others), starting in saved-program-main.

#+sbcl
(defun save-executable ()
  (let* ((request (mumble-value "*EXECUTABLE-TO-SAVE*"))
         (program-p (cdr request))
         (output (namestring (merge-pathnames (car request) (uiop:getcwd)))))
    (finish-output *standard-output*)
    (finish-output *error-output*)
    (mumble-call "FORGET-MEMORY-BLOCK")
    (cond (program-p
           (sb-ext:save-lisp-and-die output :executable t :save-runtime-options t
                                            :toplevel #'saved-program-main))
          (t
           ;; the library image: saved as this executable was (program-op)
           (mumble-set "*EXECUTABLE-TO-SAVE*" nil)
           (setf uiop:*image-entry-point* #'main)
           (uiop:dump-image output :executable t)))))

#+sbcl
(defun saved-program-main ()
  (start-debug-timers)
  (setf *package* (find-package "MUMBLE-USER"))
  (setf *readtable* (symbol-value (find-symbol "*MUMBLE-READTABLE*"
                                               "MUMBLE-IMPLEMENTATION")))
  (let ((argv sb-ext:*posix-argv*))
    (run-with-program-stack
     (lambda ()
       (mumble-call "RUN-SAVED-EXECUTABLE"
                    (file-namestring (first argv)) (rest argv)))))
  (sb-ext:exit :code 0))

;;; uiop:quit in the worker (clingon's --help and --version, our own
;;; option errors) flushes the output and exits at once: SBCL's orderly
;;; exit from a thread other than the main one unwinds it and has the
;;; main thread exit, and with a stack of 64 MB or more that faulted.
#+sbcl
(defun quit-from-worker (quit code &rest args)
  (cond
    ;; the save pass runs the command in the main thread (save-pass-p)
    ((and (eq sb-thread:*current-thread* (sb-thread:main-thread))
          (eql code 0) (save-pass-p) (mumble-value "*EXECUTABLE-TO-SAVE*"))
     (throw 'save-pass nil))
    ((eq sb-thread:*current-thread* (sb-thread:main-thread))
     (apply quit code args))
    ;; clingon's exit after the build command's handler: the worker
    ;; ends, and the main thread goes on to save the executable (main)
    ((and (eql code 0) (mumble-value "*EXECUTABLE-TO-SAVE*"))
     (sb-thread:abort-thread))
    (t
     (ignore-errors (finish-output *standard-output*))
     (ignore-errors (finish-output *error-output*))
     (cl-user::flush-c-output)
     (sb-ext:exit :code code :abort t))))

#+sbcl
(defun run-with-program-stack (fn)
  (unless (sb-int:encapsulated-p 'uiop:quit 'quit-from-worker)
    (sb-int:encapsulate 'uiop:quit 'quit-from-worker #'quit-from-worker))
  ;; build's save pass: no worker thread (rerun-to-save)
  (when (save-pass-p)
    (catch 'save-pass (funcall fn))
    (return-from run-with-program-stack nil))
  ;; The variable has 32 bits (writing 64 cleared the one beside it, the
  ;; page size's mask, and the thread's stack had no guard page then: an
  ;; overflow was a memory fault).  Where it is wider, the size fits the
  ;; low half and the rest is 0.
  (setf (sb-alien:extern-alien "thread_control_stack_size" (sb-alien:unsigned 32))
        (program-stack-bytes))
  (let* ((package *package*)
         (readtable *readtable*)
         (main sb-thread:*current-thread*)
         (worker (sb-thread:make-thread
                  (lambda ()
                    (let ((*package* package) (*readtable* readtable))
                      (funcall fn)))
                  :name "yale-haskell")))
    ;; after passing an interrupt on, back to waiting (SBCL's SIGINT
    ;; handler offers no restart to return to)
    (loop
      (block interrupted
        (handler-bind ((sb-sys:interactive-interrupt
                         (lambda (c)
                           (declare (ignore c))
                           (sb-thread:interrupt-thread
                            worker
                            (lambda ()
                              (if (interruptible-p)
                                  ;; the interactive system's command
                                  ;; is abandoned
                                  (signal (make-condition 'sb-sys:interactive-interrupt))
                                  ;; otherwise the program ends, from the
                                  ;; main thread: unwinding the worker from
                                  ;; inside its interrupt (clingon's handler
                                  ;; exits) faulted
                                  (progn
                                    (ignore-errors (finish-output))
                                    (sb-thread:interrupt-thread
                                     main (lambda () (sb-ext:exit :code 130 :abort t)))))))
                           (return-from interrupted))))
          (return (sb-thread:join-thread worker :default nil)))))))
