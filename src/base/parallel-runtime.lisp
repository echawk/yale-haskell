;;; parallel-runtime.lisp -- parallel evaluation for Control.Parallel
;;; (lib/haskell98/ParallelPrims.hi): sparks evaluated by a pool of
;;; lparallel worker threads, and the thread-safe thunk evaluation they
;;; need.  Plain CL in the MUMBLE-USER package, over host-runtime.lisp's
;;; atomic operations, loaded with the base runtime.
;;;
;;; As with GHC, the number of capabilities is +RTS -N[n] (or GHCRTS),
;;; read by strip-rts-options (src/runtime/system-prims.mumble); with one,
;;; the default, par does nothing.  Otherwise the first spark starts n - 1
;;; workers (the main thread is the n-th) and sets *parallel-active*, from
;;; which point force-thunk (src/runtime/runtime-utils.mumble) calls
;;; force-thunk-parallel below.
;;;
;;; A spark is a thunk handed to the pool, as in GHC: a worker that finds
;;; it already evaluated or being evaluated drops it (the spark
;;; "fizzles"), and one whose evaluation fails puts the thunks it had
;;; claimed back to unevaluated, so the error happens again, in the thread
;;; that demands the value.  Sparks beyond *max-sparks* waiting are
;;; dropped, as GHC's spark pool overflows.
;;;
;;; Memory ordering: the writer of a value stores it, then the marker, with
;;; write barriers before each (evaluate-claimed-thunk, and publish-thunk
;;; for a thunk entered before parallel evaluation began); every reader of
;;; an evaluated thunk (force-thunk-parallel, and force-inline and unbox
;;; inline) has a read barrier between the marker and the value.  The
;;; inline ones test *parallel-active*, a global, first, so a sequential
;;; program does not pay for them.

(cl:in-package "MUMBLE-USER")

(cl:defparameter *max-sparks* 8192)

;;; The Haskell thread's record (concurrent-runtime.lisp): bound in each forked thread; the main thread
;;; (and any other host thread) has the main record.
(cl:defvar *current-hthread* cl:nil)

(yale-host:defglobal **pending-sparks** (cl:list 0))
(yale-host:defglobal **spark-lock** (yale-host:make-mutex :name "spark pool"))

(cl:defun capabilities ()
  "The number of capabilities: -N's, or for -N alone one per processor."
  (cl:if (cl:eql *capabilities* 0)
         (cl:max 1 (cl:or (cl:ignore-errors
                           (cl:parse-integer
                            (uiop:run-program '("sysctl" "-n" "hw.ncpu")
                                              :output :string :ignore-error-status cl:t)
                            :junk-allowed cl:t))
                          (cl:ignore-errors
                           (cl:parse-integer
                            (uiop:run-program '("nproc") :output :string
                                                         :ignore-error-status cl:t)
                            :junk-allowed cl:t))
                          1))
         *capabilities*))

(cl:defun ensure-spark-pool ()
  "Start the workers, once; true when there are any."
  (cl:or lparallel:*kernel*
         (yale-host:with-mutex (**spark-lock**)
           (cl:or lparallel:*kernel*
                  (cl:let ((n (capabilities)))
                    (cl:when (cl:> n 1)
                      (cl:setf *capabilities* n)
                      ;; before any worker runs (read-barrier tests it)
                      (cl:setf *parallel-active* cl:t)
                      (cl:setf *force-thunk-slowly* cl:t)
                      (yale-host:barrier (:memory))
                      (cl:setf lparallel:*kernel*
                               (lparallel:make-kernel (cl:1- n) :name "spark"))))))))

;;; ------------------------------------------------------------------
;;; Thunks

(cl:defun force-thunk-parallel (th)
  "Evaluate thunk TH (not known to be evaluated) when other threads may
be evaluating thunks too."
  (cl:let ((spins 0))
    (cl:loop
      (cl:let ((c (cl:car th)))
        (cl:cond
          ((cl:eq c '|%thunk-evaluated%|)
           (yale-host:barrier (:read))
           (cl:return (cl:cdr th)))
          ((cl:eq c '|%thunk-unevaluated%|)
           (cl:setf *settling* cl:t)
           (cl:if (cl:eq (yale-host:compare-and-swap (cl:car th) '|%thunk-unevaluated%|
                                                  '|%thunk-blackhole%|)
                         '|%thunk-unevaluated%|)
                  (cl:return (evaluate-claimed-thunk th))
                  (settled)))
          (cl:t
           ;; blackholed: by this thread (a loop), or by another one, or
           ;; (before parallel evaluation began) by the main thread
           (cl:let ((d (cl:cdr th)))
             (cl:when (cl:and (claim? d) (cl:eq (claim-owner d) yale-host:*current-thread*))
               (haskell-loop-error))
             (cl:incf spins)
             (cl:if (cl:< spins 1000)
                    (yale-host:thread-yield)
                    (await-thunk th)))))))))

;;; Threads that wait for each other's thunks (let a = .. b; b = .. a, a
;;; evaluated by one thread and b by another) would wait for ever.  A thread
;;; that has waited for a while says for which thunk, and looks whether the
;;; owner of that one waits, through others perhaps, for one of its own:
;;; the <<loop>> that a single thread would have found.  Its thunks are then
;;; put back (restore-blackholes), so the other thread goes on, and finds
;;; the loop itself.

(yale-host:defglobal **thunk-waits** '())    ; ((thread . thunk) ...)
(yale-host:defglobal **thunk-waits-lock** (yale-host:make-mutex :name "thunk waits"))

(cl:defun await-thunk (th)
  "Sleep until TH, blackholed by another thread, is no longer."
  (cl:let ((entry (cl:cons yale-host:*current-thread* th)))
    (cl:unwind-protect
         (cl:progn
           (yale-host:with-mutex (**thunk-waits-lock**)
             (cl:push entry **thunk-waits**))
           (cl:loop :for sleeps :from 0
                    :while (cl:eq (cl:car th) '|%thunk-blackhole%|)
                    :do (cl:when (cl:and (cl:zerop (cl:mod sleeps 64))
                                         ;; twice: a thunk seen owned could
                                         ;; have been finished before its
                                         ;; owner began to wait
                                         (waits-for-itself? th)
                                         (waits-for-itself? th))
                          (haskell-loop-error))
                        (cl:sleep 0.0002)))
      (yale-host:with-mutex (**thunk-waits-lock**)
        (cl:setf **thunk-waits** (cl:delete entry **thunk-waits** :test #'cl:eq))))))

(cl:defun waits-for-itself? (th)
  "Whether TH's owner waits, directly or not, for a thunk of this thread's."
  (yale-host:with-mutex (**thunk-waits-lock**)
    (cl:loop :repeat (cl:length **thunk-waits**)
             :do (cl:let* ((d     (cl:cdr th))
                           (owner (cl:and (cl:eq (cl:car th) '|%thunk-blackhole%|)
                                          (claim? d)
                                          (claim-owner d))))
                   (cl:cond ((cl:null owner) (cl:return cl:nil))
                            ((cl:eq owner yale-host:*current-thread*) (cl:return cl:t))
                            (cl:t
                             (cl:let ((next (cl:assoc owner **thunk-waits**
                                                      :test #'cl:eq)))
                               (cl:if next
                                      (cl:setf th (cl:cdr next))
                                      (cl:return cl:nil)))))))))

;;; TH is this thread's since a moment ago: *settling* is true, until the
;;; claim is written down (runtime-utils.mumble), and again from when the
;;; thunk leaves the trail until its value is there.
(cl:defun evaluate-claimed-thunk (th)
  (cl:let ((code (cl:cdr th))
           (old *blackhole-trail*))
    (cl:setf (cl:cdr th) (make-claim yale-host:*current-thread* code))
    (cl:when *track-blackholes*
      (cl:setf *blackhole-trail* (cl:cons th old)))
    (settled)
    (cl:let ((result (cl:funcall (cl:the cl:function code))))
      (cl:setf *settling* cl:t)
      (cl:setf *blackhole-trail* old)
      ;; publish: the result's own fields, then the result, then the
      ;; marker, each visible before the next (arm64 reorders stores)
      (yale-host:barrier (:write))
      (cl:setf (cl:cdr th) result)
      (yale-host:barrier (:write))
      (cl:setf (cl:car th) '|%thunk-evaluated%|)
      (settled)
      result)))

;;; ------------------------------------------------------------------
;;; Sparks

(cl:defun run-spark (th)
  (yale-host:atomic-decf (cl:car **pending-sparks**))
  ;; a spark already evaluated, or being evaluated, fizzles
  (cl:when (cl:eq (cl:car th) '|%thunk-unevaluated%|)
    (cl:let ((*track-blackholes* cl:t)
             (*blackhole-trail* '())
             (*settling* cl:nil)
             (*missed-exception* cl:nil)
             ;; no Haskell thread of its own: its handlers' masking is not
             ;; the main thread's
             (*current-hthread* (make-hthread 0 yale-host:*current-thread*))
             ;; a Haskell error signals a condition (caught below)
             ;; instead of aborting the program
             (*catch-runtime-errors* cl:t))
      (cl:handler-case (force th)
        (cl:serious-condition ()
          (restore-blackholes '()))))))

;;; primPar :: a -> b -> b   (lazy in both: X is sparked, then Y evaluated)
(cl:defun prim.par (x y)
  (spark x)
  (force y))

(cl:defun spark (x)
  (cl:when (cl:and (cl:consp x)
                   (cl:eq (cl:car x) '|%thunk-unevaluated%|)
                   (cl:not (cl:eql *capabilities* 1))
                   (ensure-spark-pool)
                   (cl:< (cl:car **pending-sparks**) *max-sparks*))
    (yale-host:atomic-incf (cl:car **pending-sparks**))
    (cl:let ((lparallel:*task-priority* :low))
      (lparallel:future (run-spark x)))))

;;; primNumCapabilities :: IO Int
(cl:defun prim.num-capabilities ()
  (cl:if (cl:eql *capabilities* 0) (capabilities) *capabilities*))

