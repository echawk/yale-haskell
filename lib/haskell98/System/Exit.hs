-- System.Exit: the Haskell 2010 library module (Report 2010, Part II), for Yale
-- Haskell's Haskell 98 dialect.  It re-exports the Haskell 98 module System
-- and the Prelude names the 2010 Report lists, plus what 2010 added.
module System.Exit (
    ExitCode(ExitSuccess, ExitFailure), exitWith, exitFailure, exitSuccess,
    die
  ) where

import System
import IO (hPutStrLn, stderr)

exitSuccess :: IO a
exitSuccess = exitWith ExitSuccess

-- base's: the message on standard error, then exit code 1
die :: String -> IO a
die err = hPutStrLn stderr err >> exitFailure
