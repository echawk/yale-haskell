-- System.Posix.Error (unix): errno raised with a path.
module System.Posix.Error (
    throwErrnoPath, throwErrnoPathIf, throwErrnoPathIf_, throwErrnoPathIfNull,
    throwErrnoPathIfMinus1, throwErrnoPathIfMinus1_
  ) where

import Foreign.C.Error
import Foreign.Ptr (Ptr)
