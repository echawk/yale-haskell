-- GHC.Conc (base): the capabilities are +RTS -N's; par and pseq are
-- Control.Parallel's; STM and TVar are stm's (Control.Monad.STM,
-- Control.Concurrent.STM), as base defines them here.
module GHC.Conc (numCapabilities, getNumCapabilities, setNumCapabilities,
                 getNumProcessors, pseq, par, labelThread, listThreads,
                 ThreadStatus(..), BlockReason(..), threadStatus,
                 STM, atomically, retry, orElse, throwSTM, catchSTM,
                 unsafeIOToSTM, TVar, newTVar, newTVarIO, readTVar,
                 readTVarIO, writeTVar, closeFdWith, threadWaitReadSTM, threadWaitWriteSTM,
                 getAllocationCounter, setAllocationCounter,
                 enableAllocationLimit, disableAllocationLimit,
                 ThreadId(..), forkIO, forkIOWithUnmask, forkOn,
                 forkOnWithUnmask, killThread, throwTo, myThreadId, yield,
                 threadDelay, threadWaitRead, threadWaitWrite,
                 threadCapability, mkWeakThreadId, registerDelay, withMVar) where

import Control.Concurrent
import Control.Monad.STM
import STMBase (unsafeIOToSTM)
import Control.Concurrent.STM (TVar, newTVar, newTVarIO, readTVar, readTVarIO, writeTVar, registerDelay)
import Control.Parallel (par, pseq)
import ConcurrentBase (ThreadId(..))
import ConcurrentPrims (primThreadStatus, primNextThread)
import System.IO.Unsafe (unsafePerformIO)
import System.Posix.Types (Fd(..))
import Data.Int (Int64)

numCapabilities :: Int
numCapabilities = unsafePerformIO getNumCapabilities

getNumProcessors :: IO Int
getNumProcessors = return 1


-- | A name for the thread in GHC's debugging output; none here.
labelThread :: ThreadId -> String -> IO ()
labelThread _ _ = return ()

data BlockReason
  = BlockedOnMVar | BlockedOnBlackHole | BlockedOnException | BlockedOnSTM
  | BlockedOnForeignCall | BlockedOnOther
  deriving (Eq, Ord, Show)

data ThreadStatus
  = ThreadRunning | ThreadFinished | ThreadBlocked BlockReason | ThreadDied
  deriving (Eq, Ord, Show)

-- | A thread in threadDelay is BlockedOnMVar, as in GHC's threaded runtime.
threadStatus :: ThreadId -> IO ThreadStatus
threadStatus (ThreadId i) = fmap status (primThreadStatus i)
  where
    status 0 = ThreadRunning
    status 1 = ThreadFinished
    status 2 = ThreadBlocked BlockedOnMVar
    status 3 = ThreadBlocked BlockedOnSTM
    status _ = ThreadBlocked BlockedOnException

-- | The threads that have not finished.
listThreads :: IO [ThreadId]
listThreads = from 0
  where
    from i = do
      n <- primNextThread i
      if n < 0 then return [] else fmap (ThreadId n :) (from n)

-- | Close a descriptor with the given action; no thread waits on it.
closeFdWith :: (Fd -> IO ()) -> Fd -> IO ()
closeFdWith close fd = close fd

-- The allocation counter (GHC's per-thread bytes left): Yale Haskell
-- counts none, so it is 0, and a limit is never reached.
getAllocationCounter :: IO Int64
getAllocationCounter = return 0

setAllocationCounter :: Int64 -> IO ()
setAllocationCounter _ = return ()

enableAllocationLimit, disableAllocationLimit :: IO ()
enableAllocationLimit = return ()
disableAllocationLimit = return ()
