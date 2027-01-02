;;; text-runtime.lisp -- the packed representations of Data.Text and
;;; Data.ByteString (lib/haskell98/TextPrims.hi).  Plain CL in the
;;; MUMBLE-USER package, loaded into the image by tools/build/runtime.lisp
;;; like base-runtime.lisp.
;;;
;;; A Text is a simple string of characters, a ByteString a simple vector
;;; of octets; both are immutable once made.  Either may also be a PIECE
;;; of a long one (below).  A Haskell Char is its code,
;;; Bool a Lisp boolean, and a Haskell list a chain of conses whose cars
;;; and cdrs may be thunks.  A list of texts crosses as the opaque
;;; TextList / BytesList: given, it is forced here (force-list); made
;;; here, it is a plain Lisp list, which is a Haskell list as it stands.
;;; Functions passed in (map, filter, span, folds) are evaluated Haskell
;;; functions, called with apply-1 / apply-2.

(cl:in-package "MUMBLE-USER")

(cl:deftype text () '(cl:simple-array cl:character (cl:*)))
(cl:deftype bytes () '(cl:simple-array (cl:unsigned-byte 8) (cl:*)))

;;; (with checks in a safe build: compiler-driver.mumble's safety-level)
(cl:defmacro with-text-speed (cl:&body body)
  (cl:if (cl:eql (safety-level) 0)
	 `(cl:locally (cl:declare (cl:optimize (cl:speed 3) (cl:safety 0) (cl:debug 0)))
	    ,@body)
	 `(cl:progn ,@body)))

(cl:declaim (cl:inline new-text))
(cl:defun new-text (n) (cl:make-string n :element-type 'cl:character))

;;; A piece of a longer text, which it shares: what drop, tail and the
;;; like give where much is left.  A program that takes a text apart from
;;; the front (a parser, a lexer) would else copy all the rest of it at
;;; each step.  BASE is never a piece.  COPY is the piece as a text of its
;;; own, once a primitive that wants one has made it.
;;;
;;; with-bounds gives a text or a piece as a string and where in it to
;;; start and end; WHOLE, as a string.
(cl:defstruct (piece (:constructor make-piece (base start end))
		     (:copier cl:nil) (:predicate piece-p))
  (base (new-text 0) :type text :read-only cl:t)
  (start 0 :type cl:fixnum :read-only cl:t)
  (end 0 :type cl:fixnum :read-only cl:t)
  (copy cl:nil))

(cl:defconstant +shortest-piece+ 64)	; less is copied

(cl:declaim (cl:inline text-bounds whole))
(cl:defun text-bounds (s)
  (cl:if (piece-p s)
	 (cl:values (piece-base s) (piece-start s) (piece-end s))
	 (cl:values s 0 (cl:length (cl:the text s)))))

(cl:defmacro with-bounds ((v start end) s cl:&body body)
  `(cl:multiple-value-bind (,v ,start ,end) (text-bounds ,s)
     (cl:declare (text ,v) (cl:fixnum ,start ,end) (cl:ignorable ,end))
     ,@body))

(cl:defun piece-whole (s)
  (cl:or (piece-copy s)
	 (cl:setf (piece-copy s)
		  (cl:subseq (piece-base s) (piece-start s) (piece-end s)))))

(cl:defun whole (s)
  (cl:if (piece-p s) (piece-whole s) s))

;;; A primitive whose arguments TEXTS are wanted as strings.
(cl:defmacro defun-whole (name args texts cl:&body body)
  `(cl:defun ,name ,args
     (cl:let ,(cl:loop for x in texts collect `(,x (whole ,x)))
       ,@body)))

;;; A Haskell list (forced cell by cell) as a Lisp list of its forced
;;; elements; no recursion, so long lists are fine.
(cl:defun force-list (l)
  (cl:let ((res '()))
    (cl:loop for cell = (force l) then (force (cl:cdr cell))
	     until (cl:null cell)
	     do (cl:push (force (cl:car cell)) res))
    (cl:nreverse res)))

(cl:defun text-from-string (s)
  (cl:if (cl:typep s 'text) s (cl:coerce s 'text)))

;;; Haskell's Data.Char.isSpace (PreludeChar.hs)
(cl:declaim (cl:inline space-code-p))
(cl:defun space-code-p (c)
  (cl:or (cl:= c 32) (cl:<= 9 c 13)
	 (cl:and (cl:>= c 160) (prim.unicode-is-space c))))

(cl:defmacro call-pred (p c)
  `(force (apply-1 ,p (cl:char-code ,c))))

;;; Conversions

(cl:defun prim.text-pack (s) (text-from-string s))

;;; The first N (or all, if fewer) of a list of bytes or characters, each
;;; cut to its low byte: Data.ByteString's pack.
(cl:defun prim.bytes-pack-some (n l)
  (with-text-speed
    (cl:let ((k 0) (first (force l)))
      (cl:declare (cl:fixnum n k))
      (cl:when (cl:> n 0)
	(cl:do ((s first (force (cl:cdr s))))
	       ((cl:null s))
	  (cl:incf k)
	  (cl:when (cl:= k n) (cl:return))))
      (cl:let ((result (new-text k)) (s first))
	(cl:declare (text result))
	(cl:dotimes (i k)
	  (cl:setf (cl:schar result i)
		   (cl:code-char (cl:logand 255 (cl:the cl:fixnum (force (cl:car s))))))
	  (cl:when (cl:< (cl:1+ i) k) (cl:setf s (force (cl:cdr s)))))
	result))))
(cl:defun prim.text-unpack (s) (whole s))
;;; of its own: not keeping the text that it was a piece of
(cl:defun prim.text-copy (s)
  (with-bounds (v start end) s (cl:subseq v start end)))
(cl:defun prim.text-singleton (c) (cl:make-string 1 :initial-element c))
(cl:defun prim.text-empty () (new-text 0))

;;; Size and access

(cl:defun prim.text-length (s)
  (cl:if (piece-p s)
	 (cl:- (piece-end s) (piece-start s))
	 (cl:length (cl:the text s))))
(cl:defun prim.text-index (s i)
  (cl:declare (cl:fixnum i))
  (cl:char-code
   (cl:if (piece-p s)
	  (cl:schar (piece-base s) (cl:the cl:fixnum (cl:+ (piece-start s) i)))
	  (cl:schar (cl:the text s) i))))

;;; Comparison: -1, 0 or 1 by code points, as Haskell's String order.
(cl:defun prim.text-compare (a b)
  (with-text-speed
    (with-bounds (a a0 a1) a
      (with-bounds (b b0 b1) b
	(cl:let ((m (cl:mismatch a b :start1 a0 :end1 a1 :start2 b0 :end2 b1)))
	  (cl:if (cl:null m)
		 0
		 (cl:let ((i m) (j (cl:+ b0 (cl:- (cl:the cl:fixnum m) a0))))
		   (cl:declare (cl:fixnum i j))
		   (cl:cond ((cl:= i a1) -1)
			    ((cl:= j b1) 1)
			    ((cl:char< (cl:schar a i) (cl:schar b j)) -1)
			    (cl:t 1)))))))))

(cl:defun prim.text-eq (a b)
  (cl:if (cl:or (piece-p a) (piece-p b))
	 (with-bounds (a a0 a1) a
	   (with-bounds (b b0 b1) b
	     (cl:and (cl:= (cl:- a1 a0) (cl:- b1 b0))
		     (cl:string= a b :start1 a0 :end1 a1 :start2 b0 :end2 b1))))
	 (cl:string= (cl:the text a) (cl:the text b))))

;;; Building

(cl:defun prim.text-append (a b)
  (cl:if (cl:or (piece-p a) (piece-p b))
	 (concat-texts (cl:list a b))
	 (cl:concatenate 'text a b)))

(cl:defun prim.text-concat (l)
  (concat-texts (force-list l)))

(cl:defun concat-texts (parts)
  (with-text-speed
    (cl:let* ((n (cl:loop for p in parts
			  sum (cl:the cl:fixnum (prim.text-length p)) fixnum))
	      (res (new-text n))
	      (i 0))
      (cl:declare (cl:fixnum n i))
      (cl:dolist (p parts res)
	(with-bounds (v start end) p
	  (cl:replace res v :start1 i :start2 start :end2 end)
	  (cl:incf i (cl:the cl:fixnum (cl:- end start))))))))

(cl:defun prim.text-intercalate (sep l)
  (cl:let ((parts (force-list l)))
    (concat-texts (cl:loop for (p . rest) on parts
			   collect p
			   when rest collect sep))))

(cl:defun prim.text-cons (c s)
  (with-bounds (v start end) s
    (cl:let ((r (new-text (cl:1+ (cl:- end start)))))
      (cl:setf (cl:schar r 0) c)
      (cl:replace r v :start1 1 :start2 start :end2 end)
      r)))

(cl:defun prim.text-snoc (s c)
  (with-bounds (v start end) s
    (cl:let* ((n (cl:- end start))
	      (r (new-text (cl:1+ n))))
      (cl:replace r v :start2 start :end2 end)
      (cl:setf (cl:schar r n) c)
      r)))

(cl:defun prim.text-replicate (n s)
  (cl:if (cl:<= n 0)
	 (new-text 0)
	 (concat-texts (cl:make-list n :initial-element s))))

(cl:defun prim.text-reverse (s) (cl:reverse (cl:the text (whole s))))

;;; Slices, clamped to the text: START <= END.
(cl:defun prim.text-slice (s start end)
  (with-bounds (v from to) s
    (cl:let* ((n (cl:- to from))
	      (a (cl:max 0 (cl:min start n)))
	      (b (cl:max a (cl:min end n))))
      (cl:declare (cl:fixnum n a b))
      (cl:cond ((cl:and (cl:= a 0) (cl:= b n)) s)
	       ((cl:< (cl:- b a) +shortest-piece+)
		(cl:subseq v (cl:+ from a) (cl:+ from b)))
	       (cl:t (make-piece v (cl:+ from a) (cl:+ from b)))))))

;;; The position of NEEDLE in HAY at or after START, or nil: CL's search
;;; on strings is generic (an element access through the array header
;;; per comparison, a third of textproc's searching time).
(cl:defun text-find (needle hay start)
  (with-text-speed
    (with-bounds (needle n0 n1) needle
      (with-bounds (hay from to) hay
	(cl:let* ((start (cl:+ from (cl:the cl:fixnum start)))
		  (m (cl:- n1 n0))
		  (last (cl:- to m)))
	  (cl:declare (cl:fixnum start m last))
	  (cl:cond ((cl:> start last) cl:nil)
		   ((cl:= m 0) (cl:- start from))
		   (cl:t
		    (cl:let ((c0 (cl:schar needle n0)))
		      (cl:loop for i of-type cl:fixnum from start to last
			       when (cl:and (cl:char= (cl:schar hay i) c0)
					    (cl:loop for j of-type cl:fixnum from 1 below m
						     always (cl:char= (cl:schar hay (cl:the cl:fixnum (cl:+ i j)))
								      (cl:schar needle (cl:the cl:fixnum (cl:+ n0 j))))))
				 return (cl:- i from))))))))))

;;; Searching: the position of NEEDLE in HAY at or after START, or -1.
(cl:defun prim.text-search (needle hay start)
  (cl:or (text-find needle hay start) -1))

(cl:defun prim.text-is-prefix (a b)
  (with-bounds (a a0 a1) a
    (with-bounds (b b0 b1) b
      (cl:let ((la (cl:- a1 a0)))
	(cl:and (cl:<= la (cl:- b1 b0))
		(cl:string= a b :start1 a0 :end1 a1 :start2 b0 :end2 (cl:+ b0 la)))))))

(cl:defun prim.text-is-suffix (a b)
  (with-bounds (a a0 a1) a
    (with-bounds (b b0 b1) b
      (cl:let ((la (cl:- a1 a0)))
	(cl:and (cl:<= la (cl:- b1 b0))
		(cl:string= a b :start1 a0 :end1 a1 :start2 (cl:- b1 la) :end2 b1))))))

(cl:defun prim.text-is-infix (a b)
  (cl:if (text-find a b 0) cl:t cl:nil))

;;; Non-overlapping occurrences of NEEDLE (not empty)
(defun-whole prim.text-count (needle hay) (needle hay)
  (cl:let ((n (cl:length needle)))
    (cl:loop for i = (text-find needle hay 0) then (text-find needle hay (cl:+ i n))
	     while i count cl:t)))

(defun-whole prim.text-replace (needle rep hay) (needle hay)
  (cl:let ((n (cl:length needle))
	   (parts '())
	   (start 0))
    (cl:loop for i = (text-find needle hay start)
	     while i
	     do (cl:push (cl:subseq hay start i) parts)
		(cl:push rep parts)
		(cl:setf start (cl:+ i n)))
    (cl:if (cl:= start 0)
	   hay
	   (cl:progn (cl:push (cl:subseq hay start) parts)
		     (concat-texts (cl:nreverse parts))))))

;;; splitOn SEP (not empty)
(defun-whole prim.text-split-on (sep s) (sep s)
  (cl:let ((n (cl:length sep))
	   (parts '())
	   (start 0))
    (cl:loop for i = (text-find sep s start)
	     while i
	     do (cl:push (cl:subseq s start i) parts)
		(cl:setf start (cl:+ i n)))
    (cl:push (cl:subseq s start) parts)
    (cl:nreverse parts)))

;;; lines: split at newlines; a final newline ends the last line.
(defun-whole prim.text-lines (s) (s)
  (with-text-speed
    (cl:let ((s s) (n (cl:length s)) (parts '()) (start 0))
      (cl:declare (text s) (cl:fixnum n start))
      (cl:loop
	(cl:when (cl:>= start n) (cl:return (cl:nreverse parts)))
	(cl:let ((i (cl:position #\Newline s :start start)))
	  (cl:push (cl:subseq s start (cl:or i n)) parts)
	  (cl:setf start (cl:if i (cl:1+ (cl:the cl:fixnum i)) n)))))))

(defun-whole prim.text-words (s) (s)
  (with-text-speed
    (cl:let ((s s) (n (cl:length s)) (parts '()) (i 0))
      (cl:declare (text s) (cl:fixnum n i))
      (cl:loop
	(cl:loop while (cl:and (cl:< i n) (space-code-p (cl:char-code (cl:schar s i))))
		 do (cl:incf i))
	(cl:when (cl:>= i n) (cl:return (cl:nreverse parts)))
	(cl:let ((start i))
	  (cl:loop while (cl:and (cl:< i n)
				 (cl:not (space-code-p (cl:char-code (cl:schar s i)))))
		   do (cl:incf i))
	  (cl:push (cl:subseq s start i) parts))))))

(cl:defun prim.text-unlines (l)
  (concat-texts (cl:loop for p in (force-list l)
			 collect p collect (cl:string #\Newline))))

(cl:defun prim.text-unwords (l)
  (prim.text-intercalate (cl:string #\Space) l))

;;; The leading run of spaces, and the trailing one: strip and friends.
(cl:defun prim.text-strip (s which)	; 0 both, 1 start, 2 end
  (with-bounds (v start end) s
    (cl:flet ((other? (c) (cl:not (space-code-p (cl:char-code c)))))
      (cl:let* ((a (cl:if (cl:= which 2) start
			  (cl:or (cl:position-if #'other? v :start start :end end) end)))
		(b (cl:if (cl:= which 1) end
			  (cl:let ((j (cl:position-if #'other? v :start start :end end
								 :from-end cl:t)))
			    (cl:if j (cl:1+ j) a)))))
	(prim.text-slice s (cl:- a start) (cl:- (cl:max a b) start))))))

;;; Higher-order

(defun-whole prim.text-map (f s) (s)
  (cl:let* ((n (cl:length (cl:the text s)))
	    (r (new-text n)))
    (cl:dotimes (i n r)
      (cl:setf (cl:schar r i)
	       (cl:code-char (force (apply-1 f (cl:char-code (cl:schar s i)))))))))

(defun-whole prim.text-filter (p s) (s)
  (cl:let* ((s s) (n (cl:length s)) (out (new-text n)) (k 0))
    (cl:declare (text s out) (cl:fixnum n k))
    (cl:loop for i of-type cl:fixnum from 0 below n
	     do (cl:let ((c (cl:schar s i)))
		  (cl:when (call-pred p c)
		    (cl:setf (cl:schar out k) c)
		    (cl:incf k))))
    (cl:if (cl:= k n) out (cl:subseq out 0 k))))

;;; The length of the longest prefix whose characters satisfy P, and of
;;; the longest such suffix.
(cl:defun prim.text-span-length (p s)
  (with-bounds (v start end) s
    (cl:- (cl:the cl:fixnum
		  (cl:or (cl:position-if-not (cl:lambda (c) (call-pred p c)) v
					     :start start :end end)
			 end))
	  start)))

(cl:defun prim.text-span-length-end (p s)
  (with-bounds (v start end) s
    (cl:let ((j (cl:position-if-not (cl:lambda (c) (call-pred p c)) v
				    :start start :end end :from-end cl:t)))
      (cl:if j (cl:- end (cl:the cl:fixnum j) 1) (cl:- end start)))))

;;; The index of the first character satisfying P, or -1.
(cl:defun prim.text-find-index (p s)
  (with-bounds (v start end) s
    (cl:let ((i (cl:position-if (cl:lambda (c) (call-pred p c)) v :start start :end end)))
      (cl:if i (cl:- (cl:the cl:fixnum i) start) -1))))

;;; foldl', with the accumulator evaluated at each step
(cl:defun prim.text-foldl-strict (f z s)
  (cl:let ((acc (force z)))
    (with-bounds (v start end) s
      (cl:loop for i of-type cl:fixnum from start below end
	       do (cl:setf acc (force (apply-2 f acc (cl:char-code (cl:schar v i)))))))
    acc))

;;; Each character converted: by SPECIALS (text-case.lisp), or by SIMPLE
(cl:defun convert-case (s specials simple)
  (cl:declare (cl:type text s) (cl:type cl:function simple))
  (cl:if (cl:some (cl:lambda (c) (cl:and (cl:> (cl:char-code c) 127) (cl:gethash (cl:char-code c) specials))) s)
	 (cl:let ((out (cl:make-string-output-stream)))
	   (cl:loop for c across s
		    for special = (cl:gethash (cl:char-code c) specials)
		    do (cl:if special
			      (cl:write-string special out)
			      (cl:write-char (cl:code-char (cl:funcall simple (cl:char-code c))) out)))
	   (text-from-string (cl:get-output-stream-string out)))
	 (cl:map 'text (cl:lambda (c) (cl:code-char (cl:funcall simple (cl:char-code c)))) s)))

(defun-whole prim.text-to-upper (s) (s)
  (convert-case s *text-upper-specials* (cl:lambda (c) (prim.unicode-to-upper c))))
(defun-whole prim.text-to-lower (s) (s)
  (convert-case s *text-lower-specials* (cl:lambda (c) (prim.unicode-to-lower c))))
(defun-whole prim.text-fold-case (s) (s)
  (convert-case s *text-fold-specials* (cl:lambda (c) (prim.unicode-to-lower c))))
;;; (as Data.Char's toTitle)
(cl:defun prim.unicode-to-title (c)
  (cl:cond ((cl:<= #x1C4 c #x1C6) #x1C5)
	   ((cl:<= #x1C7 c #x1C9) #x1C8)
	   ((cl:<= #x1CA c #x1CC) #x1CB)
	   ((cl:<= #x1F1 c #x1F3) #x1F2)
	   ((cl:<= #x10D0 c #x10FF) c)
	   (cl:t (prim.unicode-to-upper c))))

;;; a title-case character, as a Text
(cl:defun prim.text-title-char (char)
  (cl:let* ((c (cl:char-code char))
	    (special (cl:gethash c *text-title-specials*)))
    (cl:if special
	   (text-from-string special)
	   (cl:make-string 1 :element-type 'cl:character
			     :initial-element (cl:code-char (prim.unicode-to-title c))))))

;;; Text IO: whole files and the rest of a handle in one string (UTF-8,
;;; as the handles are).

(cl:defun prim.text-read-file (name)
  (with-host-io-errors "openFile" name
    (check-not-directory "openFile" name)
    (cl:with-open-file (in (native-pathname name) :external-format *file-external-format*)
      (with-host-io-errors "hGetContents" name
	(read-rest-of-stream in)))))

;;; (SBCL opens one, and fails when it reads)
(cl:defun check-not-directory (location name)
  (cl:when (directory-name? name)
    (raise-io-error 'inappropriate-type location "is a directory" name)))

(cl:defun read-rest-of-stream (in)
  (cl:let ((out (cl:make-string-output-stream))
	   (buf (new-text 65536)))
    (cl:loop for n = (cl:read-sequence buf in)
	     while (cl:> n 0)
	     do (cl:write-string buf out :end n))
    (text-from-string (cl:get-output-stream-string out))))

;;; hGetContents: the handle is then semi-closed, as GHC's is (here at
;;; once, since the contents are read at once).
(cl:defun prim.text-h-get-contents (h)
  (check-readable h "hGetContents")
  (cl:prog1 (with-handle-errors "hGetContents" h
	      (cl:let ((s (read-rest-of-stream (handle-stream h))))
		(cl:if (haskell-handle-crlf-in? h) (text-from-string (newlines-in h s)) s)))
    (cl:unless (standard-handle? h)
      (cl:close (handle-stream h)))
    (cl:setf (haskell-handle-state h) 'semi-closed)))

(defun-whole prim.text-h-put-str (h s) (s)
  (check-writable h "hPutStr")
  (with-handle-errors "hPutStr" h
    (with-write-lock h
      (write-handle-text h s (cl:length s))
      (after-output h (cl:find #\Newline s))))
  0)

;;; ByteString IO (Data.ByteString.Char8): a ByteString is a string of
;;; characters 0..255, one per byte.  A file is read in Latin-1.  On a
;;; handle whose encoding is not Latin-1 (stdout, a text file), the bytes
;;; written are those of the ByteString: they are decoded as UTF-8 first,
;;; which the handle encodes back, or, when they are not UTF-8, written to
;;; the handle's descriptor themselves.  Bytes read from such a handle are
;;; its text encoded in UTF-8; a byte that is not UTF-8 is read as a
;;; character that no text has, U+DC00 and the byte (with-stray-bytes).

(cl:defmacro with-stray-bytes (cl:&body body)
  `(cl:let ((*stray-bytes?* cl:t)) ,@body))

(cl:defun stray-byte-p (c) (cl:<= #xDC80 (cl:char-code c) #xDCFF))

(cl:defun prim.bytes-read-file (name)
  (with-host-io-errors "withBinaryFile" name
    (check-not-directory "withBinaryFile" name)
    (cl:with-open-file (in (native-pathname name) :external-format :latin-1)
      (read-rest-of-stream in))))

(cl:defun latin-1-stream-p (s)
  #+sbcl (cl:let ((ef (cl:stream-external-format s)))
	   (cl:member (cl:if (cl:consp ef) (cl:car ef) ef) '(:latin-1 :latin1 :iso-8859-1)))
  #+ecl (cl:let ((ef (cl:stream-external-format s)))
	  (cl:member (cl:if (cl:consp ef) (cl:car ef) ef) '(:latin-1 :iso-8859-1)))
  #-(or sbcl ecl) cl:nil)

;;; (NIL when they are not UTF-8)
(cl:defun bytes-to-text (b)
  (cl:if (cl:every (cl:lambda (c) (cl:< (cl:char-code c) 128)) b)
	 b
	 #+sbcl
	 (text-from-string
	  (cl:handler-case
	      (sb-ext:octets-to-string
	       (cl:map '(cl:vector (cl:unsigned-byte 8)) #'cl:char-code b)
	       :external-format :utf-8)
	    (cl:error () (cl:return-from bytes-to-text cl:nil))))
	 #+(and yale-cffi (not sbcl))
	 (text-from-string
	  (cl:handler-case
	      (babel:octets-to-string
	       (cl:map '(cl:vector (cl:unsigned-byte 8)) #'cl:char-code b)
	       :encoding :utf-8 :errorp cl:t)
	    (cl:error () (cl:return-from bytes-to-text cl:nil))))
	 #-(or sbcl yale-cffi) b))

(cl:defun text-to-bytes (s)
  (cl:let ((stray (cl:position-if #'stray-byte-p s)))
    (cl:if stray
	   (cl:let ((rest (cl:1+ stray)))
	     (cl:concatenate
	      'text
	      (text-to-bytes-1 (cl:subseq s 0 stray))
	      (cl:string (cl:code-char (cl:- (cl:char-code (cl:schar s stray)) #xDC00)))
	      (text-to-bytes (cl:subseq s rest))))
	   (text-to-bytes-1 s))))

(cl:defun text-to-bytes-1 (s)
  (cl:if (cl:every (cl:lambda (c) (cl:< (cl:char-code c) 128)) s)
	 s
	 #+sbcl (cl:map 'text #'cl:code-char (sb-ext:string-to-octets s :external-format :utf-8))
	 #+(and yale-cffi (not sbcl))
	 (cl:map 'text #'cl:code-char (babel:string-to-octets s :encoding :utf-8))
	 #-(or sbcl yale-cffi) s))

(defun-whole prim.bytes-h-put-str (h b) (b)
  (check-writable h "hPutStr")
  (cl:let* ((s (handle-stream h))
	    (text (cl:if (latin-1-stream-p s) b (bytes-to-text b))))
    (with-handle-errors "hPutStr" h
      (with-write-lock h
	(cl:cond (text (cl:write-string text s))
		 (cl:t (write-bytes-to-descriptor h b)))
	(after-output h (cl:find #\Newline b))))
    0))

(cl:defun write-bytes-to-descriptor (h b)
  (cl:let ((octets (cl:map '(cl:simple-array (cl:unsigned-byte 8) (cl:*)) #'cl:char-code b))
	   (fd (prim.handle-to-fd h))
	   (start 0))
    (cl:finish-output (handle-stream h))
    #+sbcl
    (cl:loop while (cl:< start (cl:length octets))
	     do (cl:multiple-value-bind (n errno)
		    (sb-unix:unix-write fd octets start (cl:- (cl:length octets) start))
		  (cl:cond (n (cl:incf start n))
			   ((cl:member errno (cl:list sb-unix:eintr sb-unix:ewouldblock)))
			   (cl:t (raise-errno-error errno "hPutStr" (haskell-handle-name h))))))
    #-sbcl
    (cl:progn
      start
      (cl:write-string (cl:substitute-if (cl:code-char #xFFFD) #'stray-byte-p
					 (cl:map 'cl:string #'cl:code-char octets))
		       (handle-stream h)))))

(cl:defun prim.bytes-h-get-contents (h)
  (cl:let* ((latin? (latin-1-stream-p (handle-stream h)))
	    (before (take-pending-bytes h))
	    (s (with-stray-bytes (prim.text-h-get-contents h))))
    (cl:if latin? s (join-texts before (text-to-bytes s)))))

(cl:defun join-texts (a b)
  (cl:cond ((cl:zerop (cl:length a)) b)
	   ((cl:zerop (cl:length b)) a)
	   (cl:t (cl:concatenate 'text a b))))

;;; At most N characters: at least one, waiting for it, unless the stream
;;; is at its end (WAIT :some); all N but at the end (:all); only those
;;; there without waiting (:none).
(cl:defun read-chars (in n wait)
  (cl:let ((buf (new-text n)) (k 0))
    (cl:declare (cl:fixnum k))
    (cl:cond ((cl:<= n 0))
	     ((cl:or (cl:eq wait :all)
		     ;; a regular file: nothing to wait for
		     (cl:ignore-errors (cl:plusp (cl:file-length in))))
	      (cl:setf k (cl:read-sequence buf in)))
	     (cl:t
	      (cl:let ((c (cl:if (cl:eq wait :some)
				 (cl:read-char in cl:nil cl:nil)
				 (cl:read-char-no-hang in cl:nil cl:nil))))
		(cl:loop while c
			 do (cl:setf (cl:schar buf k) c)
			    (cl:incf k)
			    (cl:setf c (cl:and (cl:< k n)
					       (cl:read-char-no-hang in cl:nil cl:nil)))))))
    (cl:if (cl:= k n) buf (cl:subseq buf 0 k))))

;;; Bytes read from a handle whose encoding is not Latin-1 are its
;;; characters' in UTF-8: those of a character only partly asked for wait
;;; here for the next read.
(cl:defvar *pending-bytes* (host-make-weak-key-table))

(cl:defun take-pending-bytes (h)
  (cl:let ((b (cl:gethash h *pending-bytes*)))
    (cl:cond (b (cl:remhash h *pending-bytes*) b)
	     (cl:t (new-text 0)))))

(cl:defun read-bytes (h n wait)
  (cl:let ((in (handle-stream h)))
    (cl:if (latin-1-stream-p in)
	   (read-chars in n wait)
	   (cl:let ((out (take-pending-bytes h)))
	     (cl:loop while (cl:< (cl:length out) n)
		      do (cl:let ((s (with-stray-bytes
				       (read-chars in (cl:- n (cl:length out))
						   (cl:if (cl:and (cl:eq wait :some)
								  (cl:plusp (cl:length out)))
							  :none wait)))))
			   (cl:when (cl:zerop (cl:length s)) (cl:return))
			   (cl:setf out (join-texts out (text-to-bytes s)))))
	     (cl:when (cl:> (cl:length out) n)
	       (cl:setf (cl:gethash h *pending-bytes*) (cl:subseq out n))
	       (cl:setf out (cl:subseq out 0 n)))
	     out))))

;;; hGet (WAIT 0), hGetSome (1), hGetNonBlocking (2)
(cl:defun prim.bytes-h-get (h n wait)
  (check-readable h "hGet")
  (with-handle-errors "hGet" h
    (read-bytes h (cl:max n 0) (cl:nth wait '(:all :some :none)))))

(cl:defun prim.text-h-get-some (h n)
  (check-readable h "hGetChunk")
  (with-handle-errors "hGetChunk" h
    (text-chars h n)))

(cl:defun text-chars (h n)
  (cl:let ((s (read-chars (handle-stream h) n :some)))
    (cl:if (haskell-handle-crlf-in? h) (text-from-string (newlines-in h s)) s)))

(cl:defun prim.bytes-h-get-line (h)
  (cl:if (latin-1-stream-p (handle-stream h))
	 (cl:coerce (prim.h-get-line h) 'text)
	 (cl:let* ((before (take-pending-bytes h))
		   (i (cl:position #\Newline before)))
	   (cl:cond (i (cl:when (cl:< (cl:1+ i) (cl:length before))
			 (cl:setf (cl:gethash h *pending-bytes*) (cl:subseq before (cl:1+ i))))
		       (cl:subseq before 0 i))
		    ;; (the pending bytes are the line if the input ends here)
		    ((cl:and (cl:plusp (cl:length before))
			     (cl:null (with-stray-bytes
					(cl:peek-char cl:nil (handle-stream h) cl:nil cl:nil))))
		     before)
		    (cl:t (join-texts before
				      (text-to-bytes (cl:coerce (with-stray-bytes (prim.h-get-line h))
								'text))))))))

;;; Lazy hGetContents: the handle is semi-closed, and its contents are
;;; read a piece at a time, "" at the end, which closes it.  A handle
;;; closed meanwhile has no more.
(cl:defun prim.h-semi-close (h)
  (check-readable h "hGetContents")
  (cl:setf (haskell-handle-state h) 'semi-closed)
  0)

(cl:defun read-piece (h reader)
  (cl:if (cl:eq (haskell-handle-state h) 'closed)
	 (new-text 0)
	 (cl:let ((s (with-handle-errors "hGetContents" h (cl:funcall reader))))
	   (cl:when (cl:zerop (cl:length s))
	     (cl:unless (standard-handle? h)
	       (cl:close (handle-stream h)))
	     (cl:setf (haskell-handle-state h) 'closed))
	   s)))

(cl:defun prim.text-h-piece (h n)
  (read-piece h (cl:lambda () (text-chars h n))))
(cl:defun prim.bytes-h-piece (h n)
  (read-piece h (cl:lambda () (read-bytes h n :some))))

;;; Buffers, which the Builders of bytestring fill (Data/ByteString/
;;; Builder.hs).  A buffer grows until it holds LIMIT characters.  The
;;; functions that write answer whether there was room, and write nothing
;;; when there was not; buffer-take then gives what has been written and
;;; empties the buffer.

(cl:defstruct (buffer (:constructor make-buffer (chars limit))
		      (:copier cl:nil) (:predicate cl:nil))
  (chars (new-text 0) :type text)
  (fill 0 :type cl:fixnum)
  (limit 0 :type cl:fixnum))

(cl:defconstant +first-buffer+ 64)

(cl:defun prim.buffer-new (limit)
  (make-buffer (new-text (cl:min +first-buffer+ limit)) limit))

;;; Room for N more characters in BUFFER's string, or false.
(cl:declaim (cl:inline buffer-room))
(cl:defun buffer-room (buffer n)
  (cl:declare (cl:fixnum n))
  (cl:let ((end (cl:+ (buffer-fill buffer) n)))
    (cl:declare (cl:fixnum end))
    (cl:cond ((cl:<= end (cl:length (buffer-chars buffer))) cl:t)
	     ((cl:<= end (buffer-limit buffer)) (grow-buffer buffer end) cl:t))))

(cl:defun grow-buffer (buffer end)
  (cl:declare (cl:fixnum end))
  (cl:let ((chars (new-text (cl:min (buffer-limit buffer)
				    (cl:max end (cl:* 2 (cl:length (buffer-chars buffer))))))))
    (cl:replace chars (buffer-chars buffer) :end2 (buffer-fill buffer))
    (cl:setf (buffer-chars buffer) chars)))

;;; (writing-to (buffer n) (v i) form..): the forms write N characters of V
;;; from I on, if there is room.
(cl:defmacro writing-to ((buffer n) (v i) cl:&body body)
  `(with-text-speed
     (cl:when (buffer-room ,buffer ,n)
       (cl:let ((,v (buffer-chars ,buffer)) (,i (buffer-fill ,buffer)))
	 (cl:declare (text ,v) (cl:fixnum ,i))
	 (cl:setf (buffer-fill ,buffer) (cl:+ ,i ,n))
	 ,@body
	 cl:t))))

(cl:defun prim.buffer-put (buffer char)
  (cl:declare (cl:character char))
  (writing-to (buffer 1) (v i)
    (cl:setf (cl:schar v i) char)))

;;; The low 64 bits of an integer.
(cl:declaim (cl:inline low-word))
(cl:defun low-word (x)
  (cl:if (cl:typep x 'cl:fixnum)
	 (cl:ldb (cl:byte 64 0) (cl:the cl:fixnum x))
	 (cl:ldb (cl:byte 64 0) (cl:the cl:integer x))))

;;; NUMBER's low N bytes; the most significant first, or last.
(cl:defun prim.buffer-put-be (buffer n number)
  (cl:declare (cl:type (cl:integer 0 8) n))
  (writing-to (buffer n) (v i)
    (cl:let ((x (low-word number)))
      (cl:dotimes (k n)
	(cl:setf (cl:schar v (cl:+ i k))
		 (cl:code-char (cl:ldb (cl:byte 8 (cl:* 8 (cl:- n k 1))) x)))))))
(cl:defun prim.buffer-put-le (buffer n number)
  (cl:declare (cl:type (cl:integer 0 8) n))
  (writing-to (buffer n) (v i)
    (cl:let ((x (low-word number)))
      (cl:dotimes (k n)
	(cl:setf (cl:schar v (cl:+ i k))
		 (cl:code-char (cl:ldb (cl:byte 8 (cl:* 8 k)) x)))))))

;;; NUMBER's low 64 bits in hexadecimal: the last N digits, or as many as it
;;; takes when N is 0.
(cl:defun prim.buffer-put-hex (buffer n number)
  (cl:declare (cl:type (cl:integer 0 16) n))
  (cl:let* ((x (low-word number))
	    (n (cl:if (cl:eql n 0) (cl:max 1 (cl:ceiling (cl:integer-length x) 4)) n)))
    (cl:declare (cl:type (cl:integer 0 16) n))
    (writing-to (buffer n) (v i)
      (cl:dotimes (k n)
	(cl:setf (cl:schar v (cl:+ i k))
		 (cl:schar "0123456789abcdef" (cl:ldb (cl:byte 4 (cl:* 4 (cl:- n k 1))) x)))))))

(cl:defun prim.buffer-put-decimal (buffer x)
  (cl:if (cl:typep x 'cl:fixnum)
	 (cl:let ((n (cl:if (cl:< x 0) 2 1)) (rest (cl:abs x)))
	   (cl:declare (cl:type (cl:integer 0 30) n) (cl:type (cl:unsigned-byte 62) rest))
	   (cl:loop for r of-type (cl:unsigned-byte 62) = (cl:floor rest 10) then (cl:floor r 10)
		    until (cl:eql r 0) do (cl:incf n))
	   (writing-to (buffer n) (v i)
	     (cl:when (cl:< x 0) (cl:setf (cl:schar v i) #\-))
	     (cl:loop for j of-type cl:fixnum downfrom (cl:+ i n -1)
		      do (cl:multiple-value-bind (q digit) (cl:floor rest 10)
			   (cl:setf (cl:schar v j) (cl:code-char (cl:+ 48 digit)))
			   (cl:setf rest q))
		      until (cl:eql rest 0))))
	 (cl:let* ((digits (cl:format cl:nil "~D" x)) (n (cl:length digits)))
	   (writing-to (buffer n) (v i)
	     (cl:replace v (cl:the cl:string digits) :start1 i)))))

;;; A character as its UTF-8 bytes.
(cl:defun prim.buffer-put-utf8 (buffer char cl:&aux (c (cl:char-code char)))
  (cl:declare (cl:character char))
  (cl:macrolet ((bytes (cl:&rest forms)
		  `(writing-to (buffer ,(cl:length forms)) (v i)
		     ,@(cl:loop for f in forms for k from 0
				collect `(cl:setf (cl:schar v (cl:+ i ,k)) (cl:code-char ,f)))))
		(cont (k) `(cl:logior #x80 (cl:ldb (cl:byte 6 ,k) c))))
    (cl:cond ((cl:< c #x80) (bytes c))
	     ((cl:< c #x800) (bytes (cl:logior #xC0 (cl:ash c -6)) (cont 0)))
	     ((cl:< c #x10000) (bytes (cl:logior #xE0 (cl:ash c -12)) (cont 6) (cont 0)))
	     (cl:t (bytes (cl:logior #xF0 (cl:ash c -18)) (cont 12) (cont 6) (cont 0))))))

;;; As much of text S, from character K on, as there is room for: where the
;;; next one starts.
(cl:defun prim.buffer-put-text (buffer s k)
  (cl:declare (cl:fixnum k))
  (with-text-speed
    (with-bounds (v start end) s
      (cl:let ((n (cl:min (cl:- (cl:- end start) k)
			  (cl:- (buffer-limit buffer) (buffer-fill buffer)))))
	(cl:declare (cl:fixnum n))
	(writing-to (buffer n) (b i)
	  (cl:replace b v :start1 i :start2 (cl:+ start k) :end2 (cl:+ start k n)))
	(cl:+ k n)))))

;;; What BUFFER holds; it is then empty, and LIMIT its limit.
(cl:defun prim.buffer-take (buffer limit)
  (cl:let* ((chars (buffer-chars buffer)) (fill (buffer-fill buffer)))
    (cl:setf (buffer-chars buffer) (new-text (cl:min limit (cl:length chars)))
	     (buffer-fill buffer) 0
	     (buffer-limit buffer) limit)
    (cl:if (cl:eql fill (cl:length chars)) chars (cl:subseq chars 0 fill))))

;;; Bytes in memory (Foreign's Ptr): the N bytes at P, and B's bytes put
;;; there.

(cl:defun prim.bytes-at (p n)
  (cl:declare (cl:fixnum n))
  (cl:let ((b (new-text (cl:max n 0))))
    (cl:declare (text b))
    (cl:dotimes (i (cl:length b) b)
      (cl:setf (cl:schar b i) (cl:code-char (cffi:mem-aref p :uint8 i))))))

(cl:defun prim.bytes-to-memory (b p)
  (with-bounds (v start end) b
    (cl:dotimes (i (cl:the cl:fixnum (cl:- end start)) 0)
      (cl:setf (cffi:mem-aref p :uint8 i)
	       (cl:logand 255 (cl:char-code (cl:schar v (cl:+ start i))))))))

;;; The bytes at P before the first 0.
(cl:defun prim.c-string-bytes (p)
  (prim.bytes-at p (cffi:foreign-funcall "strlen" :pointer p :size)))

;;; System.IO's hPutBuf and hGetBuf: N bytes between memory at P and a
;;; handle, as they are, whatever the handle's encoding.  hGetBuf gives how
;;; many it read, less than N only at the end of the input.

(cl:defun prim.h-put-buf (h p n)
  (prim.bytes-h-put-str h (prim.bytes-at p n)))

(cl:defun prim.h-get-buf (h p n)
  (cl:let ((b (prim.bytes-h-get h n 0)))
    (prim.bytes-to-memory b p)
    (prim.text-length b)))
