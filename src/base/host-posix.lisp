;;; host-posix.lisp -- the POSIX calls the runtime makes (posix-runtime.lisp
;;; here, system-prims.mumble in src/runtime), for Lisps other than SBCL,
;;; whose sb-posix it stands in for: a package of that name exporting the
;;; same functions, over CFFI.  Plain CL; loaded only where CFFI works
;;; (feature :yale-cffi).
;;;
;;; A failed call signals SB-POSIX:SYSCALL-ERROR (MUMBLE-USER's
;;; host-syscall-error, src/runtime/io-errors.mumble) with errno.
;;;
;;; The numbers (flags, structure offsets) are those of Linux on x86-64 and
;;; arm64 and of macOS; for another system, extend by-system's uses.

(cl:in-package "CL-USER")

(cl:eval-when (:compile-toplevel :load-toplevel :execute)
  (cl:unless (cl:find-package "SB-POSIX")
    (cl:make-package "SB-POSIX" :use '())))

(cl:defpackage "YALE-HOST-POSIX"
  (:use "COMMON-LISP"))
(cl:in-package "YALE-HOST-POSIX")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defmacro by-system (&key linux linux-arm64 darwin)
    "The value for the system this is compiled on."
    (declare (ignorable linux linux-arm64 darwin))
    #+darwin darwin
    #+(and (not darwin) (or arm64 aarch64)) (or linux-arm64 linux)
    #+(and (not darwin) (not (or arm64 aarch64))) linux)

  (defun posix-name (name)
    (intern (string name) "SB-POSIX")))

(defmacro define-exported (name lambda-list &body body)
  `(progn
     (eval-when (:compile-toplevel :load-toplevel :execute)
       (export ',name "SB-POSIX"))
     (defun ,name ,lambda-list ,@body)))

(defun errno ()
  (cffi:mem-ref #+(or darwin freebsd) (cffi:foreign-funcall "__error" :pointer)
                #+openbsd (cffi:foreign-funcall "__errno" :pointer)
                #-(or darwin freebsd openbsd)
                (cffi:foreign-funcall "__errno_location" :pointer)
                :int))

(defun check (result)
  (if (eql result -1)
      (error 'mumble-user::host-syscall-error :errno (errno))
      result))

;;; (define-call (name "c_name") (arg type) ...): a call answering an int,
;;; -1 for failure.
(defmacro define-call ((name c-name) &rest args)
  (let ((f (posix-name name)))
    `(define-exported ,f ,(mapcar #'first args)
       (check (cffi:foreign-funcall ,c-name
                                    ,@(loop for (arg type) in args append (list type arg))
                                    :int)))))

(defmacro define-constants (&rest names-and-values)
  `(progn
     ,@(loop for (name value) on names-and-values by #'cddr
             collect `(eval-when (:compile-toplevel :load-toplevel :execute)
                        (export ',(posix-name name) "SB-POSIX"))
             collect `(defparameter ,(posix-name name) ,value))))

;;; mode_t is 16 bits on macOS, but passed as an int everywhere.
(define-call (chmod "chmod") (path :string) (mode :unsigned-int))
(define-call (fchmod "fchmod") (fd :int) (mode :unsigned-int))
(define-call (mkdir "mkdir") (path :string) (mode :unsigned-int))
(define-call (rmdir "rmdir") (path :string))
(define-call (link "link") (old :string) (new :string))
(define-call (symlink "symlink") (old :string) (new :string))
(define-call (rename "rename") (old :string) (new :string))
(define-call (unlink "unlink") (path :string))
(define-call (mkfifo "mkfifo") (path :string) (mode :unsigned-int))
(define-call (chown "chown") (path :string) (uid :unsigned-int) (gid :unsigned-int))
(define-call (lchown "lchown") (path :string) (uid :unsigned-int) (gid :unsigned-int))
(define-call (fchown "fchown") (fd :int) (uid :unsigned-int) (gid :unsigned-int))
(define-call (truncate "truncate") (path :string) (size :int64))
(define-call (ftruncate "ftruncate") (fd :int) (size :int64))
(define-call (access "access") (path :string) (mode :int))
(define-call (umask "umask") (mask :unsigned-int))
(define-call (close "close") (fd :int))
(define-call (dup "dup") (fd :int))
(define-call (dup2 "dup2") (old :int) (new :int))
(define-call (kill "kill") (pid :int) (signal :int))
(define-call (getpid "getpid"))
(define-call (chdir "chdir") (path :string))
(define-call (isatty "isatty") (fd :int))
#+linux
(define-call (mknod "mknod") (path :string) (mode :unsigned-int) (dev :uint64))
#-linux
(define-call (mknod "mknod") (path :string) (mode :unsigned-int) (dev :int))

(define-constants
  "R-OK" 4 "W-OK" 2 "X-OK" 1
  "S-IFMT" #o170000 "S-IFREG" #o100000 "S-IFDIR" #o040000 "S-IFLNK" #o120000
  "S-IFIFO" #o010000 "S-IFBLK" #o060000 "S-IFCHR" #o020000 "S-IFSOCK" #o140000
  "O-RDONLY" 0 "O-WRONLY" 1 "O-RDWR" 2
  "O-CREAT" (by-system :linux #o100 :darwin #x200)
  "O-EXCL" (by-system :linux #o200 :darwin #x800)
  "O-NOCTTY" (by-system :linux #o400 :darwin #x20000)
  "O-TRUNC" (by-system :linux #o1000 :darwin #x400)
  "O-APPEND" (by-system :linux #o2000 :darwin 8)
  "O-NONBLOCK" (by-system :linux #o4000 :darwin 4)
  "O-SYNC" (by-system :linux #o4010000 :darwin #x80)
  "F-GETFD" 1 "F-SETFD" 2 "F-GETFL" 3 "F-SETFL" 4)

;;; open and fcntl take their last argument as C's variable arguments
;;; (passed otherwise than fixed ones on macOS's arm64).
(define-exported sb-posix::open (path flags &optional (mode 0))
  (check (cffi:foreign-funcall-varargs "open" (:string path :int flags)
                                       :unsigned-int mode :int)))
(define-exported sb-posix::fcntl (fd command &optional (arg 0))
  (check (cffi:foreign-funcall-varargs "fcntl" (:int fd :int command) :long arg :int)))

(define-exported sb-posix::read (fd pointer n)
  (check (cffi:foreign-funcall "read" :int fd :pointer pointer :unsigned-long n :long)))
(define-exported sb-posix::write (fd pointer n)
  (check (cffi:foreign-funcall "write" :int fd :pointer pointer :unsigned-long n :long)))

(define-exported sb-posix::pathconf (path name)
  (check (cffi:foreign-funcall "pathconf" :string path :int name :long)))
(define-exported sb-posix::fpathconf (fd name)
  (check (cffi:foreign-funcall "fpathconf" :int fd :int name :long)))

(define-exported sb-posix::strerror (errno)
  (cffi:foreign-funcall "strerror" :int errno :string))

;;; The read and write ends' descriptors.
(define-exported sb-posix::pipe ()
  (cffi:with-foreign-object (fds :int 2)
    (check (cffi:foreign-funcall "pipe" :pointer fds :int))
    (cl:values (cffi:mem-aref fds :int 0) (cffi:mem-aref fds :int 1))))

;;; Wait until FD can be read or written: poll, with one pollfd (an int and
;;; two shorts; POLLIN is 1 and POLLOUT 4), begun again when a signal
;;; interrupts it (EINTR is 4).
(define-exported sb-posix::wait-fd (fd read?)
  (cffi:with-foreign-object (p :int32 2)
    (loop
      (setf (cffi:mem-ref p :int32 0) fd
            (cffi:mem-ref p :int16 4) (if read? 1 4)
            (cffi:mem-ref p :int16 6) 0)
      (let ((n (cffi:foreign-funcall "poll" :pointer p :unsigned-long 1 :int 1000 :int)))
        (cond ((plusp n) (return t))
              ((and (minusp n) (/= (errno) 4)) (check n)))))))

;;; ------------------------------------------------------------------
;;; Strings answered in a buffer

(define-exported sb-posix::readlink (path)
  (cffi:with-foreign-object (buf :char 4097)
    (let ((n (check (cffi:foreign-funcall "readlink" :string path :pointer buf
                                                     :unsigned-long 4096 :long))))
      (setf (cffi:mem-aref buf :char n) 0)
      (cffi:foreign-string-to-lisp buf))))

(define-exported sb-posix::getcwd ()
  (cffi:with-foreign-object (buf :char 4097)
    (if (cffi:null-pointer-p (cffi:foreign-funcall "getcwd" :pointer buf
                                                            :unsigned-long 4096 :pointer))
        (check -1)
        (cffi:foreign-string-to-lisp buf))))

(define-exported sb-posix::mkstemp (template)
  (cffi:with-foreign-string (buf template)
    (let ((fd (check (cffi:foreign-funcall "mkstemp" :pointer buf :int))))
      (cl:values fd (cffi:foreign-string-to-lisp buf)))))

;;; ------------------------------------------------------------------
;;; File status: a vector of the fields, in this order.

(eval-when (:compile-toplevel :load-toplevel :execute)
 (defparameter *stat-fields*
  '(("STAT-MODE" :linux (:uint32 24) :linux-arm64 (:uint32 16) :darwin (:uint16 4))
    ("STAT-SIZE" :linux (:int64 48) :darwin (:int64 96))
    ("STAT-MTIME" :linux (:int64 88) :darwin (:int64 48))
    ("STAT-ATIME" :linux (:int64 72) :darwin (:int64 32))
    ("STAT-CTIME" :linux (:int64 104) :darwin (:int64 64))
    ("STAT-DEV" :linux (:uint64 0) :darwin (:int32 0))
    ("STAT-INO" :linux (:uint64 8) :darwin (:uint64 8))
    ("STAT-NLINK" :linux (:uint64 16) :linux-arm64 (:uint32 20) :darwin (:uint16 6))
    ("STAT-UID" :linux (:uint32 28) :linux-arm64 (:uint32 24) :darwin (:uint32 16))
    ("STAT-GID" :linux (:uint32 32) :linux-arm64 (:uint32 28) :darwin (:uint32 20))
    ("STAT-RDEV" :linux (:uint64 40) :linux-arm64 (:uint64 32) :darwin (:int32 24)))))

(macrolet ((define-accessors ()
             `(progn
                ,@(loop for (name) in *stat-fields* and i from 0
                        collect `(define-exported ,(posix-name name) (st) (svref st ,i))))))
  (define-accessors))

(defun stat-vector (buffer)
  (map 'simple-vector
       (lambda (field)
         (destructuring-bind (type offset)
             (macroexpand-1 `(by-system ,@(rest field)))
           (cffi:mem-ref buffer type offset)))
       *stat-fields*))

;;; macOS on x86-64 keeps the calls with 64-bit inode numbers under other
;;; names; a C library before glibc 2.33 has only __xstat and its kin.
(macrolet ((define-stat (name c-name arg type)
             `(define-exported ,(posix-name name) (,arg)
                (cffi:with-foreign-object (buf :uint8 256)
                  #+(and darwin x86-64)
                  (check (cffi:foreign-funcall ,(concatenate 'string c-name "$INODE64")
                                               ,type ,arg :pointer buf :int))
                  #-(and darwin x86-64)
                  (check
                   (if (cffi:foreign-symbol-pointer ,c-name)
                       (cffi:foreign-funcall-pointer
                        (cffi:foreign-symbol-pointer ,c-name) ()
                        ,type ,arg :pointer buf :int)
                       (cffi:foreign-funcall-pointer
                        (cffi:foreign-symbol-pointer ,(concatenate 'string "__x" c-name)) ()
                        :int (by-system :linux 1 :linux-arm64 0 :darwin 0)
                        ,type ,arg :pointer buf :int)))
                  (stat-vector buf)))))
  (define-stat "STAT" "stat" path :string)
  (define-stat "LSTAT" "lstat" path :string)
  (define-stat "FSTAT" "fstat" fd :int))

;;; utimes: the access and modification times in seconds (a real)
(define-exported sb-posix::utimes (path atime mtime)
  (cffi:with-foreign-object (times :int64 4)
    (loop for time in (list atime mtime) and i from 0 by 2
          do (multiple-value-bind (sec rest) (floor time)
               (setf (cffi:mem-aref times :int64 i) sec
                     (cffi:mem-aref times :int64 (1+ i)) (floor (* rest 1000000)))))
    (check (cffi:foreign-funcall "utimes" :string path :pointer times :int))))

;;; ------------------------------------------------------------------
;;; Time

(define-exported sb-posix::time ()
  (cffi:foreign-funcall "time" :pointer (cffi:null-pointer) :int64))

(define-exported sb-posix::gettimeofday ()
  "Seconds since 1970 and microseconds."
  (cffi:with-foreign-object (tv :int64 2)
    (check (cffi:foreign-funcall "gettimeofday" :pointer tv
                                                :pointer (cffi:null-pointer) :int))
    (values (cffi:mem-ref tv :int64 0) (cffi:mem-ref tv :int32 8))))

(define-exported sb-posix::time-zone-name (secs)
  "The local time zone's abbreviation at Unix time SECS (strftime's %Z)."
  (cffi:with-foreign-objects ((time :int64) (tm :uint8 128) (buf :char 64))
    (setf (cffi:mem-ref time :int64) secs)
    (cffi:foreign-funcall "localtime_r" :pointer time :pointer tm :pointer)
    (let ((n (cffi:foreign-funcall "strftime" :pointer buf :unsigned-long 63
                                              :string "%Z" :pointer tm :unsigned-long)))
      (setf (cffi:mem-aref buf :char n) 0)
      (cffi:foreign-string-to-lisp buf))))

;;; ------------------------------------------------------------------
;;; Directories, processes

(define-exported sb-posix::directory-names (path)
  "The names in directory PATH, . and .. included, in no order."
  (let ((dir (cffi:foreign-funcall "opendir" :string path :pointer)))
    (when (cffi:null-pointer-p dir) (check -1))
    (unwind-protect
         (loop for entry = (cffi:foreign-funcall "readdir" :pointer dir :pointer)
               until (cffi:null-pointer-p entry)
               collect (cffi:foreign-string-to-lisp
                        (cffi:inc-pointer entry (by-system :linux 19 :darwin 21))))
      (cffi:foreign-funcall "closedir" :pointer dir :int))))

(define-exported sb-posix::system (command)
  "Run COMMAND in the shell with our standard streams: its exit status, or
128 and the number of the signal that ended it, as the shell gives."
  (let ((status (check (cffi:foreign-funcall "system" :string command :int))))
    (if (zerop (logand status 127))
        (ldb (byte 8 8) status)
        (+ 128 (logand status 127)))))

(eval-when (:compile-toplevel :load-toplevel :execute)
  (export (intern "SYSCALL-ERROR" "SB-POSIX") "SB-POSIX"))
(deftype sb-posix:syscall-error () 'mumble-user::host-syscall-error)
(define-exported sb-posix::syscall-errno (c) (mumble-user::host-syscall-error-errno c))

(setf mumble-user::*host-posix?* t)
