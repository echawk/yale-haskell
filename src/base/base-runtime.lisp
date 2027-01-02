;;; base-runtime.lisp -- primitives for the Haskell 2010 / base library
;;; modules that are not the FFI's (lib/haskell98/BasePrims.hi):
;;; exceptions (Control.Exception), processes (System.Process), the
;;; platform (System.Info), the environment and directories.  Plain CL
;;; in the MUMBLE-USER package, loaded into the image by
;;; tools/build/image.lisp like src/ffi/ffi-runtime.lisp.

(cl:in-package "MUMBLE-USER")

;;; Mutable references (Data.IORef, Data.STRef) are the runtime's cells
;;; (prim.new-ref etc., src/runtime/handle-prims.mumble).

(cl:defun prim.ref-eq (a b) (cl:eq a b))

;;; atomicModifyIORef: thunks for F's pair and its first component, the
;;; latter swapped in with the host helper; the pair's second.
(cl:defun prim.atomic-modify-ref (ref f)
  (cl:loop
    (cl:let* ((old (cl:svref ref 0))
              (r (delay (force (apply-1 f old))))
              (new (delay (force (cl:car (force r))))))
      (cl:when (cl:eq (host-compare-and-swap-ref ref old new) old)
        (cl:return (delay (force (cl:cdr (force r)))))))))

;;; GHC.Conc's threadWaitRead and threadWaitWrite: the thread blocks
;;; until the descriptor is ready (network's non-blocking sockets); other
;;; threads run meanwhile (src/base/concurrent-runtime.lisp).
(cl:defun prim.wait-fd (fd read?)
  (cl:unless (cl:or (host-wait-fd fd read?)
		    #+(and yale-cffi (not sbcl)) (sb-posix:wait-fd fd read?))
    (unsupported-operation "threadWaitRead"))
  cl:nil)

;;; Weak pointers (System.Mem.Weak): whether the key is still alive.
(cl:defun prim.weak-ptr (key) (host-make-weak-pointer key))
(cl:defun prim.weak-alive (w)
  (cl:nth-value 1 (host-weak-pointer-value w)))

;;; Mutable arrays (Data.Array.Base): simple vectors of unevaluated values,
;;; or, for an unboxed (element-strict) array whose newArray value is a
;;; Bool, a bit vector (see prim.vector-sel in array-prims.mumble).  Of
;;; the element types GHC's unboxed arrays allow, only Bool is a Lisp
;;; boolean; a value of another type written into a bit vector is an error.

(cl:defun prim.new-mut-arr (n x) (cl:make-array n :initial-element x))
(cl:defun prim.new-unboxed-mut-arr (n x)
  (cl:if (cl:or (cl:eq x cl:t) (cl:null x))
	 (cl:make-array n :element-type 'cl:bit :initial-element (cl:if x 1 0))
	 (cl:make-array n :initial-element x)))
;;; Inline: they are the inner loops of array code (starray's sieve spent
;;; a third of its time in the calls).
(cl:declaim (cl:inline prim.read-mut-arr prim.write-mut-arr))
(cl:defun prim.read-mut-arr (a i)
  (cl:declare (cl:type cl:fixnum i))
  (cl:if (cl:simple-bit-vector-p a)
	 (cl:eql (cl:sbit a i) 1)
	 (cl:svref a i)))
(cl:defun prim.write-mut-arr (a i x)
  (cl:declare (cl:type cl:fixnum i))
  (cl:if (cl:simple-bit-vector-p a)
	 (cl:setf (cl:sbit a i) (bool-bit x))
	 (cl:setf (cl:svref a i) x))
  0)

;;; Between mutable arrays and the Prelude's Array, MkArray bounds vector
;;; (a cons: a two-field constructor; src/runtime/runtime-utils.mumble's
;;; make-tuple), whose vector holds the same values: a Box is its field.

(cl:defun prim.mut-arr-to-array (b a) (cl:cons b a))
(cl:defun prim.copy-mut-arr-to-array (b a) (cl:cons b (cl:copy-seq a)))
(cl:defun prim.array-to-mut-arr (arr) (cl:cdr arr))
(cl:defun prim.copy-array-to-mut-arr (arr) (cl:copy-seq (cl:cdr arr)))

;;; Running an IO action outside IO (System.IO.Unsafe, runST): it is
;;; applied to the state token as the IO monad's bind does.

(cl:defun run-io-action (action)
  (force (apply-1 (force action) (box 'state))))

(cl:defun prim.unsafe-perform-io (action)
  (force (run-io-action action)))

;;; The action runs when its result is first demanded.
(cl:defun prim.unsafe-interleave-io (action)
  ;; the action itself is worked out only then, as in GHC
  (delay (force (run-io-action (force action)))))

;;; Exceptions.  An exception is a Lisp condition: haskell-io-error (an
;;; IOError, src/runtime/io-errors.mumble), haskell-error-call (error and
;;; pattern-match failure, src/compiler/top/errors.mumble) or an
;;; arithmetic-error from the host (division by zero).

;;; The host's condition for a control stack that is used up.
(cl:deftype host-stack-overflow ()
  #+sbcl 'sb-kernel::control-stack-exhausted
  #+ecl 'ext:stack-overflow
  #-(or sbcl ecl) cl:nil)

(cl:defun prim.catch-any (action handler)
  (cl:let ((mask (prim.get-mask))
	   (result
	    (cl:let ((mark *blackhole-trail*))
	      (handler-case-masked
		  (cl:let ((*track-blackholes* cl:t)
			   (*catch-runtime-errors* cl:t))
		    ;; the action is forced here: it may itself be an error;
		    ;; its result value stays lazy (try (return undefined)
		    ;; is Right undefined, as in GHC)
		    (cl:cons cl:t (apply-1 (force action) (box 'state))))
		((cl:or haskell-io-error haskell-error-call cl:arithmetic-error) (c)
		  ;; thunks left blackholed by the abandoned evaluation
		  (restore-blackholes mark)
		  (cl:cons cl:nil c))
		;; (Control.Exception's StackOverflow, told by the message)
		(host-stack-overflow ()
		  (restore-blackholes mark)
		  (cl:cons cl:nil (prim.make-error-call "stack overflow")))))))
    (cl:cond ((cl:car result)
	      (cl:cdr result))
	     ;; as in GHC, the handler runs masked, unless the catch already
	     ;; was (concurrent-runtime.lisp), so that an exception another
	     ;; thread throws to this one waits until it is done
	     ((cl:eql mask 0)
	      (prim.set-mask 1)
	      (cl:let ((r (apply-2 handler (box (cl:cdr result)) (box 'state))))
		(prim.set-mask 0)
		r))
	     (cl:t
	      (prim.set-mask mask)
	      (apply-2 handler (box (cl:cdr result)) (box 'state))))))

;;; YALE_HASKELL_TRACE_THROW=TEXT: a backtrace on standard error at each
;;; throw of an exception whose message contains TEXT (to find where a
;;; program throws one it later catches, as Agda's __IMPOSSIBLE__).
(cl:defvar *trace-throw* :unread)

(cl:defun trace-throw-text ()
  (cl:when (cl:eq *trace-throw* :unread)
    (cl:setf *trace-throw*
             (cl:let ((v (uiop:getenv "YALE_HASKELL_TRACE_THROW")))
               (cl:and v (cl:plusp (cl:length v)) v))))
  *trace-throw*)

(cl:defun prim.throw-exc (c)
  (cl:let ((text (trace-throw-text)))
    (cl:when (cl:and text
                     (cl:search text (cl:ignore-errors (prim.exc-message c))))
      (cl:format cl:*error-output* "~&--- throw: ~A~%" (prim.exc-message c))
      #+sbcl (sb-debug:print-backtrace :count 60 :stream cl:*error-output*)
      (cl:finish-output cl:*error-output*)))
  ;; an ExitCode no handler is left to catch: the program exits with it,
  ;; as GHC's does
  (cl:if (cl:and (cl:typep c 'haskell-exit) (cl:not *catch-runtime-errors*))
         (prim.exit-with (haskell-exit-code c))
         (throw-exception c)))

;;; 0 an IOError, 1 an ErrorCall, 2 an arithmetic error, 3 an exception
;;; of a program's own type, 4 an ExitCode
(cl:defun prim.exc-kind (c)
  (cl:typecase c
    (haskell-io-error 0)
    (haskell-exit 4)
    (haskell-user-exception 3)
    (haskell-error-call 1)
    (cl:t 2)))

;;; System.Exit's exitWith inside a catch (prim.exit-with): GHC's ExitCode
;;; exception, which handlers, finally and bracket see (hiss's hooks).  It
;;; is an error call, so that a thread or an embedding Lisp program, which
;;; catch those, end as with one.
(cl:define-condition haskell-exit (haskell-error-call)
  ((code :initarg :code :reader haskell-exit-code)))

(cl:defun prim.make-exit (code)
  (cl:make-condition 'haskell-exit :code code
                     :message (cl:if (cl:eql code 0)
                                     "ExitSuccess"
                                     (cl:format cl:nil "ExitFailure ~D" code))))

(cl:defun prim.exit-code (c) (haskell-exit-code c))

;;; An exception of a type a program defines (instance Exception T): the
;;; value, as a Data.Dynamic Dynamic, for fromException, and its shown text
;;; as the message.  It is an error call, so that uncaught it is reported
;;; as error's message is, and catch-any catches it.
(cl:define-condition haskell-user-exception (haskell-error-call)
  ((value :initarg :value :reader haskell-user-exception-value)))

(cl:defun prim.make-user-exc (msg value)
  (cl:make-condition 'haskell-user-exception :message msg :value value))

(cl:defun prim.exc-value (c)
  (haskell-user-exception-value c))

(cl:defun prim.exc-message (c)
  (cl:typecase c
    (haskell-error-call (haskell-error-call-message c))
    (haskell-arith-error (cl:svref *arith-messages* (haskell-arith-error-code c)))
    (cl:division-by-zero "divide by zero")
    (cl:t (cl:princ-to-string c))))

;;; where error was called, or ""
(cl:defun prim.exc-location (c)
  (cl:or (cl:and (cl:typep c 'haskell-error-call) (haskell-error-call-location c)) ""))

(cl:defun prim.make-error-call (msg cl:&optional (location ""))
  (cl:make-condition 'haskell-error-call :message msg :location location))

;;; An ArithException thrown by a program (throw Underflow): an
;;; arithmetic-error, as the host's own (division by zero) are, with
;;; Control.Exception's constructor number: 0 Overflow, 1 Underflow,
;;; 2 LossOfPrecision, 3 DivideByZero, 4 Denormal, 5 RatioZeroDenominator.
(cl:define-condition haskell-arith-error (cl:arithmetic-error)
  ((code :initarg :code :reader haskell-arith-error-code))
  (:report (cl:lambda (c s)
	     (cl:write-string (cl:svref *arith-messages* (haskell-arith-error-code c)) s))))

(cl:defparameter *arith-messages*
  #("arithmetic overflow" "arithmetic underflow" "loss of precision"
    "divide by zero" "denormal" "Ratio has zero denominator"))

(cl:defun prim.make-arith-error (code)
  (cl:make-condition 'haskell-arith-error :code code))

(cl:defun throw-arith-error (code)
  (prim.throw-exc (prim.make-arith-error code)))

;;; The constructor number of an arithmetic error: the host's division by
;;; zero is DivideByZero, its overflows Overflow.
(cl:defun prim.arith-code (c)
  (cl:typecase c
    (haskell-arith-error (haskell-arith-error-code c))
    (cl:division-by-zero 3)
    (cl:floating-point-overflow 0)
    (cl:floating-point-underflow 1)
    (cl:t 3)))

(cl:defun prim.identity (x) x)

;;; Processes: the exit status of sh -c COMMAND, its output going to ours.

(cl:defun prim.system (command)
  (cl:finish-output cl:*standard-output*)
  (cl:nth-value 2 (uiop:run-program (cl:list "/bin/sh" "-c" command)
				    :input :interactive :output :interactive
				    :error-output :interactive
				    :ignore-error-status cl:t)))

;;; The output of sh -c COMMAND with INPUT on its stdin; its exit code
;;; is then prim.last-exit-code.
(cl:defvar *last-exit-code* 0)
(cl:defun prim.read-process-output (command input)
  (cl:finish-output cl:*standard-output*)
  (cl:multiple-value-bind (out err code)
      (cl:with-input-from-string (in input)
	(uiop:run-program (cl:list "/bin/sh" "-c" command)
			  :input in :output :string :error-output :interactive
			  :ignore-error-status cl:t))
    (cl:declare (cl:ignore err))
    (cl:setf *last-exit-code* code)
    out))
(cl:defun prim.last-exit-code () *last-exit-code*)

;;; Network.BSD's getHostName: the host's name (gethostname)
(cl:defun prim.get-host-name () (cl:or (cl:machine-instance) "localhost"))

;;; System.Process's createProcess and readProcessWithExitCode, over
;;; uiop:launch-program / run-program.  A command is its argument words
;;; joined by NUL characters (the Haskell side's [String]); ENV, when
;;; HAS-ENV? is true, is NAME=VALUE words likewise, and replaces the
;;; environment (through env -i).  A stream mode is 0 inherit, 1 a new
;;; pipe, 2 no stream (/dev/null), 3 the handle given.

(cl:defun split-nul (s)
  (cl:if (cl:string= s "")
	 '()
	 (cl:loop for start = 0 then (cl:1+ end)
		  for end = (cl:position (cl:code-char 0) s :start start)
		  collect (cl:subseq s start end)
		  while end)))

(cl:defun process-command (argv has-env? env)
  (cl:let ((words (split-nul argv)))
    (check-program (cl:first words))
    (cl:mapcar #'process-word
	       (cl:if has-env?
		      (cl:append (cl:list "/usr/bin/env" "-i") (split-nul env) words)
		      words))))

;;; ECL starts a process before it knows whether there is such a program,
;;; and wants the words as strings of the bytes.
(cl:defun check-program (name)
  #-ecl (cl:declare (cl:ignore name))
  #+ecl
  (cl:when (cl:if (cl:find #\/ name)
		  (cl:not (cl:ignore-errors (cl:probe-file name)))
		  (cl:string= (prim.find-executable name) ""))
    (throw-exception (make-io-error 'does-not-exist "createProcess"
			     "No such file or directory" name cl:nil))))

(cl:defun process-word (word)
  #-ecl word
  #+ecl (cl:map 'cl:base-string #'cl:identity (text-to-bytes word)))

(cl:defun process-stream-arg (mode h)
  (cl:case mode
    (0 :interactive)
    (1 :stream)
    (2 cl:nil)
    (cl:t (cl:if (standard-handle? h)
		 :interactive
		 (handle-stream h)))))

(cl:defun prim.launch-process (argv cwd has-env? env in-mode in-h out-mode out-h
				    err-mode err-h)
  ;; our buffered output is not flushed first, as GHC's is not
  (cl:let ((command (process-command argv has-env? env)))
    (cl:handler-case
	(uiop:launch-program command
			     :input (process-stream-arg in-mode in-h)
			     :output (process-stream-arg out-mode out-h)
			     :error-output (process-stream-arg err-mode err-h)
			     :directory (cl:if (cl:string= cwd "") cl:nil
					       (uiop:ensure-directory-pathname cwd)))
      (cl:error (c)
	(throw-exception (make-io-error 'does-not-exist "createProcess"
				 (cl:princ-to-string c)
				 (cl:first command) cl:nil))))))

;;; ECL makes one two-way stream of a process's stdin and stdout, which
;;; closing its input would close.
(cl:defun process-stream (s output?)
  (cl:if (cl:typep s 'cl:two-way-stream)
	 (cl:if output?
		(cl:two-way-stream-output-stream s)
		(cl:two-way-stream-input-stream s))
	 s))

;;; The process's end of a pipe as a handle: 0 its stdin (we write), 1
;;; its stdout, 2 its stderr (we read).
(cl:defun prim.process-handle (p which)
  (cl:let ((name (cl:format cl:nil "<process ~A>"
			    (cl:case which (0 "stdin") (1 "stdout") (cl:t "stderr")))))
    (cl:case which
      (0 (make-haskell-handle (process-stream (uiop:process-info-input p) cl:t) name cl:nil cl:t cl:nil))
      (1 (make-haskell-handle (process-stream (uiop:process-info-output p) cl:nil) name cl:t cl:nil cl:nil))
      (cl:t (make-haskell-handle (uiop:process-info-error-output p) name
				 cl:t cl:nil cl:nil)))))

;;; The exit code; a process killed by signal N is -N, as in the process
;;; package (uiop gives 128+N and N).
(cl:defun prim.wait-process (p)
  (cl:let ((in (process-stream (uiop:process-info-input p) cl:t)))
    (cl:when (cl:and in (cl:open-stream-p in))
      (cl:finish-output in)))
  (cl:multiple-value-bind (code signal) (uiop:wait-process p)
    (cl:cond (signal (cl:- signal))
	     ((cl:integerp code) code)
	     (cl:t -1))))

(cl:defun prim.process-running (p) (cl:if (uiop:process-alive-p p) cl:t cl:nil))

(cl:defun prim.process-pid (p) (uiop:process-info-pid p))

;;; createPipe: the read and write ends' descriptors, as r + w * 2^32
(cl:defun prim.create-pipe ()
  (cl:multiple-value-bind (r w)
      #+(or sbcl (not yale-cffi)) (host-create-pipe)
      #-(or sbcl (not yale-cffi)) (sb-posix:pipe)
    (cl:if (cl:and (cl:integerp r) (cl:integerp w))
           (cl:+ r (cl:ash w 32))
           (unsupported-operation "createPipe"))))

(cl:defun prim.terminate-process (p)
  (cl:when (uiop:process-alive-p p) (uiop:terminate-process p))
  0)

;;; readCreateProcess(WithExitCode): the output of the command ARGV
;;; with INPUT on its stdin; its exit code is then prim.last-exit-code,
;;; and its standard error, when CAPTURE-ERR?, prim.last-stderr (else it
;;; goes to ours).
(cl:defvar *last-stderr* "")
;;; The input and the standard error go through files, so that neither can
;;; fill a pipe while the output is read.  An exception meanwhile (timeout's)
;;; ends the process, as GHC's withCreateProcess does.
(cl:defun prim.read-process-full (argv cwd has-env? env input capture-err?)
  (cl:let ((command (process-command argv has-env? env))
	   (in-file cl:nil) (err-file cl:nil) (process cl:nil) (done? cl:nil))
    (cl:unwind-protect
	 (cl:progn
	   (cl:unless (cl:string= input "")
	     (cl:setf in-file (temporary-file-with input)))
	   (cl:when capture-err?
	     (cl:setf err-file (temporary-file-with "")))
	   (cl:setf process
		    (cl:handler-case
			(uiop:launch-program command
					     :input in-file :output :stream
					     :error-output (cl:or err-file :interactive)
					     :if-error-output-exists :supersede
					     :directory (cl:if (cl:string= cwd "") cl:nil
							       (uiop:ensure-directory-pathname cwd)))
		      (cl:file-error (c)
			(throw-exception (make-io-error 'does-not-exist "readCreateProcessWithExitCode"
						 (cl:princ-to-string c) (cl:first command) cl:nil)))
		      (cl:simple-error (c)
			(throw-exception (make-io-error 'does-not-exist "readCreateProcessWithExitCode"
						 (cl:princ-to-string c) (cl:first command) cl:nil)))))
	   (cl:let ((out (read-rest-of-stream (uiop:process-info-output process))))
	     (cl:setf *last-exit-code* (prim.wait-process process)
		      *last-stderr* (cl:if err-file
					   (uiop:read-file-string err-file)
					   "")
		      done? cl:t)
	     out))
      (cl:when process
	(cl:unless done?
	  (cl:ignore-errors (uiop:terminate-process process)))
	(cl:ignore-errors (cl:close (uiop:process-info-output process))))
      (cl:when in-file (uiop:delete-file-if-exists in-file))
      (cl:when err-file (uiop:delete-file-if-exists err-file)))))

(cl:defun temporary-file-with (text)
  (uiop:with-temporary-file (:stream out :pathname file :keep cl:t
			     :direction :output)
    (cl:write-string text out)
    file))
(cl:defun prim.last-stderr () *last-stderr*)

;;; A failed command: an IOError of no particular kind ("LOC: failed").
(cl:defun prim.process-failed (location)
  (throw-exception (make-io-error 'other location "" cl:nil cl:nil)))

;;; The platform, in GHC's spelling (System.Info).

(cl:defparameter prim.os
  #+darwin "darwin" #+linux "linux" #+freebsd "freebsd" #+openbsd "openbsd"
  #+win32 "mingw32"
  #-(or darwin linux freebsd openbsd win32) (cl:string-downcase (cl:software-type)))

(cl:defparameter prim.arch
  #+x86-64 "x86_64" #+(or arm64 aarch64) "aarch64" #+x86 "i386"
  #-(or x86-64 arm64 aarch64 x86) (cl:string-downcase (cl:machine-type)))

;;; The environment: "" and a flag, since an empty variable is not unset.
;;; It is read and changed through libc, so that changes are seen by the
;;; host's own getenv (except on the JVM, which keeps a copy).

(cl:defun libc-getenv (name)
  #+yale-cffi (cffi:foreign-funcall "getenv" :string name :string)
  #-yale-cffi (uiop:getenv name))

(cl:defun prim.env-is-set (name) (cl:if (libc-getenv name) cl:t cl:nil))
(cl:defun prim.env-value (name) (cl:or (libc-getenv name) ""))
(cl:defun prim.set-env (name value)
  #+yale-cffi (cffi:foreign-funcall "setenv" :string name :string value :int 1 :int)
  #-yale-cffi (cl:setf (uiop:getenv name) value)
  0)
(cl:defun prim.unset-env (name)
  #+yale-cffi (cffi:foreign-funcall "unsetenv" :string name :int)
  #-yale-cffi (cl:setf (uiop:getenv name) "")
  0)

;;; getEnvironment: the NAME=VALUE strings, each followed by a NUL.  From
;;; libc's environ, so setEnv's changes are seen.
(cl:defun prim.environment ()
  (cl:let ((entries
	     (cl:or
	      #+yale-cffi
	      (cl:let ((p (cffi:foreign-symbol-pointer "environ")))
		(cl:when p
		  (cl:loop with env = (cffi:mem-ref p :pointer)
			   for i from 0
			   for e = (cffi:mem-aref env :pointer i)
			   until (cffi:null-pointer-p e)
			   collect (cffi:foreign-string-to-lisp e))))
	      #+sbcl (sb-ext:posix-environ)
	      #-sbcl cl:nil)))
    (cl:format cl:nil "~{~a~a~}"
	       (cl:loop for e in entries append (cl:list e (cl:code-char 0))))))

(cl:defun prim.home-directory ()
  (cl:or (libc-getenv "HOME") (cl:namestring (cl:user-homedir-pathname))))

(cl:defun prim.temporary-directory ()
  (cl:or (libc-getenv "TMPDIR") "/tmp"))

;;; Directories (System.Directory beyond the Haskell 98 module).

(cl:defun prim.create-directory-if-missing (parents? path)
  (cl:if parents?
	 (cl:ensure-directories-exist
	  (cl:concatenate 'cl:string (cl:string-right-trim "/" path) "/"))
	 ;; fails quietly when PATH exists
	 #+yale-cffi (cffi:foreign-funcall "mkdir" :string path :int #o777 :int)
	 #-yale-cffi (cl:ignore-errors
		      (cl:ensure-directories-exist (uiop:ensure-directory-pathname path))))
  0)

(cl:defun prim.remove-directory-recursive (path)
  (uiop:delete-directory-tree
   (uiop:ensure-directory-pathname (cl:string-right-trim "/" path)) :validate cl:t)
  0)

(cl:defun prim.copy-file (from to)
  (with-host-io-errors "copyFile" from
    (cl:when (directory-name? from)
      (raise-io-error 'inappropriate-type "copyFile" "is a directory" from))
    (cl:with-open-file (in (native-pathname from) :element-type '(cl:unsigned-byte 8))
      (with-host-io-errors "copyFile" to
	(cl:with-open-file (out (native-pathname to) :element-type '(cl:unsigned-byte 8)
						     :direction :output :if-exists :supersede)
	  (cl:let ((buf (cl:make-array 65536 :element-type '(cl:unsigned-byte 8))))
	    (cl:loop for n = (cl:read-sequence buf in)
		     while (cl:plusp n) do (cl:write-sequence buf out :end n)))))))
  0)

(cl:defun prim.find-executable (name)
  (cl:let ((path (libc-getenv "PATH")))
    (cl:or (cl:and path
		   (cl:loop for dir in (uiop:split-string path :separator ":")
			    for file = (cl:concatenate 'cl:string dir "/" name)
			    when (cl:and (cl:plusp (cl:length dir))
					 ;; access(file, X_OK)
					 #+yale-cffi
					 (cl:zerop (cffi:foreign-funcall "access" :string file
									 :int 1 :int))
					 #-yale-cffi (cl:probe-file file))
			      return file))
	   "")))

;;; Terminals (System.IO hIsTerminalDevice, hGetEcho, hSetEcho).  Only
;;; the standard handles (file descriptors 0, 1, 2) can be terminals;
;;; System.IO passes -1 for the others.

(cl:defun prim.is-terminal (fd)
  (cl:and (cl:<= 0 fd 2)
	  #+yale-cffi (cl:= 1 (cffi:foreign-funcall "isatty" :int fd :int))
	  #-yale-cffi (cl:interactive-stream-p
		       (cl:if (cl:= fd 0) cl:*standard-input* cl:*standard-output*))))

;;; Echo is the terminal's (stty), changed on /dev/tty.
(cl:defun prim.get-echo ()
  (cl:let ((settings (cl:ignore-errors
		      (uiop:run-program (cl:list "/bin/sh" "-c" "stty -a </dev/tty")
					:output :string :ignore-error-status cl:t))))
    (cl:and settings
	    (cl:not (cl:search " -echo " (cl:substitute #\Space #\Newline
						     (cl:concatenate 'cl:string " " settings " "))))
	    cl:t)))

(cl:defun prim.set-echo (on?)
  (uiop:run-program (cl:list "/bin/sh" "-c"
			     (cl:if on? "stty echo </dev/tty" "stty -echo </dev/tty"))
		    :ignore-error-status cl:t)
  0)

;;; hSetFileSize: the file named PATH (the handle's, flushed first by
;;; System.IO) truncated or extended to SIZE bytes.
(cl:defun prim.truncate-file (path size)
  #+yale-cffi
  (cl:unless (cl:zerop (cffi:foreign-funcall "truncate" :string path :int64 size :int))
    (raise-io-error 'illegal-operation "hSetFileSize" "cannot set the size" path))
  #-yale-cffi
  (raise-io-error 'illegal-operation "hSetFileSize" "not supported on this Lisp" path)
  0)

;;; openTempFile (base): a new file DIR/PREFIX<n>SUFFIX, created empty;
;;; its name is returned for System.IO to open.
(cl:defvar *temp-random-state* (cl:make-random-state cl:t))
(cl:defun prim.create-temp-file (dir prefix suffix)
  (cl:loop
    (cl:let ((path (cl:format cl:nil "~a/~a~d~a" (cl:string-right-trim "/" dir)
			      prefix (cl:random 1000000000 *temp-random-state*) suffix)))
      (cl:with-open-file (s path :direction :output :if-exists cl:nil
				 :if-does-not-exist :create)
	(cl:when s (cl:return path))))))

;;; Text.Regex (regex-compat): a POSIX extended regular expression as a
;;; cl-ppcre scanner, whose syntax (Perl's) agrees with ERE for the
;;; patterns programs write, [[:class:]] included.  A match is returned as
;;; one string, "M" and each group's text after a NUL (an unmatched group
;;; is empty), or "" for no match; Text.Regex splits it.
(cl:defun prim.regex-compile (pattern case-sensitive? multiline?)
  (cl:handler-case
      (cl-ppcre:create-scanner pattern
			       :case-insensitive-mode (cl:not case-sensitive?)
			       :multi-line-mode multiline?)
    (cl-ppcre:ppcre-syntax-error (c)
      (throw-exception 'haskell-error-call
		:message (cl:format cl:nil "Text.Regex.mkRegex: ~a" c)))))

(cl:defun prim.regex-match (scanner string)
  (cl:multiple-value-bind (start end gstarts gends)
      (cl-ppcre:scan scanner string)
    (cl:if (cl:null start)
	   ""
	   (cl:with-output-to-string (out)
	     (cl:write-string "M" out)
	     (cl:write-char (cl:code-char 0) out)
	     (cl:write-string (cl:subseq string start end) out)
	     (cl:loop for s across gstarts
		      for e across gends
		      do (cl:write-char (cl:code-char 0) out)
			 (cl:when s (cl:write-string (cl:subseq string s e) out)))))))

;;; Data.Typeable.  A type's representation is (name . argument reps),
;;; NAME a Lisp string ("Maybe", "[]", "->", "(,)").  The type checker
;;; makes Typeable T's dictionary as primTypeableDict "T" d1 .. dn, the di
;;; the arguments' dictionaries (util/instance-manager.mumble); Typeable
;;; has one method, so the dictionary is that method, a function from a
;;; Proxy to the representation.
(cl:defparameter prim.typeable-dict
  (make-vfun (cl:lambda (name cl:&rest dicts)
	       (cl:let ((rep (cl:cons (haskell-string->string (force name))
				      (cl:mapcar (cl:lambda (d)
						   (force (apply-1 (force d) (box 0))))
						 dicts))))
		 (cl:lambda (proxy)
		   (cl:declare (cl:ignore proxy))
		   rep)))))

;;; NAME is "Module" NUL "T" (typeable-tycon-string, instance-manager.mumble)
(cl:defun prim.typerep-name (rep)
  (cl:let* ((s (cl:car rep))
	    (i (cl:position (cl:code-char 0) s)))
    (cl:if i (cl:subseq s (cl:1+ i)) s)))
(cl:defun prim.typerep-module (rep)
  (cl:let* ((s (cl:car rep))
	    (i (cl:position (cl:code-char 0) s)))
    (cl:if i (cl:subseq s 0 i) "")))
(cl:defun prim.typerep-arity (rep) (cl:length (cl:cdr rep)))
(cl:defun prim.typerep-arg (rep i) (cl:nth i (cl:cdr rep)))
;;; (Type.Reflection's withTypeable: a dictionary from a TypeRep)
(cl:defun prim.typerep-con (module name)
  (cl:list (cl:format cl:nil "~A~A~A" module (cl:code-char 0) name)))
(cl:defun prim.typerep-app (rep arg) (cl:append rep (cl:list arg)))

;;; Data.Knob (knob): an in-memory file.  A knob is its contents (a string
;;; of bytes as characters, as ByteString's) and the string output streams
;;; of the handles writing it, drained into the contents when they are
;;; read.  Its handles are text handles in UTF-8, as the real ones are in
;;; the locale's encoding.  Mode: 0 read, 1 write (truncating), 2 append,
;;; 3 read-write (as write).
(cl:defstruct knob (data "") (outs cl:nil))

(cl:defun knob-utf8-encode (s)
  #+sbcl (cl:map 'cl:string (cl:function cl:code-char)
		 (sb-ext:string-to-octets s :external-format :utf-8))
  ;; (Babel is CFFI's)
  #+(and yale-cffi (not sbcl)) (cl:map 'cl:string (cl:function cl:code-char)
				       (babel:string-to-octets s :encoding :utf-8))
  #-(or sbcl yale-cffi) s)

(cl:defun knob-utf8-decode (s)
  #+sbcl (sb-ext:octets-to-string
	  (cl:map '(cl:vector (cl:unsigned-byte 8))
		  (cl:lambda (c) (cl:logand (cl:char-code c) 255)) s)
	  :external-format '(:utf-8 :replacement #\?))
  #+(and yale-cffi (not sbcl))
  (cl:substitute #\? (cl:code-char #xFFFD)
		 (babel:octets-to-string
		  (cl:map '(cl:vector (cl:unsigned-byte 8))
			  (cl:lambda (c) (cl:logand (cl:char-code c) 255)) s)
		  :encoding :utf-8 :errorp cl:nil))
  #-(or sbcl yale-cffi) s)

(cl:defun prim.knob-new (s) (make-knob :data s))

(cl:defun prim.knob-contents (k)
  (cl:dolist (o (cl:reverse (knob-outs k)))
    (cl:setf (knob-data k)
	     (cl:concatenate 'cl:string (knob-data k)
			     (knob-utf8-encode (cl:get-output-stream-string o)))))
  (knob-data k))

(cl:defun prim.knob-set (k s)
  (prim.knob-contents k)
  (cl:setf (knob-data k) s)
  0)

(cl:defun prim.knob-handle (k name mode)
  (cl:if (cl:eql mode 0)
	 (make-haskell-handle (cl:make-string-input-stream
			       (knob-utf8-decode (prim.knob-contents k)))
			      name cl:t cl:nil cl:nil)
	 (cl:let ((o (cl:make-string-output-stream)))
	   (prim.knob-contents k)
	   (cl:unless (cl:eql mode 2) (cl:setf (knob-data k) ""))
	   (cl:push o (knob-outs k))
	   (make-haskell-handle o name cl:nil cl:t cl:nil))))
