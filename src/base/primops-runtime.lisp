;;; primops-runtime.lisp -- GHC's primitive operations on arrays, byte
;;; arrays, addresses and mutable variables (lib/haskell98/GHC/PrimOps.hi),
;;; for packages written against GHC.Exts (primitive, vector, ...).  Plain
;;; CL in the MUMBLE-USER package, over host-runtime.lisp's memory and
;;; atomic operations, loaded with the base runtime.
;;;
;;; A State# token is threaded as GHC threads it: every operation that
;;; reads or changes state takes the token, strictly, and returns it (or a
;;; pair (# token, value #), an ordinary tuple: lexer.mumble), so that the
;;; operations happen in the order the tokens are passed.  The token itself
;;; is any value (0).
;;;
;;; Representations:
;;;   Array# a, MutableArray# s a, SmallArray#, SmallMutableArray#
;;;                       simple vectors of boxed values (freezing in place
;;;                       is the identity);
;;;   ByteArray#, MutableByteArray# s
;;;                       a PRIM-BYTES struct: memory outside the Lisp
;;;                       heap (cut-memory's for a small array, and
;;;                       otherwise malloc's, freed by a finalizer), so that
;;;                       it never moves and its contents have a stable
;;;                       Addr#;
;;;   Addr#               a system-area pointer (as Ptr is, Foreign.Ptr);
;;;                       a literal "..."# is copied to memory once;
;;;   MutVar# s a         a one-element vector, as Data.IORef's cells;
;;;   MVar# s a           a one-element vector, *empty-mvar* when empty
;;;                       (Control.Concurrent.MVar's: concurrent-runtime.lisp);
;;;   StablePtr# a        an index into a table of objects.
;;; Indexes are in elements of the access's size, as GHC's.  A Char is
;;; its code, as everywhere in the runtime.  Multi-byte
;;; values are in the machine's order (little-endian).

(cl:in-package "MUMBLE-USER")

(cl:defconstant +state-token+ 0)

(cl:defmacro with-state ((s) cl:&body body)
  "Evaluate BODY after S (the incoming token, already evaluated: the
operations are strict in it) and return the token."
  `(cl:progn ,s ,@body +state-token+))

(cl:defmacro state-and (s value)
  `(cl:progn ,s (make-tuple +state-token+ ,value)))

(cl:defmacro state3 (s a b)
  "(# token, A, B #)"
  `(cl:progn ,s (make-tuple +state-token+ ,a ,b)))

;;; ------------------------------------------------------------------
;;; Byte arrays

;;; An access outside a byte array reads or writes the C heap, as GHC's
;;; does.  A safe build (make SAFE=1, compiler-driver.mumble's
;;; safety-level) checks each one: (bytes-sap b off n) is the address of B,
;;; of which the N bytes at OFF are to be used.
(cl:defmacro bytes-sap (b off n)
  (cl:if (cl:eql (safety-level) 0)
         `(prim-bytes-sap ,b)
         `(checked-bytes-sap ,b ,off ,n)))

(cl:defstruct (prim-bytes (:constructor %make-prim-bytes (sap size cl:&optional block)))
  sap size
  block)	; cut-memory's, for a small array, or NIL

(cl:defun checked-bytes-sap (b off n)
  (cl:when (cl:and (cl:plusp n)
                   (cl:not (cl:<= 0 off (cl:- (prim-bytes-size b) n))))
    (cl:error "bytes ~D to ~D of a byte array of ~D bytes"
              off (cl:+ off n -1) (prim-bytes-size b)))
  (prim-bytes-sap b))

(cl:defun make-pinned-bytes (n)
  (cl:let* ((sap (yale-host:allocate (cl:max n 1)))
            (b (%make-prim-bytes sap n)))
    (yale-host:finalize b (cl:lambda () (yale-host:release sap)) :dont-save cl:t)
    b))

(cl:defun make-bytes (n)
  (cl:if (cl:<= 0 n +small-memory+)
         (cl:multiple-value-bind (sap block) (cut-memory n)
           (%make-prim-bytes sap n block))
         (make-pinned-bytes n)))

(cl:defun prim.new-byte-array# (n s) (state-and s (make-bytes n)))
(cl:defun prim.new-pinned-byte-array# (n s) (state-and s (make-pinned-bytes n)))
(cl:defun prim.new-aligned-pinned-byte-array# (n align s)
  (cl:declare (cl:ignore align))
  (state-and s (make-pinned-bytes n)))

;;; Its address may outlive the array (a ForeignPtr made from it keeps
;;; nothing alive, GHC.ForeignPtr): an array whose contents are taken is
;;; never freed, nor the block that a small one is cut from.  (Only a pinned
;;; array has an address in GHC, and a small one isn't: isByteArrayPinned#.)
(cl:defvar *kept-blocks* '())
(cl:defun keep-bytes (b)
  (cl:let ((block (prim-bytes-block b)))
    (cl:if block
           (cl:pushnew block *kept-blocks* :test #'cl:eq)
           (yale-host:cancel-finalization b)))
  (prim-bytes-sap b))
(cl:defun prim.byte-array-contents# (b) (keep-bytes b))
(cl:defun prim.mutable-byte-array-contents# (b) (keep-bytes b))
;;; A ShortByteString's bytes as a byte array, and back
;;; (Data.ByteString.Short's SBS).
(cl:defun prim.text-to-byte-array (text)
  (cl:let ((b (make-bytes (prim.text-length text))))
    (prim.bytes-to-memory text (prim-bytes-sap b))
    b))
(cl:defun prim.byte-array-to-text (b)
  (prim.bytes-at (prim-bytes-sap b) (prim-bytes-size b)))

(cl:defun prim.sizeof-byte-array# (b) (prim-bytes-size b))
(cl:defun prim.sizeof-mutable-byte-array# (b) (prim-bytes-size b))
(cl:defun prim.get-sizeof-mutable-byte-array# (b s) (state-and s (prim-bytes-size b)))
(cl:defun prim.unsafe-freeze-byte-array# (b s) (state-and s b))
(cl:defun prim.unsafe-thaw-byte-array# (b s) (state-and s b))
(cl:defun prim.is-pinned# (b) (cl:if (prim-bytes-block b) 0 1))
(cl:defun prim.same-byte-array# (a b) (cl:if (cl:eq a b) 1 0))

(cl:defun prim.shrink-mutable-byte-array# (b n s)
  (with-state (s) (cl:setf (prim-bytes-size b) n)))

(cl:defun prim.resize-mutable-byte-array# (b n s)
  (cl:if (cl:<= n (prim-bytes-size b))
         (cl:progn (cl:setf (prim-bytes-size b) n) (state-and s b))
         (cl:let ((new (make-bytes n)))
           (copy-memory (prim-bytes-sap b) 0 (prim-bytes-sap new) 0 (prim-bytes-size b))
           (state-and s new))))

(cl:defun copy-memory (from from-off to to-off n)
  "Copy N bytes (overlapping allowed)."
  (cl:when (cl:plusp n)
    (cl:let ((src (yale-host:sap+ from from-off))
             (dst (yale-host:sap+ to to-off)))
      (cl:if (cl:and (yale-host:sap> dst src) (yale-host:sap< dst (yale-host:sap+ src n)))
             (cl:loop for i from (cl:1- n) downto 0
                      do (cl:setf (yale-host:sap-ref-8 dst i) (yale-host:sap-ref-8 src i)))
             (cl:loop for i below n
                      do (cl:setf (yale-host:sap-ref-8 dst i) (yale-host:sap-ref-8 src i)))))))

(cl:defun prim.copy-byte-array# (src so dst do n s)
  (with-state (s) (copy-memory (bytes-sap src so n) so (bytes-sap dst do n) do n)))
(cl:defun prim.copy-mutable-byte-array# (src so dst do n s)
  (with-state (s) (copy-memory (bytes-sap src so n) so (bytes-sap dst do n) do n)))
(cl:defun prim.copy-byte-array-to-addr# (src so dst n s)
  (with-state (s) (copy-memory (bytes-sap src so n) so dst 0 n)))
(cl:defun prim.copy-mutable-byte-array-to-addr# (src so dst n s)
  (with-state (s) (copy-memory (bytes-sap src so n) so dst 0 n)))
(cl:defun prim.copy-addr-to-byte-array# (src dst do n s)
  (with-state (s) (copy-memory src 0 (bytes-sap dst do n) do n)))

(cl:defun prim.set-byte-array# (b off n byte s)
  (with-state (s)
    (cl:let ((sap (bytes-sap b off n)))
      (cl:loop for i from off below (cl:+ off n)
               do (cl:setf (yale-host:sap-ref-8 sap i) (cl:logand byte 255))))))

(cl:defun prim.compare-byte-arrays# (a ao b bo n)
  (cl:let ((sa (bytes-sap a ao n)) (sb (bytes-sap b bo n)))
    (cl:loop for i below n
             do (cl:let ((x (yale-host:sap-ref-8 sa (cl:+ ao i)))
                         (y (yale-host:sap-ref-8 sb (cl:+ bo i))))
                  (cl:cond ((cl:< x y) (cl:return -1))
                           ((cl:> x y) (cl:return 1))))
             finally (cl:return 0))))

;;; Typed access: FAMILY is the name in the primop (Int, Word8, ...); REF
;;; reads at a byte offset; SIZE is the element size; TO converts the
;;; stored value to Haskell's, FROM back.
(cl:defmacro define-typed-access (family ref size to from)
  (cl:flet ((name (fmt) (cl:intern (cl:format cl:nil fmt family) "MUMBLE-USER")))
    (cl:let ((get `(cl:lambda (sap off) (,to (,ref sap (cl:* off ,size)))))
             (put `(cl:lambda (sap off x) (cl:setf (,ref sap (cl:* off ,size)) (,from x)))))
      `(cl:progn
         (cl:defun ,(name "PRIM.INDEX-~a-ARRAY#") (b i) (cl:funcall ,get (bytes-sap b (cl:* i ,size) ,size) i))
         (cl:defun ,(name "PRIM.READ-~a-ARRAY#") (b i s)
           (state-and s (cl:funcall ,get (bytes-sap b (cl:* i ,size) ,size) i)))
         (cl:defun ,(name "PRIM.WRITE-~a-ARRAY#") (b i x s)
           (with-state (s) (cl:funcall ,put (bytes-sap b (cl:* i ,size) ,size) i x)))
         (cl:defun ,(name "PRIM.INDEX-~a-OFF-ADDR#") (a i) (cl:funcall ,get a i))
         (cl:defun ,(name "PRIM.READ-~a-OFF-ADDR#") (a i s) (state-and s (cl:funcall ,get a i)))
         (cl:defun ,(name "PRIM.WRITE-~a-OFF-ADDR#") (a i x s)
           (with-state (s) (cl:funcall ,put a i x)))
         (cl:defun ,(name "PRIM.SET-~a-ARRAY#") (b off n x s)
           (with-state (s)
             (cl:loop for i from off below (cl:+ off n)
                      do (cl:funcall ,put (bytes-sap b (cl:* i ,size) ,size) i x))))
         (cl:defun ,(name "PRIM.SET-~a-OFF-ADDR#") (a off n x s)
           (with-state (s)
             (cl:loop for i from off below (cl:+ off n)
                      do (cl:funcall ,put a i x))))))))

(cl:defun identity1 (x) x)

(define-typed-access "CHAR" yale-host:sap-ref-8 1 identity1 identity1)
(define-typed-access "WIDE-CHAR" yale-host:sap-ref-32 4 identity1 identity1)
(define-typed-access "INT" yale-host:signed-sap-ref-64 8 identity1 identity1)
(define-typed-access "WORD" yale-host:sap-ref-64 8 identity1 identity1)
(define-typed-access "INT8" yale-host:signed-sap-ref-8 1 identity1 identity1)
(define-typed-access "INT16" yale-host:signed-sap-ref-16 2 identity1 identity1)
(define-typed-access "INT32" yale-host:signed-sap-ref-32 4 identity1 identity1)
(define-typed-access "INT64" yale-host:signed-sap-ref-64 8 identity1 identity1)
(define-typed-access "WORD8" yale-host:sap-ref-8 1 identity1 identity1)
(define-typed-access "WORD16" yale-host:sap-ref-16 2 identity1 identity1)
(define-typed-access "WORD32" yale-host:sap-ref-32 4 identity1 identity1)
(define-typed-access "WORD64" yale-host:sap-ref-64 8 identity1 identity1)
(define-typed-access "FLOAT" yale-host:sap-ref-single 4 identity1 identity1)
(define-typed-access "DOUBLE" yale-host:sap-ref-double 8 identity1 identity1)
(define-typed-access "ADDR" yale-host:sap-ref-sap 8 identity1 identity1)
(define-typed-access "STABLE-PTR" yale-host:sap-ref-64 8 identity1 identity1)

;;; The same at an unaligned byte offset: indexWord8ArrayAsInt16# and so on.
(cl:defmacro define-unaligned-access (family ref size)
  (cl:flet ((name (fmt) (cl:intern (cl:format cl:nil fmt family) "MUMBLE-USER")))
    `(cl:progn
       (cl:defun ,(name "PRIM.INDEX-WORD8-ARRAY-AS-~a#") (b i) (,ref (bytes-sap b i ,size) i))
       (cl:defun ,(name "PRIM.READ-WORD8-ARRAY-AS-~a#") (b i s)
         (state-and s (,ref (bytes-sap b i ,size) i)))
       (cl:defun ,(name "PRIM.WRITE-WORD8-ARRAY-AS-~a#") (b i x s)
         (with-state (s) (cl:setf (,ref (bytes-sap b i ,size) i) x)))
       (cl:defun ,(name "PRIM.INDEX-WORD8-OFF-ADDR-AS-~a#") (a i) (,ref a i))
       (cl:defun ,(name "PRIM.READ-WORD8-OFF-ADDR-AS-~a#") (a i s) (state-and s (,ref a i)))
       (cl:defun ,(name "PRIM.WRITE-WORD8-OFF-ADDR-AS-~a#") (a i x s)
         (with-state (s) (cl:setf (,ref a i) x))))))

(define-unaligned-access "CHAR" yale-host:sap-ref-8 1)
(define-unaligned-access "WIDE-CHAR" yale-host:sap-ref-32 4)
(define-unaligned-access "INT" yale-host:signed-sap-ref-64 8)
(define-unaligned-access "WORD" yale-host:sap-ref-64 8)
(define-unaligned-access "INT16" yale-host:signed-sap-ref-16 2)
(define-unaligned-access "INT32" yale-host:signed-sap-ref-32 4)
(define-unaligned-access "INT64" yale-host:signed-sap-ref-64 8)
(define-unaligned-access "WORD16" yale-host:sap-ref-16 2)
(define-unaligned-access "WORD32" yale-host:sap-ref-32 4)
(define-unaligned-access "WORD64" yale-host:sap-ref-64 8)
(define-unaligned-access "FLOAT" yale-host:sap-ref-single 4)
(define-unaligned-access "DOUBLE" yale-host:sap-ref-double 8)
(define-unaligned-access "ADDR" yale-host:sap-ref-sap 8)
(define-unaligned-access "STABLE-PTR" yale-host:sap-ref-64 8)

;;; Atomic operations on Int arrays: under one lock (Control.Concurrent's
;;; threads, src/base/concurrent-runtime.lisp).
(yale-host:defglobal **int-array-lock** (yale-host:make-mutex :name "atomic Int arrays"))
(cl:defun prim.cas-int-array# (b i old new s)
  (cl:let ((cur (yale-host:with-mutex (**int-array-lock**)
                  (cl:let* ((sap (bytes-sap b (cl:* i 8) 8)) (cur (yale-host:signed-sap-ref-64 sap (cl:* i 8))))
                    (cl:when (cl:= cur old) (cl:setf (yale-host:signed-sap-ref-64 sap (cl:* i 8)) new))
                    cur))))
    (state-and s cur)))
(cl:defmacro define-fetch-op (name op)
  `(cl:defun ,name (b i x s)
     (cl:let ((cur (yale-host:with-mutex (**int-array-lock**)
                     (cl:let* ((sap (bytes-sap b (cl:* i 8) 8)) (cur (yale-host:signed-sap-ref-64 sap (cl:* i 8))))
                       (cl:setf (yale-host:signed-sap-ref-64 sap (cl:* i 8))
                                (wrap-int64 (,op cur x)))
                       cur))))
       (state-and s cur))))
(cl:defun wrap-int64 (n)
  (cl:let ((m (cl:ldb (cl:byte 64 0) n)))
    (cl:if (cl:logbitp 63 m) (cl:- m (cl:expt 2 64)) m)))
(cl:defun lognand2 (a b) (cl:lognot (cl:logand a b)))
(define-fetch-op prim.fetch-add-int-array# cl:+)
(define-fetch-op prim.fetch-sub-int-array# cl:-)
(define-fetch-op prim.fetch-and-int-array# cl:logand)
(define-fetch-op prim.fetch-or-int-array# cl:logior)
(define-fetch-op prim.fetch-xor-int-array# cl:logxor)
(define-fetch-op prim.fetch-nand-int-array# lognand2)
(cl:defun prim.atomic-read-int-array# (b i s)
  (state-and s (yale-host:signed-sap-ref-64 (bytes-sap b (cl:* i 8) 8) (cl:* i 8))))
(cl:defun prim.atomic-write-int-array# (b i x s)
  (with-state (s) (cl:setf (yale-host:signed-sap-ref-64 (bytes-sap b (cl:* i 8) 8) (cl:* i 8)) x)))

;;; casInt8Array# and so on
(cl:defmacro define-cas-array (name ref size)
  `(cl:defun ,name (b i old new s)
     (cl:let* ((off (cl:* i ,size))
               (cur (yale-host:with-mutex (**int-array-lock**)
                      (cl:let* ((sap (bytes-sap b off ,size)) (cur (,ref sap off)))
                        (cl:when (cl:= cur old) (cl:setf (,ref sap off) new))
                        cur))))
       (state-and s cur))))
(define-cas-array prim.cas-int8-array# yale-host:signed-sap-ref-8 1)
(define-cas-array prim.cas-int16-array# yale-host:signed-sap-ref-16 2)
(define-cas-array prim.cas-int32-array# yale-host:signed-sap-ref-32 4)
(define-cas-array prim.cas-int64-array# yale-host:signed-sap-ref-64 8)

;;; ------------------------------------------------------------------
;;; Addresses

;;; Atomic operations on memory, under the same lock: each answers the
;;; value there before.  NEW is an expression of CUR and the arguments.
(cl:defmacro define-atomic-addr-op (name ref args new)
  `(cl:defun ,name (a ,@args s)
     (cl:let ((old (yale-host:with-mutex (**int-array-lock**)
                     (cl:let ((cur (,ref a 0)))
                       (cl:setf (,ref a 0) ,new)
                       cur))))
       (state-and s old))))
(cl:defun word64 (n) (cl:ldb (cl:byte 64 0) n))
(define-atomic-addr-op prim.atomic-exchange-addr-addr# yale-host:sap-ref-sap (x) x)
(define-atomic-addr-op prim.atomic-exchange-word-addr# yale-host:sap-ref-64 (x) x)
(define-atomic-addr-op prim.atomic-cas-addr-addr# yale-host:sap-ref-sap (x new)
  (cl:if (yale-host:sap= cur x) new cur))
(define-atomic-addr-op prim.atomic-cas-word-addr# yale-host:sap-ref-64 (x new)
  (cl:if (cl:= cur x) new cur))
(define-atomic-addr-op prim.atomic-cas-word8-addr# yale-host:sap-ref-8 (x new)
  (cl:if (cl:= cur x) new cur))
(define-atomic-addr-op prim.atomic-cas-word16-addr# yale-host:sap-ref-16 (x new)
  (cl:if (cl:= cur x) new cur))
(define-atomic-addr-op prim.atomic-cas-word32-addr# yale-host:sap-ref-32 (x new)
  (cl:if (cl:= cur x) new cur))
(define-atomic-addr-op prim.fetch-add-word-addr# yale-host:sap-ref-64 (x) (word64 (cl:+ cur x)))
(define-atomic-addr-op prim.fetch-sub-word-addr# yale-host:sap-ref-64 (x) (word64 (cl:- cur x)))
(define-atomic-addr-op prim.fetch-and-word-addr# yale-host:sap-ref-64 (x) (cl:logand cur x))
(define-atomic-addr-op prim.fetch-nand-word-addr# yale-host:sap-ref-64 (x) (word64 (lognand2 cur x)))
(define-atomic-addr-op prim.fetch-or-word-addr# yale-host:sap-ref-64 (x) (cl:logior cur x))
(define-atomic-addr-op prim.fetch-xor-word-addr# yale-host:sap-ref-64 (x) (cl:logxor cur x))

(cl:defun prim.copy-addr-to-addr# (src dst n s)
  (with-state (s) (copy-memory src 0 dst 0 n)))
(cl:defun prim.set-addr-range# (a n byte s)
  (with-state (s)
    (cl:loop for i from 0 below n
             do (cl:setf (yale-host:sap-ref-8 a i) (cl:logand byte 255)))))

(cl:defparameter prim.null-addr# (yale-host:int-sap 0))
(cl:defun prim.plus-addr# (a n) (yale-host:sap+ a n))
(cl:defun prim.minus-addr# (a b) (yale-host:sap- a b))
(cl:defun prim.addr-to-int# (a) (yale-host:sap-int a))
(cl:defun prim.int-to-addr# (n) (yale-host:int-sap (cl:ldb (cl:byte 64 0) n)))
(cl:defun prim.eq-addr# (a b) (cl:if (yale-host:sap= a b) 1 0))
(cl:defun prim.lt-addr# (a b) (cl:if (yale-host:sap< a b) 1 0))

;;; "..."#: the string's bytes (its chars' codes, mod 256), NUL-terminated,
;;; copied once into memory that is never freed (a literal is a constant).
(cl:defun prim.addr-lit# (s)
  (cl:let* ((str (cl:if (cl:stringp s) s (haskell-string->string s)))
            (n (cl:length str))
            (sap (yale-host:allocate (cl:1+ n))))
    (cl:dotimes (i n) (cl:setf (yale-host:sap-ref-8 sap i) (cl:logand (cl:char-code (cl:char str i)) 255)))
    (cl:setf (yale-host:sap-ref-8 sap n) 0)
    sap))

;;; ------------------------------------------------------------------
;;; Boxed arrays (Array#, SmallArray# alike)

(cl:defun prim.new-array# (n x s) (state-and s (cl:make-array n :initial-element x)))
(cl:defun prim.read-array# (a i s) (state-and s (cl:svref a i)))
(cl:defun prim.write-array# (a i x s) (with-state (s) (cl:setf (cl:svref a i) x)))
;;; A primitive's result is taken to be evaluated (the code generator does
;;; not force it), so the element is: an unevaluated one (V.fromList (map
;;; f xs)) was taken for its constructor ([Null,Null], or a memory fault).
(cl:defun prim.index-array# (a i) (force (cl:svref a i)))
(cl:defun prim.sizeof-array# (a) (cl:length a))
(cl:defun prim.get-sizeof-array# (a s) (state-and s (cl:length a)))
(cl:defun prim.unsafe-freeze-array# (a s) (state-and s a))
(cl:defun prim.unsafe-thaw-array# (a s) (state-and s a))
(cl:defun prim.freeze-array# (a off n s) (state-and s (cl:subseq a off (cl:+ off n))))
(cl:defun prim.thaw-array# (a off n s) (state-and s (cl:subseq a off (cl:+ off n))))
(cl:defun prim.clone-array# (a off n) (cl:subseq a off (cl:+ off n)))
(cl:defun prim.clone-mutable-array# (a off n s) (state-and s (cl:subseq a off (cl:+ off n))))
(cl:defun prim.copy-array# (src so dst do n s)
  (with-state (s) (cl:replace dst src :start1 do :end1 (cl:+ do n) :start2 so)))
(cl:defun prim.same-array# (a b) (cl:if (cl:eq a b) 1 0))
(cl:defun prim.shrink-array# (a n s)
  (with-state (s) (yale-host:%shrink-vector a n)))
(cl:defun prim.resize-array# (a n x s)
  (cl:let ((new (cl:make-array n :initial-element x)))
    (cl:replace new a)
    (state-and s new)))
(cl:defun prim.cas-array# (a i old new s)
  (cl:let ((cur (yale-host:compare-and-swap (cl:svref a i) old new)))
    (cl:if (cl:eq cur old)
           (state3 s 0 new)
           (state3 s 1 cur))))

;;; ------------------------------------------------------------------
;;; Mutable variables and MVars

(cl:defun prim.new-mut-var# (x s) (state-and s (cl:vector x)))
(cl:defun prim.read-mut-var# (v s) (state-and s (cl:svref v 0)))
(cl:defun prim.write-mut-var# (v x s) (with-state (s) (cl:setf (cl:svref v 0) x)))
(cl:defun prim.atomic-swap-mut-var# (v x s)
  (cl:loop
    (cl:let ((old (cl:svref v 0)))
      (cl:when (cl:eq (yale-host:compare-and-swap (cl:svref v 0) old x) old)
        (cl:return (state-and s old))))))
(cl:defun prim.same-mut-var# (a b) (cl:if (cl:eq a b) 1 0))
(cl:defun prim.cas-mut-var# (v old new s)
  (cl:let ((cur (yale-host:compare-and-swap (cl:svref v 0) old new)))
    (cl:if (cl:eq cur old)
           (state3 s 0 new)
           (state3 s 1 cur))))
;;; atomicModifyMutVar2# and atomicModifyMutVar_# (GHC.Exts): the new
;;; value, a thunk, swapped in with a compare-and-swap.  F's result r is
;;; a pair for the 2# form, whose first component is the new value.
(cl:defun prim.atomic-modify-mut-var2# (v f s)
  (cl:loop
    (cl:let* ((old (cl:svref v 0))
              (r (delay (force (apply-1 (force f) old))))
              (new (delay (force (cl:car (force r))))))
      (cl:when (cl:eq (yale-host:compare-and-swap (cl:svref v 0) old new) old)
        (cl:return (state3 s old r))))))
(cl:defun prim.atomic-modify-mut-var_# (v f s)
  (cl:loop
    (cl:let* ((old (cl:svref v 0))
              (new (delay (force (apply-1 (force f) old)))))
      (cl:when (cl:eq (yale-host:compare-and-swap (cl:svref v 0) old new) old)
        (cl:return (state3 s old new))))))

(cl:defvar *empty-mvar* (cl:make-symbol "EMPTY-MVAR"))
(cl:defun prim.new-mvar# (s) (state-and s (cl:vector *empty-mvar*)))
(cl:defun mvar-blocked ()
  (haskell-runtime-error "thread blocked indefinitely in an MVar operation"))
(cl:defun prim.take-mvar# (v s) (state-and s (mvar-take v cl:nil)))
(cl:defun prim.read-mvar# (v s) (state-and s (mvar-read v cl:nil)))
(cl:defun prim.put-mvar# (v x s) (with-state (s) (mvar-put v x cl:nil)))
;;; (the blocking forms wait, with Control.Concurrent's threads:
;;; src/base/concurrent-runtime.lisp)
;;; the try forms answer (# s, 0 or 1, value #)
(cl:defun prim.try-take-mvar# (v s)
  (cl:let ((x (mvar-try-take v)))
    (cl:if (cl:eq x *empty-mvar*)
           (state3 s 0 0)
           (state3 s 1 x))))
(cl:defun prim.try-read-mvar# (v s)
  (cl:let ((x (cl:svref v 0)))
    (cl:if (cl:eq x *empty-mvar*)
           (state3 s 0 0)
           (state3 s 1 x))))
(cl:defun prim.try-put-mvar# (v x s)
  (state-and s (cl:if (mvar-try-put v x) 1 0)))
(cl:defun prim.is-empty-mvar# (v s) (state-and s (cl:if (cl:eq (cl:svref v 0) *empty-mvar*) 1 0)))
(cl:defun prim.same-mvar# (a b) (cl:if (cl:eq a b) 1 0))

;;; ------------------------------------------------------------------
;;; Stable pointers

(cl:defvar *stable-objects* (cl:make-array 16 :adjustable cl:t :fill-pointer 1))
(cl:defun prim.make-stable-ptr# (x s)
  (state-and s (cl:vector-push-extend x *stable-objects*)))
(cl:defun prim.deref-stable-ptr# (p s) (state-and s (cl:aref *stable-objects* p)))
(cl:defun prim.free-stable-ptr# (p s) (with-state (s) (cl:setf (cl:aref *stable-objects* p) 0)))
(cl:defun prim.eq-stable-ptr# (a b) (cl:if (cl:eql a b) 1 0))

;;; ------------------------------------------------------------------
;;; The rest

(cl:defun prim.touch# (x s) (cl:declare (cl:ignore x)) s)
(cl:defun prim.really-unsafe-ptr-equality# (a b) (cl:if (cl:eq a b) 1 0))
