;;; image.lisp -- build the yale-haskell executable on SBCL with ASDF:
;;; program-op on yale-haskell/executable (yale-haskell.asd).  Run from
;;; the top of the source tree, with $YALE_HASKELL_DIALECT naming the
;;; dialect and $YALE_HASKELL_EXECUTABLE the output (see the Makefile).
;;; Other Lisps use launcher.lisp.

(require :asdf)

;;; ASDF otherwise sends compiled Lisp files to ~/.cache/common-lisp. Keep
;;; image-build artifacts with the rest of this checkout's build products so
;;; `make clean` also gives the next build a cold ASDF cache.
(asdf:initialize-output-translations
 `(:output-translations :ignore-inherited-configuration
   (,(merge-pathnames "**/*.*" (uiop:getcwd))
    ,(merge-pathnames (format nil "build/~a/asdf-cache/**/*.*"
                              (or (uiop:getenv "YALE_HASKELL_BUILD_NAME") "sbcl"))
                      (uiop:getcwd)))))

;;; This tree's systems, and the libraries ocicl installed into ocicl/.
(asdf:initialize-source-registry
 `(:source-registry (:directory ,(uiop:getcwd))
                    (:tree ,(merge-pathnames "ocicl/" (uiop:getcwd)))
                    :inherit-configuration))

;;; program-op loads the system, then saves the image and exits.
(asdf:make :yale-haskell/executable)
