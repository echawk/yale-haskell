-- GHC.Profiling (base): these control a profiled program's timers; there
-- are none here.
module GHC.Profiling (
    startProfTimer, stopProfTimer, startHeapProfTimer, stopHeapProfTimer,
    requestHeapCensus
  ) where

startProfTimer, stopProfTimer, startHeapProfTimer, stopHeapProfTimer, requestHeapCensus :: IO ()
startProfTimer = return ()
stopProfTimer = return ()
startHeapProfTimer = return ()
stopHeapProfTimer = return ()
requestHeapCensus = return ()
