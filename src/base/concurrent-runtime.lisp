;;; concurrent-runtime.lisp -- Haskell threads for Control.Concurrent
;;; (lib/haskell98/ConcurrentPrims.hi): forkIO's threads are host threads
;;; (bordeaux-threads), with MVars, delays, asynchronous exceptions
;;; (throwTo, killThread) and masking, and the lock STM's transactions
;;; hold.  Plain CL in the MUMBLE-USER package, loaded into the SBCL image
;;; by yale-haskell/executable (yale-haskell.asd).
;;;
;;; Thunks.  The first forkIO turns on the thread-safe evaluation of
;;; thunks that Control.Parallel's sparks use (*parallel-active*,
;;; src/base/parallel-runtime.lisp): a thunk is claimed with a
;;; compare-and-swap, and a thread that finds one another thread is
;;; evaluating waits for it.  A forked thread records the thunks it enters
;;; (*track-blackholes*), so that one an exception interrupts is put back
;;; to unevaluated, for a waiting thread to evaluate itself.
;;;
;;; Blocking.  An MVar operation that cannot proceed, and a transaction
;;; that retries, wait on a condition variable.  The runtime counts the
;;; live Haskell threads (the main one included) and those waiting: a
;;; thread that would wait while every live thread waits is deadlocked,
;;; and gets the exception its operation was given
;;; (BlockedIndefinitelyOnMVar, BlockedIndefinitelyOnSTM), as GHC's
;;; garbage collector finds such threads.  A thread in threadDelay, or in
;;; I/O, is not waiting, so a thread it could wake is not deadlocked.
;;;
;;; Asynchronous exceptions.  throwTo queues the exception on the target
;;; and interrupts it (host-interrupt-thread); the interruption raises the
;;; first queued exception unless the target masks them.  The runtime's
;;; own critical sections defer interruptions (without-interrupts), and a
;;; waiting thread is woken to find the exception itself: waiting is
;;; interruptible, as in GHC, unless uninterruptibleMask is in force.

(cl:in-package "MUMBLE-USER")

;;; ECL can still run an interruption that came just before the section
;;; began inside it.  The variable says so, and the thread's exceptions
;;; are looked at again after the section (raise-pending).
(cl:defvar *in-runtime-section* cl:nil)

(cl:defmacro without-host-interrupts (cl:&body body)
  #+sbcl `(sb-sys:without-interrupts ,@body)
  #+ecl `(cl:multiple-value-prog1
             (cl:let ((*in-runtime-section* cl:t))
               (mp:without-interrupts ,@body))
           (raise-missed))
  #-(or sbcl ecl) `(cl:progn ,@body))

;;; Host threads.  ECL's own, since Bordeaux Threads runs a thread with
;;; locks of its own, which an exception thrown to the thread could find
;;; held.
(cl:defmacro host-current-thread ()
  #+ecl 'mp:*current-process*
  #-ecl '(bt2:current-thread))
(cl:defmacro host-make-thread (function name)
  #+ecl `(mp:process-run-function ,name ,function)
  #-ecl `(bt2:make-thread ,function :name ,name))
(cl:defmacro host-interrupt-thread (thread function)
  #+ecl `(mp:interrupt-process ,thread ,function)
  #-ecl `(bt2:interrupt-thread ,thread ,function))
(cl:defmacro host-yield ()
  #+ecl '(mp:process-yield)
  #-ecl '(bt2:thread-yield))

;;; Locks and waiting.  On ECL a thread waits by looking again, at once
;;; the first times and then every millisecond: its condition variables
;;; (21.2.1) lost wakeups to interrupted threads.  A lock is asked for in
;;; the same way: a thread interrupted while it was in the lock's own queue
;;; could find that it held the lock already ("Attempted to recursively
;;; lock").  An interruption is put off there while the runtime holds a
;;; lock, which the interruption's own function may want.

(cl:defmacro acquire-host-lock (lock)
  #+ecl `(cl:loop for turn from 0
                  until (bt2:acquire-lock ,lock :wait cl:nil)
                  do (cl:if (cl:< turn 100) (host-yield) (cl:sleep 1/1000)))
  #-ecl `(bt2:acquire-lock ,lock))

(cl:defmacro with-host-lock ((lock) cl:&body body)
  #+ecl `(without-host-interrupts
           (acquire-host-lock ,lock)
           (cl:unwind-protect (cl:progn ,@body)
             (bt2:release-lock ,lock)))
  #-ecl `(bt2:with-lock-held (,lock) ,@body))

(cl:defmacro host-broadcast (cv)
  #+ecl (cl:progn cv cl:nil)
  #-ecl `(bt2:condition-broadcast ,cv))

;;; With LOCK held: until CV is signalled, or SECONDS have passed, or
;;; for no reason (the caller looks again).  TURN counts the caller's waits.
(cl:defmacro host-wait (cv lock turn cl:&optional seconds)
  #+ecl
  `(cl:progn
     ,cv
     (bt2:release-lock ,lock)
     (cl:unwind-protect
	  (cl:let ((seconds ,seconds)
		   (ext:*interrupts-enabled* cl:t))
	    (cl:cond (seconds (cl:sleep (cl:min seconds 1/1000)))
		     ((cl:< ,turn 100) (host-yield))
		     (cl:t (cl:sleep 1/1000))))
       (acquire-host-lock ,lock)))
  #-ecl
  (cl:progn
    turn
    (cl:if seconds
	   `(bt2:condition-wait ,cv ,lock :timeout ,seconds)
	   `(bt2:condition-wait ,cv ,lock))))

;;; A Haskell thread: its number (ThreadId), host thread, exceptions
;;; thrown to it and not yet raised, masking state (0 unmasked, 1 masked
;;; interruptibly, 2 uninterruptibly), and whether it has finished.
(cl:defstruct (hthread (:constructor make-hthread (id thread)))
  id thread (pending '()) (mask 0) (done cl:nil)
  ;; while it waits: its test of whether it may go on
  (waiting cl:nil)
  ;; what it is blocked on, for threadStatus (thread-status-number)
  (blocked 0)
  ;; forkOS's or the main one (isCurrentThreadBound)
  (bound cl:nil)
  ;; an interruption came inside a section that puts them off (ECL)
  (missed cl:nil))

(cl:defvar **conc-lock** (bt2:make-lock :name "Haskell threads"))
(cl:defvar **conc-cv** (bt2:make-condition-variable :name "MVar"))
;;; STM: transactions run one at a time, holding this lock; a retrying
;;; transaction waits on the condition variable for another one to commit
(cl:defvar **stm-lock** (bt2:make-lock :name "STM"))
(cl:defvar **stm-cv** (bt2:make-condition-variable :name "STM"))
(cl:defvar **stm-commits** 0)   ; transactions that wrote, so far

(cl:defvar **threads**                          ; number -> hthread
  #+sbcl (cl:make-hash-table :synchronized cl:t)
  #-sbcl (cl:make-hash-table))
(cl:defvar **next-thread-id** 1)
(cl:defvar **live-threads** 1)
(cl:defvar **waiting-threads** 0)
(cl:defvar **main-hthread** cl:nil)

(cl:defmacro with-conc-lock (cl:&body body)
  `(without-host-interrupts
     (with-host-lock (**conc-lock**) ,@body)))

;;; *current-hthread* (parallel-runtime.lisp) is the thread's own record.

;;; (made before the first thread is forked, and may be wanted with the
;;; lock held: the table is synchronized instead)
(cl:defun current-hthread ()
  (cl:or *current-hthread*
         **main-hthread**
         (cl:let ((h (make-hthread 1 (host-current-thread))))
           (cl:setf (hthread-bound h) cl:t)
           (cl:setf (cl:gethash 1 **threads**) h
                    **main-hthread** h))))

(cl:defun activate-threads ()
  "Before the first forked thread runs: thread-safe thunk evaluation."
  (cl:unless *parallel-active*
    (cl:setf *parallel-active* cl:t)
    (cl:setf *force-thunk-slowly* cl:t)
    #+sbcl (sb-thread:barrier (:memory))))

;;; ------------------------------------------------------------------
;;; Asynchronous exceptions

;;; With the lock held: the first exception queued on H, when it may be
;;; raised now (WAITING: in an interruptible wait, where mask 1 allows it).
;;; The caller raises it, with the thread masked until a handler takes over
;;; (prim.catch-any sets its own state), so that a second one does not
;;; replace it on the way there: GHC raises one in a single step.
(cl:defun take-pending (h waiting)
  (cl:when (cl:and (hthread-pending h)
                   (cl:or (cl:eql (hthread-mask h) 0)
                          (cl:and waiting (cl:eql (hthread-mask h) 1))))
    ;; (the thread that threw it waits for this)
    (host-broadcast **conc-cv**)
    (cl:setf (hthread-mask h) (cl:max 1 (hthread-mask h)))
    (cl:pop (hthread-pending h))))

;;; True in the runtime's own waits (wait-for, prim.thread-delay), which
;;; take an exception thrown to the thread themselves: an interruption
;;; there (SBCL runs it inside condition-wait, the lock held again) does
;;; nothing.
(cl:defvar *in-runtime-wait* cl:nil)

;;; In the target thread, H, at the interruption (unless it is ending, and
;;; no longer runs as H).
(cl:defun raise-pending (h)
  (cl:cond (*in-runtime-wait* cl:nil)
           ;; a thunk is being claimed or finished (runtime-utils.mumble)
           (*settling* (cl:setf *missed-exception* cl:t))
           ((cl:not (cl:eq h (current-hthread))) cl:nil)
           (*in-runtime-section* (cl:setf (hthread-missed h) cl:t))
           (cl:t (raise-pending-1))))

;;; A thunk is settled, and an exception came while it was not.
(cl:defun raise-missed-exception ()
  (cl:setf *missed-exception* cl:nil)
  (raise-pending (current-hthread)))

;;; At the end of a section that puts interruptions off.
(cl:defun raise-missed ()
  (cl:unless (cl:or *in-runtime-section* *in-runtime-wait*)
    (cl:let ((h (cl:or *current-hthread* **main-hthread**)))
      (cl:when (cl:and h (hthread-missed h))
        (cl:setf (hthread-missed h) cl:nil)
        (raise-pending-1)))))

;;; After a wait: an interruption during it did nothing.
(cl:defun raise-pending-if-any ()
  (cl:when (hthread-pending (current-hthread))
    (raise-pending-1)))

(cl:defun raise-pending-1 ()
  (without-host-interrupts
    (cl:let ((c (with-host-lock (**conc-lock**)
                  (take-pending (current-hthread) cl:nil))))
      (cl:when c (cl:error c)))))

;;; primThrowTo :: Int -> Exc -> IO ()
;;; Returns once the exception has been raised in the thread, or the thread
;;; has finished, as GHC's; that wait is interruptible.
(cl:defun prim.throw-to (id c)
  (cl:let ((self (current-hthread)))
    (cl:if (cl:eql id (hthread-id self))
           (throw-exception c)
           (cl:let ((target (without-host-interrupts
                              (with-host-lock (**conc-lock**)
                                (cl:let ((h (cl:gethash id **threads**)))
                                  (cl:when (cl:and h (cl:not (hthread-done h)))
                                    (cl:setf (hthread-pending h)
                                             (cl:append (hthread-pending h) (cl:list c)))
                                    (host-broadcast **conc-cv**)
                                    h))))))
             (cl:when target
               ;; (a thread waiting on STM is woken to find it too)
               (with-host-lock (**stm-lock**)
                 (host-broadcast **stm-cv**))
               (cl:ignore-errors
                (host-interrupt-thread (hthread-thread target)
                                       (cl:lambda () (raise-pending target))))
               (raise-wait-stop
                (with-conc-lock
                  (wait-for **conc-lock** **conc-cv**
                            (cl:lambda ()
                              (cl:or (hthread-done target)
                                     (cl:not (cl:member c (hthread-pending target)))))
                            4))
                cl:nil)))))
  0)

;;; primGetMask :: IO Int ; primSetMask :: Int -> IO ()
(cl:defun prim.get-mask () (hthread-mask (current-hthread)))
(cl:defun prim.set-mask (m)
  (cl:let ((h (current-hthread)))
    (cl:setf (hthread-mask h) m)
    (cl:when (cl:eql m 0) (raise-pending-1)))
  0)

;;; At the signal of an exception that a handler of this thread takes, before
;;; the stack is unwound: masked, as GHC's catch runs its handler.  Another
;;; thread's exception on the way to the handler would else replace the
;;; first one, and pass over the handler.  Signalled by the runtime, the
;;; exception masks the thread sooner (throw-exception).
(cl:defun mask-for-handler ()
  (cl:when *parallel-active*
    (cl:let ((h (current-hthread)))
      (cl:when (cl:eql (hthread-mask h) 0) (cl:setf (hthread-mask h) 1)))))

;;; ------------------------------------------------------------------
;;; Threads

(cl:defun thread-finished (h)
  (without-host-interrupts
    (with-host-lock (**conc-lock**)
      (cl:setf (hthread-done h) cl:t)
      (cl:remhash (hthread-id h) **threads**)
      (cl:decf **live-threads**)
      ;; the threads still waiting may now all be deadlocked
      (host-broadcast **conc-cv**)))
  (with-host-lock (**stm-lock**)
    (host-broadcast **stm-cv**)))

;;; primForkThread :: IO () -> IO Int
;;; The action reports its own exceptions (Control.Concurrent's forkIO);
;;; one that escapes it (an asynchronous one, after) ends the thread.
(cl:defun prim.fork-thread (action)
  (current-hthread)
  (activate-threads)
  (cl:let* ((out cl:*standard-output*) (in cl:*standard-input*)
            (err cl:*error-output*) (term cl:*terminal-io*)
            (pkg cl:*package*) (rt cl:*readtable*)
            (h (without-host-interrupts
                 (with-host-lock (**conc-lock**)
                   (cl:let ((h (make-hthread (cl:incf **next-thread-id**) cl:nil)))
                     (cl:setf (cl:gethash (hthread-id h) **threads**) h)
                     (cl:incf **live-threads**)
                     h))))
            (mask (hthread-mask (current-hthread))))
    ;; the new thread starts with the parent's masking state, as in GHC,
    ;; once its handler is there: an exception thrown to it before waits
    (cl:setf (hthread-mask h) 2)
    ;; (no exception from another thread inside make-thread: bordeaux-threads
    ;; and the host catch errors there, so it would be lost)
    (cl:setf (hthread-thread h)
             (without-host-interrupts (host-make-thread
              (cl:lambda ()
                (cl:setf (hthread-thread h) (host-current-thread))
                (cl:let ((cl:*standard-output* out) (cl:*standard-input* in)
                         (cl:*error-output* err) (cl:*terminal-io* term)
                         (cl:*package* pkg) (cl:*readtable* rt)
                         (*current-hthread* h)
                         (*track-blackholes* cl:t)
                         (*blackhole-trail* '())
                         (*settling* cl:nil)
                         (*missed-exception* cl:nil)
                         (*catch-runtime-errors* cl:t))
                  (cl:unwind-protect
                       (cl:handler-case (cl:progn
                                          (prim.set-mask mask)
                                          (run-io-action action)
                                          (cl:setf (hthread-mask h) 2))
                         (cl:serious-condition ()
                           (cl:setf (hthread-mask h) 2)
                           (restore-blackholes '())))
                    (thread-finished h))))
              (cl:format cl:nil "Haskell thread ~D" (hthread-id h)))))
    (hthread-id h)))

;;; primMyThreadId :: IO Int
(cl:defun prim.my-thread-id () (hthread-id (current-hthread)))

;;; primThreadDelay :: Int -> IO ()  (microseconds)
;;; Interruptible, as a wait is (an exception thrown to the thread wakes
;;; it), but not counted as waiting: the thread will go on by itself.
(cl:defun prim.thread-delay (us)
  (cl:when (cl:> us 0)
    (cl:let* ((self (current-hthread))
              (end (cl:+ (cl:get-internal-real-time)
                         (cl:ceiling (cl:* us cl:internal-time-units-per-second) 1000000)))
              (stop (with-conc-lock
                      (cl:loop
                        (cl:let ((c (take-pending self cl:t))
                                 (left (cl:- end (cl:get-internal-real-time))))
                          (cl:when c (cl:return c))
                          (cl:when (cl:<= left 0) (cl:return cl:nil))
                          (cl:setf (hthread-blocked self) 2)
                          (cl:let ((*in-runtime-wait* cl:t))
                            (host-wait **conc-cv** **conc-lock** 0
                                       (cl:/ left cl:internal-time-units-per-second))))))))
      (cl:setf (hthread-blocked self) 0)
      (cl:if stop (cl:error stop) (raise-pending-if-any))))
  0)

;;; primYield :: IO ()
(cl:defun prim.yield () (host-yield) 0)

;;; primThreadFinished :: Int -> IO Bool
(cl:defun prim.thread-finished (id)
  (with-host-lock (**conc-lock**)
    (cl:let ((h (cl:gethash id **threads**)))
      (cl:or (cl:null h) (hthread-done h)))))

;;; primThreadStatus :: Int -> IO Int (GHC.Conc's threadStatus): 0
;;; running, 1 finished, blocked on 2 an MVar (or in threadDelay, as GHC's
;;; threaded runtime has it), 3 STM, 4 an exception it throws
(cl:defun prim.thread-status (id)
  (with-conc-lock
    (cl:let ((h (cl:gethash id **threads**)))
      (cl:if (cl:or (cl:null h) (hthread-done h))
             1
             (hthread-blocked h)))))

;;; primNextThread :: Int -> IO Int (listThreads): the first number after
;;; ID of a thread not finished, or -1
(cl:defun prim.next-thread (id)
  (current-hthread)
  (with-conc-lock
    (cl:let ((next (cl:loop for n being the hash-keys of **threads**
                            when (cl:> n id) minimize n)))
      (cl:if (cl:or (cl:null next) (cl:zerop next)) -1 next))))

;;; primIsBound :: IO Bool ; primSetBound :: Bool -> IO ()
(cl:defun prim.is-bound () (hthread-bound (current-hthread)))
(cl:defun prim.set-bound (b)
  (cl:setf (hthread-bound (current-hthread)) b)
  0)

;;; forkOn's thread numbers and the capabilities asked for, kept after the
;;; threads finish (threadCapability).
(cl:defvar **capabilities**
  #+sbcl (cl:make-hash-table :synchronized cl:t)
  #-sbcl (cl:make-hash-table))

;;; primSetCapability :: Int -> Int -> IO ()
;;; primGetCapability :: Int -> IO Int (-1: none asked for)
(cl:defun prim.set-capability (id n)
  (cl:setf (cl:gethash id **capabilities**) n)
  0)
(cl:defun prim.get-capability (id)
  (cl:gethash id **capabilities** -1))

;;; ------------------------------------------------------------------
;;; Waiting

;;; With LOCK held: wait on CV until (funcall READY) is true; NIL then.
;;; Otherwise what stopped the wait, for the caller to raise once the lock
;;; is released: an exception thrown to the thread (waiting is
;;; interruptible), or :deadlock.
;;; WHY: what it waits on (thread-status-number).
(cl:defun wait-for (lock cv ready cl:&optional (why 2))
  (cl:let ((self (current-hthread))
           (conc? (cl:eq lock **conc-lock**)))
    (cl:macrolet ((under-conc (cl:&body body)
                    `(cl:if conc?
                            (cl:progn ,@body)
                            (with-host-lock (**conc-lock**) ,@body))))
      (under-conc (cl:incf **waiting-threads**)
                  (cl:setf (hthread-waiting self) ready
                           (hthread-blocked self) why))
      (cl:unwind-protect
           (cl:loop for turn from 0 do
             (cl:when (cl:funcall ready) (cl:return cl:nil))
             (cl:let ((stop (under-conc
                             (cl:or (take-pending self cl:t)
                                    (cl:and (cl:>= **waiting-threads** **live-threads**)
                                            (cl:not (waiting-thread-may-go?))
                                            :deadlock)))))
               (cl:when stop (cl:return stop)))
             (cl:let ((*in-runtime-wait* cl:t))
               (host-wait cv lock turn)))
        (under-conc (cl:decf **waiting-threads**)
                    (cl:setf (hthread-waiting self) cl:nil
                             (hthread-blocked self) 0))))))

;;; With the lock held: whether a waiting thread may go on, woken and
;;; not yet run (an MVar it waits on was filled, a transaction committed,
;;; an exception was thrown to it): then the threads are not deadlocked.
(cl:defun waiting-thread-may-go? ()
  (cl:loop for h being the hash-values of **threads**
           thereis (cl:and (hthread-waiting h)
                           (cl:or (cl:and (hthread-pending h) (cl:< (hthread-mask h) 2))
                                  (cl:funcall (hthread-waiting h))))))

;;; Raise what stopped a wait: BLOCKED (a thunk, the operation's deadlock
;;; exception; NIL for the runtime's own error) for a deadlock.
(cl:defun raise-wait-stop (stop blocked)
  (cl:cond ((cl:null stop) (raise-pending-if-any))
           ((cl:eq stop :deadlock)
            (cl:if blocked (throw-exception (force blocked)) (mvar-blocked)))
           (cl:t (cl:error stop))))

;;; ------------------------------------------------------------------
;;; MVars: a cell holding the value or *empty-mvar*
;;; (src/base/primops-runtime.lisp's, which GHC.Exts' MVar# shares)

(cl:defun mvar-full? (v) (cl:not (cl:eq (cl:svref v 0) *empty-mvar*)))

(cl:defun mvar-take (v blocked)
  (cl:let* ((x *empty-mvar*)
            (stop (with-conc-lock
                    (cl:or (wait-for **conc-lock** **conc-cv** (cl:lambda () (mvar-full? v)))
                           (cl:progn
                             (cl:setf x (cl:svref v 0)
                                      (cl:svref v 0) *empty-mvar*)
                             (host-broadcast **conc-cv**)
                             cl:nil)))))
    (raise-wait-stop stop blocked)
    x))

(cl:defun mvar-read (v blocked)
  (cl:let* ((x *empty-mvar*)
            (stop (with-conc-lock
                    (cl:or (wait-for **conc-lock** **conc-cv** (cl:lambda () (mvar-full? v)))
                           (cl:progn (cl:setf x (cl:svref v 0)) cl:nil)))))
    (raise-wait-stop stop blocked)
    x))

(cl:defun mvar-put (v x blocked)
  (raise-wait-stop
   (with-conc-lock
     (cl:or (wait-for **conc-lock** **conc-cv** (cl:lambda () (cl:not (mvar-full? v))))
            (cl:progn
              (cl:setf (cl:svref v 0) x)
              (host-broadcast **conc-cv**)
              cl:nil)))
   blocked)
  0)

;;; the value, or *empty-mvar*
(cl:defun mvar-try-take (v)
  (with-conc-lock
    (cl:let ((x (cl:svref v 0)))
      (cl:unless (cl:eq x *empty-mvar*)
        (cl:setf (cl:svref v 0) *empty-mvar*)
        (host-broadcast **conc-cv**))
      x)))

(cl:defun mvar-try-put (v x)
  (with-conc-lock
    (cl:unless (mvar-full? v)
      (cl:setf (cl:svref v 0) x)
      (host-broadcast **conc-cv**)
      cl:t)))

(cl:defun prim.new-mvar () (cl:vector *empty-mvar*))
(cl:defun prim.take-mvar (v blocked) (mvar-take v blocked))
(cl:defun prim.read-mvar (v blocked) (mvar-read v blocked))
(cl:defun prim.put-mvar (v x blocked) (mvar-put v x blocked))
;;; the try forms store the value in REF (a Data.IORef cell)
(cl:defun prim.try-take-mvar (v ref)
  (cl:let ((x (mvar-try-take v)))
    (cl:unless (cl:eq x *empty-mvar*)
      (cl:setf (cl:svref ref 0) x)
      cl:t)))
(cl:defun prim.try-read-mvar (v ref)
  (cl:let ((x (cl:svref v 0)))
    (cl:unless (cl:eq x *empty-mvar*)
      (cl:setf (cl:svref ref 0) x)
      cl:t)))
(cl:defun prim.try-put-mvar (v x) (mvar-try-put v x))
(cl:defun prim.is-empty-mvar (v) (cl:not (mvar-full? v)))

;;; ------------------------------------------------------------------
;;; STM (lib/haskell98/STMBase.hs): the transaction's lock, and waiting
;;; for another transaction to commit

;;; primSTMLock :: IO ()
(cl:defun prim.stm-lock ()
  (without-host-interrupts (acquire-host-lock **stm-lock**))
  0)

;;; primSTMUnlock :: Bool -> IO ()  (whether the transaction wrote)
(cl:defun prim.stm-unlock (wrote)
  (without-host-interrupts
    (cl:when wrote
      (cl:incf **stm-commits**)
      (host-broadcast **stm-cv**))
    (bt2:release-lock **stm-lock**))
  0)

;;; primSTMWait :: Exc -> IO ()  (with the lock held: until a commit;
;;; the lock is still held after, also when it raises an exception)
(cl:defun prim.stm-wait (blocked)
  (cl:let ((start **stm-commits**))
    (raise-wait-stop
     (without-host-interrupts
       (wait-for **stm-lock** **stm-cv**
                 ;; once another transaction has committed
                 (cl:lambda () (cl:/= start **stm-commits**))
                 3))
     blocked))
  0)

;;; Stable names (System.Mem.StableName): each object named has a number,
;;; as long as it is alive.  X may be a thunk: an evaluated one's value is
;;; named, an unevaluated one itself.
(cl:defvar *stable-names* (host-make-weak-key-table))
(cl:defvar *stable-names-lock* (bordeaux-threads:make-lock "stable names"))
(cl:defvar *stable-name-count* 0)

(cl:defun prim.stable-name (x)
  (cl:let ((object (if (forced? x) (unbox x) x)))
    (bordeaux-threads:with-lock-held (*stable-names-lock*)
      (cl:or (cl:gethash object *stable-names*)
	     (cl:setf (cl:gethash object *stable-names*)
		      (cl:incf *stable-name-count*))))))
