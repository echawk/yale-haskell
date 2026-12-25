-- GHC.IO.Handle.Text (base): reading and writing through a handle.
module GHC.IO.Handle.Text (
    hWaitForInput, hGetChar, hGetLine, hGetContents, hGetContents',
    hPutChar, hPutStr, hPutStrLn, hGetBuf, hGetBufSome, hGetBufNonBlocking,
    hPutBuf, hPutBufNonBlocking
  ) where

import System.IO
