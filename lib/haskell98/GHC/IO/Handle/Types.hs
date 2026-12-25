-- GHC.IO.Handle.Types (base): the handle's type and modes (its fields
-- are the runtime's own).
module GHC.IO.Handle.Types (
    Handle, BufferMode(..), Newline(..), NewlineMode(..), nativeNewline,
    nativeNewlineMode, universalNewlineMode, noNewlineTranslation, showHandle
  ) where

import System.IO

showHandle :: FilePath -> String -> String
showHandle file = showString "{handle: " . showString file . showString "}"
