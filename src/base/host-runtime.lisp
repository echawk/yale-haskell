;;; host-runtime.lisp -- what the parallel, primop and concurrent runtimes
;;; (parallel-runtime.lisp, primops-runtime.lisp) need of the host Lisp
;;; beyond Common Lisp: raw memory, compare-and-swap, memory barriers,
;;; finalizers and mutexes.  Plain CL.
;;;
;;; The package YALE-HOST exports SBCL's own names for them.  On SBCL they
;;; are SBCL's symbols, so code written with yale-host: compiles exactly as
;;; code written with sb-sys: or sb-ext: does.  Elsewhere the same names
;;; are defined here over CFFI, Bordeaux Threads and trivial-garbage, with
;;; the host's own operation where it has one (ECL's compare-and-swap).

(cl:in-package "CL-USER")

#+sbcl
(cl:macrolet ((define-host-package (cl:&rest imports)
                `(cl:defpackage "YALE-HOST"
                   (:use)
                   ,@(cl:loop for (package . names) in imports
                              collect `(:import-from ,package ,@names))
                   (:export "ALLOCATE" "RELEASE"
                            ,@(cl:loop for (nil . names) in imports append names)))))
  (define-host-package
    ("SB-SYS" "SAP+" "SAP-" "SAP=" "SAP<" "SAP>" "SAP-INT" "INT-SAP"
              "SAP-REF-8" "SAP-REF-16" "SAP-REF-32" "SAP-REF-64"
              "SIGNED-SAP-REF-8" "SIGNED-SAP-REF-16" "SIGNED-SAP-REF-32"
              "SIGNED-SAP-REF-64" "SAP-REF-SINGLE" "SAP-REF-DOUBLE" "SAP-REF-SAP")
    ("SB-EXT" "DEFGLOBAL" "COMPARE-AND-SWAP" "ATOMIC-INCF" "ATOMIC-DECF"
              "FINALIZE" "CANCEL-FINALIZATION")
    ("SB-THREAD" "MAKE-MUTEX" "WITH-MUTEX" "BARRIER" "THREAD-YIELD" "*CURRENT-THREAD*")
    ("SB-KERNEL" "%SHRINK-VECTOR")))

#-sbcl
(cl:defpackage "YALE-HOST"
  (:use "COMMON-LISP")
  (:export "ALLOCATE" "RELEASE"
           "SAP+" "SAP-" "SAP=" "SAP<" "SAP>" "SAP-INT" "INT-SAP"
           "SAP-REF-8" "SAP-REF-16" "SAP-REF-32" "SAP-REF-64"
           "SIGNED-SAP-REF-8" "SIGNED-SAP-REF-16" "SIGNED-SAP-REF-32"
           "SIGNED-SAP-REF-64" "SAP-REF-SINGLE" "SAP-REF-DOUBLE" "SAP-REF-SAP"
           "DEFGLOBAL" "COMPARE-AND-SWAP" "ATOMIC-INCF" "ATOMIC-DECF"
           "FINALIZE" "CANCEL-FINALIZATION"
           "MAKE-MUTEX" "WITH-MUTEX" "BARRIER" "THREAD-YIELD" "*CURRENT-THREAD*"
           "%SHRINK-VECTOR"))

;;; (allocate n) is N bytes from malloc and (release sap) frees them.
#+sbcl
(cl:progn
  (cl:defun yale-host:allocate (n)
    (sb-alien:alien-sap (sb-alien:make-alien (sb-alien:unsigned 8) n)))
  (cl:defun yale-host:release (sap)
    (sb-alien:free-alien (sb-alien:sap-alien sap (cl:* (sb-alien:unsigned 8))))))

#-sbcl
(cl:in-package "YALE-HOST")

;;; ------------------------------------------------------------------
;;; Memory (CFFI's pointers, as src/ffi/ffi-runtime.lisp's Ptrs are)

#-sbcl
(progn
  (defun allocate (n) (cffi:foreign-alloc :uint8 :count n))
  (defun release (sap) (cffi:foreign-free sap))
  (defun sap+ (sap n) (cffi:inc-pointer sap n))
  (defun sap-int (sap) (cffi:pointer-address sap))
  (defun int-sap (n) (cffi:make-pointer n))
  (defun sap- (a b) (- (sap-int a) (sap-int b)))
  (defun sap= (a b) (cffi:pointer-eq a b))
  (defun sap< (a b) (< (sap-int a) (sap-int b)))
  (defun sap> (a b) (> (sap-int a) (sap-int b)))
  (macrolet ((define-refs (&rest refs)
               `(progn
                  ,@(loop for (name type) in refs
                          collect `(defmacro ,name (sap offset)
                                     `(cffi:mem-ref ,sap ,',type ,offset))))))
    (define-refs
      (sap-ref-8 :uint8) (sap-ref-16 :uint16) (sap-ref-32 :uint32) (sap-ref-64 :uint64)
      (signed-sap-ref-8 :int8) (signed-sap-ref-16 :int16)
      (signed-sap-ref-32 :int32) (signed-sap-ref-64 :int64)
      (sap-ref-single :float) (sap-ref-double :double) (sap-ref-sap :pointer)))
  (defun finalize (object function &key dont-save)
    (declare (ignore dont-save))
    (trivial-garbage:finalize object function))
  (defun cancel-finalization (object)
    (trivial-garbage:cancel-finalization object)))

;;; ------------------------------------------------------------------
;;; Threads

#-sbcl
(progn
  (defmacro defglobal (name value) `(defvar ,name ,value))
  (defun make-mutex (&key name) (bt2:make-lock :name name))
  (defmacro with-mutex ((lock) &body body)
    `(bt2:with-lock-held (,lock) ,@body))
  (defun thread-yield () (bt2:thread-yield))
  ;; Bordeaux Threads looks its own thread object up in a locked table
  #+ecl (define-symbol-macro *current-thread* mp:*current-process*)
  #-ecl (define-symbol-macro *current-thread* (bt2:current-thread))
  (defvar *atomic-lock* (make-mutex :name "atomic operations")))

;;; (compare-and-swap place old new) answers the value there before.
;;; Without the host's own, one lock serves every place; that is enough
;;; since only claims of a place race, never a claim with a plain store.
#+ecl
(defmacro compare-and-swap (place old new)
  `(mp:compare-and-swap ,place ,old ,new))
#-(or sbcl ecl)
(defmacro compare-and-swap (place old new)
  (let ((o (gensym)) (n (gensym)) (cur (gensym)))
    `(let ((,o ,old) (,n ,new))
       (with-mutex (*atomic-lock*)
         (let ((,cur ,place))
           (when (eq ,cur ,o) (setf ,place ,n))
           ,cur)))))

#-sbcl
(progn
  (defmacro atomic-incf (place) `(with-mutex (*atomic-lock*) (incf ,place)))
  (defmacro atomic-decf (place) `(with-mutex (*atomic-lock*) (decf ,place))))

;;; A full barrier for every kind.
#+ecl
(defmacro barrier (kind)
  (declare (ignore kind))
  `(ffi:c-inline () () :void "__sync_synchronize()" :one-liner t))
#-(or sbcl ecl)
(defmacro barrier (kind)
  (declare (ignore kind))
  ;; taking and releasing a lock orders the memory operations around it
  `(with-mutex (*atomic-lock*) nil))

;;; Shorten a simple vector in place.
#+ecl
(defun %shrink-vector (v n)
  (ffi:c-inline (v n) (:object :fixnum) :void
                "(#0)->vector.dim = (#0)->vector.fillp = (#1);" :one-liner nil)
  v)
#-(or sbcl ecl)
(defun %shrink-vector (v n)
  (if (= n (length v))
      v
      (error "This Lisp cannot shorten an array in place (shrinkSmallMutableArray#).")))
