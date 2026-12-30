-- Control.Concurrent (base).  A forked thread is a host thread
-- (bordeaux-threads: src/base/concurrent-runtime.lisp), and the main
-- thread's end ends the program, as with GHC's threaded runtime.  An
-- exception that escapes a thread is reported on stderr (not ThreadKilled
-- and that nothing can wake it).
module Control.Concurrent (
    ThreadId, myThreadId, forkIO, forkFinally, forkIOWithUnmask, forkOS,
    forkOSWithUnmask, forkOnWithUnmask,
    forkOn, killThread, throwTo, yield, threadDelay, getNumCapabilities,
    threadWaitRead, threadWaitWrite, threadWaitReadSTM, threadWaitWriteSTM,
    setNumCapabilities, rtsSupportsBoundThreads, isCurrentThreadBound,
    runInBoundThread, runInUnboundThread,
    threadCapability, mkWeakThreadId,
    module Control.Concurrent.MVar, module Control.Concurrent.Chan,
    module Control.Concurrent.QSem, module Control.Concurrent.QSemN
  ) where

import Control.Concurrent.MVar
import Control.Concurrent.Chan
import Control.Concurrent.QSem
import Control.Concurrent.QSemN
import STMBase (STM, atomically, retry, throwSTM, newTVarIO, readTVar, writeTVar)
import Control.Exception (SomeException, AsyncException(ThreadKilled), try,
                          BlockedIndefinitelyOnMVar(..), BlockedIndefinitelyOnSTM(..),
                          throwTo, fromException, mask, mask_, bracket_)
import System (getProgName)
import System.IO (hPutStrLn, stderr)
import ParallelPrims (primNumCapabilities)
import ConcurrentPrims (primForkThread, primThreadDelay, primYield,
                        primIsBound, primSetBound, primSetCapability,
                        primGetCapability)
import System.Posix.Types (Fd(..))
import BasePrims (primWaitFd)
import ConcurrentBase (ThreadId(..), myThreadId, withMaskState)
import System.Mem.Weak (Weak, mkWeakPtr)

forkIO :: IO () -> IO ThreadId
forkIO act = fmap ThreadId (primForkThread (try act >>= report))
  where
    report (Left e)
      | Just ThreadKilled <- fromException e = return ()
      | Just BlockedIndefinitelyOnMVar <- fromException e = return ()
      | Just BlockedIndefinitelyOnSTM <- fromException e = return ()
      | otherwise = do name <- getProgName
                       hPutStrLn stderr (name ++ ": " ++ show (e :: SomeException))
    report (Right ()) = return ()

forkFinally :: IO a -> (Either SomeException a -> IO ()) -> IO ThreadId
forkFinally act fin = mask $ \restore -> forkIO (try (restore act) >>= fin)

-- (the new thread starts in its parent's masking state, here masked;
-- unmask unmasks, as base's unsafeUnmask)
forkIOWithUnmask :: ((forall a . IO a -> IO a) -> IO ()) -> IO ThreadId
forkIOWithUnmask f = mask_ (forkIO (f (withMaskState 0)))

forkOSWithUnmask :: ((forall a . IO a -> IO a) -> IO ()) -> IO ThreadId
forkOSWithUnmask f = mask_ (forkOS (f (withMaskState 0)))

forkOnWithUnmask :: Int -> ((forall a . IO a -> IO a) -> IO ()) -> IO ThreadId
forkOnWithUnmask n f = mask_ (forkOn n (f (withMaskState 0)))

forkOS :: IO () -> IO ThreadId
forkOS act = forkIO (primSetBound True >> act)

forkOn :: Int -> IO () -> IO ThreadId
forkOn n act = do
  t@(ThreadId i) <- forkIO act
  primSetCapability i n
  return t

killThread :: ThreadId -> IO ()
killThread t = throwTo t ThreadKilled

yield :: IO ()
yield = primYield

-- microseconds
threadDelay :: Int -> IO ()
threadDelay = primThreadDelay

-- +RTS -N's (Control.Parallel's sparks use them; threads still run one
-- at a time)
getNumCapabilities :: IO Int
getNumCapabilities = primNumCapabilities

setNumCapabilities :: Int -> IO ()
setNumCapabilities _ = return ()

rtsSupportsBoundThreads :: Bool
rtsSupportsBoundThreads = True

isCurrentThreadBound :: IO Bool
isCurrentThreadBound = primIsBound

-- (every thread is a host thread here: the action runs where it is)
runInBoundThread, runInUnboundThread :: IO a -> IO a
runInBoundThread = withBound True
runInUnboundThread = withBound False

withBound :: Bool -> IO a -> IO a
withBound b act = do
  old <- primIsBound
  if old == b then act else bracket_ (primSetBound b) (primSetBound old) act

-- the capability forkOn asked for, among those there are
threadCapability :: ThreadId -> IO (Int, Bool)
threadCapability (ThreadId i) = do
  n <- primGetCapability i
  caps <- getNumCapabilities
  return (if n < 0 then (0, False) else (n `mod` max 1 caps, True))

mkWeakThreadId :: ThreadId -> IO (Weak ThreadId)
mkWeakThreadId t = mkWeakPtr t Nothing

-- | Block until the descriptor can be read, or written (network's
-- non-blocking sockets wait here); other threads run meanwhile.
threadWaitRead, threadWaitWrite :: Fd -> IO ()
threadWaitRead (Fd n) = primWaitFd (fromIntegral n) True
threadWaitWrite (Fd n) = primWaitFd (fromIntegral n) False

-- an STM action that waits until the descriptor is ready, and one that
-- gives the waiting up
threadWaitReadSTM, threadWaitWriteSTM :: Fd -> IO (STM (), IO ())
threadWaitReadSTM = waitSTM threadWaitRead
threadWaitWriteSTM = waitSTM threadWaitWrite

waitSTM :: (Fd -> IO ()) -> Fd -> IO (STM (), IO ())
waitSTM wait fd = do
  v <- newTVarIO Nothing
  t <- mask_ $ forkIO $ do
    r <- try (withMaskState 0 (wait fd))
    atomically (writeTVar v (Just r))
  let ready = readTVar v >>= \r -> case r of
        Nothing -> retry
        Just (Right ()) -> return ()
        Just (Left e) -> throwSTM (e :: SomeException)
  return (ready, killThread t)
