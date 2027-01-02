;;;; jobs.lisp -- compiling units in several processes (yale-haskell -j N)
;;;;
;;;; Most of a compile's time is the Lisp compiler's, and a Lisp compiles
;;;; one thing at a time: so each job is a process.  Before the compiler
;;;; loads a program's units, build-in-processes
;;;;
;;;; 1. asks which of them are stale, and which of those each one imports
;;;;    (src/compiler/csys/build-plan.mumble);
;;;; 2. writes that to a directory of its own, the plan, and starts N more
;;;;    processes with its own arguments and the plan in $YALE_HASKELL_PLAN;
;;;; 3. waits for them, and shows what they had to say, in the plan's order.
;;;;
;;;; A process with a plan (work-on-plan) takes one unit after another, the
;;;; one that most work waits for first, compiles it, which puts it in the
;;;; unit cache, and ends when none is left.  What they agree on is in the
;;;; plan's directory:
;;;;
;;;;   plan     the units, as a list
;;;;   N.taken  some process has unit N (made by exclusive create)
;;;;   N.out    what the compiler wrote while it compiled unit N, if anything
;;;;   N.done   unit N is in the cache
;;;;   stop     a unit had an error: take no more
;;;;   owner    the process id of the one that made the plan: when that is
;;;;            gone (^C), the others stop too, and remove the plan
;;;;
;;;; Nothing depends on a process doing its work.  The units are checked and
;;;; loaded afterwards as without -j, and one that is missing is compiled
;;;; then: also one with an error, which is how the error is reported.

(in-package :yale-haskell-cli)

(defvar *arguments* '()
  "The command line, for the processes that work on a plan.")

(defvar *most-jobs* nil
  "How many processes may compile; nil: one per processor, and at most
*default-most-jobs*, as each takes a few hundred megabytes.")

(defparameter *default-most-jobs* 4)

(defconstant +poll-seconds+ 0.01)

(defun set-up-jobs (option)
  "The number of processes, from -j's OPTION or $YALE_HASKELL_JOBS."
  (let* ((text (or option (nonempty-environment "YALE_HASKELL_JOBS")))
         (jobs (and text (ignore-errors (parse-integer text))))
         (plan (nonempty-environment "YALE_HASKELL_PLAN")))
    (unless (or (null text) (and jobs (<= 0 jobs)))
      (format *error-output* "yale-haskell: the number of jobs is a whole number, not ~a~%" text)
      (uiop:quit 1))
    (setf *most-jobs* (if (eql jobs 0) (processors) jobs))
    (mumble-set "*PARALLEL-BUILD*"
                (cond (plan
                       (lambda (unit flags)
                         (declare (ignore unit))
                         (work-on-plan (uiop:ensure-directory-pathname plan) flags)))
                      ((not (eql *most-jobs* 1))
                       (lambda (unit flags)
                         (declare (ignore flags))
                         (build-in-processes unit)))))))

(defun nonempty-environment (name)
  (let ((value (uiop:getenv name)))
    (and value (string/= value "") value)))

(defun processors ()
  (flet ((ask (command)
           (ignore-errors
            (parse-integer (uiop:run-program command :output :string) :junk-allowed t))))
    (or (ask '("nproc")) (ask '("sysctl" "-n" "hw.ncpu")) 1)))

;;;; The plan

;;; (name cost . names of imports), imports first, as build-plan.mumble
;;; gives it.

(defstruct job
  name
  cost
  imports                               ; jobs
  (path 0)                              ; the cost from here to the program
  number                                ; its place in the plan
  (state :waiting))                     ; or :taken, :done

(defun make-jobs (units)
  (let ((table (make-hash-table :test 'equal)))
    (loop for (name cost . imports) in units
          for number from 0
          collect (setf (gethash name table)
                        (make-job :name name :cost cost :number number
                                  :imports (loop for i in imports
                                                 collect (gethash i table)))))))

(defun measure-paths (jobs)
  "Sets each job's path, and returns the longest."
  (dolist (job (reverse jobs))
    (incf (job-path job) (job-cost job))
    (dolist (i (job-imports job))
      (setf (job-path i) (max (job-path i) (job-path job)))))
  (reduce #'max jobs :key #'job-path :initial-value 0))

(defun useful-processes (jobs)
  "How many processes JOBS can keep busy, going by the longest chain."
  (let ((longest (measure-paths jobs)))
    ;; (two units for each process, or starting it is not worth it)
    (if (< (length jobs) 4)
        1
        (min (or *most-jobs* (min (processors) *default-most-jobs*))
             (floor (length jobs) 2)
             (ceiling (reduce #'+ jobs :key #'job-cost) longest)))))

(defun plan-file (plan name)
  (merge-pathnames name plan))

(defun job-file (plan job type)
  (plan-file plan (format nil "~d.~a" (job-number job) type)))

(defun touch (file)
  "Makes FILE; false if it was there."
  (let ((s (open file :direction :output :if-exists nil :if-does-not-exist :create)))
    (when s
      (close s)
      t)))

(defun write-plan (plan units)
  (with-open-file (s (plan-file plan "plan") :direction :output
                                             :external-format :utf-8)
    (with-standard-io-syntax
      (prin1 units s)))
  (with-open-file (s (plan-file plan "owner") :direction :output)
    (format s "~d~%" (mumble-call "HOST-PID"))))

(defun read-plan (plan)
  (with-open-file (s (plan-file plan "plan") :external-format :utf-8)
    (with-standard-io-syntax
      (let ((*read-eval* nil))
        (read s)))))

;;;; The process that compiles the program

(defun build-in-processes (unit)
  (let* ((units (mumble-call "PLAN-STALE-UNITS" unit))
         (jobs (make-jobs units))
         (count (useful-processes jobs)))
    (when (< 1 count)
      (let ((plan (mumble-call "NEW-TEMPORARY-DIRECTORY" "jobs"))
            (processes '()))
        (unwind-protect
             (progn
               (write-plan plan units)
               (setf processes (start-processes plan count))
               (wait-for-processes plan processes)
               (show-output plan jobs))
          (mapc #'end-process processes)
          (uiop:delete-directory-tree plan :validate t :if-does-not-exist :ignore))
        (mumble-call "FORGET-UNIT-DATES")))))

(defun start-processes (plan count)
  (let ((program (format nil "~a/../yale-haskell"
                         (string-right-trim "/" (uiop:getenv "PRELUDEBIN")))))
    (setf (uiop:getenv "YALE_HASKELL_PLAN") (uiop:native-namestring plan))
    (unwind-protect
         (loop repeat count
               collect (uiop:launch-program (cons program *arguments*)))
      (setf (uiop:getenv "YALE_HASKELL_PLAN") ""))))

(defun wait-for-processes (plan processes)
  (loop while (some #'uiop:process-alive-p processes)
        do (sleep +poll-seconds+)
           ;; one that died may have left a unit that others wait for
           (when (some (lambda (p)
                         (and (not (uiop:process-alive-p p))
                              (not (eql 0 (uiop:wait-process p)))))
                       processes)
             (touch (plan-file plan "stop")))))

(defun end-process (process)
  (when (uiop:process-alive-p process)
    (uiop:terminate-process process))
  (uiop:wait-process process))

(defun show-output (plan jobs)
  (dolist (job jobs)
    (let ((file (job-file plan job "out")))
      (when (and (probe-file file) (probe-file (job-file plan job "done")))
        (write-string (uiop:read-file-string file :external-format :utf-8) *error-output*)))))

;;;; A process that works on a plan

(defun work-on-plan (plan flags)
  (let* ((owner (plan-file plan "owner"))
         (jobs (make-jobs (read-plan plan)))
         (by-path (progn (measure-paths jobs)
                         (sort (copy-list jobs) #'> :key #'job-path))))
    (loop
      (unless (mumble-call "UNIT-LOCK-WRITER-ALIVE?" owner)
        (ignore-errors (uiop:delete-directory-tree plan :validate t))
        (mumble-call "EXIT" 0))
      (let ((job (next-job plan by-path)))
        (cond ((null job)
               (mumble-call "EXIT" 0))
              ((eq job :none-ready)
               (sleep +poll-seconds+))
              ((compile-job plan job flags)
               (setf (job-state job) :done)
               (touch (job-file plan job "done")))
              (t
               (touch (plan-file plan "stop"))
               (mumble-call "EXIT" 0)))))))

(defun next-job (plan jobs)
  "A job taken from JOBS, :none-ready, or nil when none is left."
  (let ((left nil))
    (flet ((done-p (job)
             (or (eq (job-state job) :done)
                 (when (probe-file (job-file plan job "done"))
                   (setf (job-state job) :done)))))
      ;; (the plan is removed when the process that made it ends)
      (unless (or (probe-file (plan-file plan "stop"))
                  (not (probe-file (plan-file plan "plan"))))
        (dolist (job jobs)
          (when (eq (job-state job) :waiting)
            (cond ((not (every #'done-p (job-imports job)))
                   (setf left :none-ready))
                  ((touch (job-file plan job "taken"))
                   (setf (job-state job) :taken)
                   (return-from next-job job))
                  (t (setf (job-state job) :taken)))))
        left))))

(defun compile-job (plan job flags)
  "Compiles JOB's unit, and keeps what the compiler writes; true if it has no error."
  (let* ((done nil)
         (output (with-output-to-string (s)
                   (let ((*standard-output* s)
                         (*error-output* s))
                     (progv (list (find-symbol "*ERROR-OUTPUT-PORT*" "MUMBLE-USER")) (list s)
                       (handler-case
                           (setf done (mumble-call "BUILD-PLANNED-UNIT" (job-name job) flags))
                         ;; (the process that made the plan meets it again)
                         ((or error storage-condition) ())))))))
    (when (and done (string/= output ""))
      (with-open-file (s (job-file plan job "out") :direction :output :external-format :utf-8)
        (write-string output s)))
    done))
