-- System.Mem (base): the garbage collector (SBCL's) on request, and a
-- thread's allocation counter.  The counter is what was last set: the
-- host does not count a thread's allocation, so no limit is reached.
module System.Mem (
    performGC, performMajorGC, performMinorGC,
    setAllocationCounter, getAllocationCounter,
    enableAllocationLimit, disableAllocationLimit
  ) where

import Data.Int (Int64)
import Data.IORef
import System.IO.Unsafe (unsafePerformIO)

performGC, performMajorGC, performMinorGC :: IO ()
performGC = return ()
performMajorGC = return ()
performMinorGC = return ()

counter :: IORef Int64
counter = unsafePerformIO (newIORef 0)
{-# NOINLINE counter #-}

setAllocationCounter :: Int64 -> IO ()
setAllocationCounter = writeIORef counter

getAllocationCounter :: IO Int64
getAllocationCounter = readIORef counter

enableAllocationLimit, disableAllocationLimit :: IO ()
enableAllocationLimit = return ()
disableAllocationLimit = return ()
