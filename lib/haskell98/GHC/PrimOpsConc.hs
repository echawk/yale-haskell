{-# LANGUAGE MagicHash, UnboxedTuples, PatternSynonyms, ViewPatterns #-}
-- GHC.PrimOpsConc: GHC.Exts' primops for exceptions, masking, threads,
-- STM, sparks and prefetching: the State# functions of the library's own
-- operations (GHC.IO's unIO).
module GHC.PrimOpsConc (
    catch#, raise#, raiseUnderflow#, raiseOverflow#, raiseDivZero#, raiseIO#,
    maskAsyncExceptions#, maskUninterruptible#, unmaskAsyncExceptions#,
    getMaskingState#,
    TVar#, STM(STM), atomically#, retry#, catchRetry#, catchSTM#, newTVar#,
    readTVar#, readTVarIO#, writeTVar#, sameTVar#,
    delay#, waitRead#, waitWrite#,
    ThreadId#, fork#, forkOn#, killThread#, yield#, myThreadId#, labelThread#,
    isCurrentThreadBound#,
    par#, spark#, numSparks#,
    traceEvent#, traceMarker#, traceBinaryEvent#, setThreadAllocationCounter#,
    prefetchByteArray0#, prefetchByteArray1#, prefetchByteArray2#, prefetchByteArray3#,
    prefetchMutableByteArray0#, prefetchMutableByteArray1#,
    prefetchMutableByteArray2#, prefetchMutableByteArray3#,
    prefetchAddr0#, prefetchAddr1#, prefetchAddr2#, prefetchAddr3#,
    prefetchValue0#, prefetchValue1#, prefetchValue2#, prefetchValue3#
  ) where

import Prelude hiding (catch)
import GHC.PrimOps
import GHC.IO (IO(IO), unIO)
import Control.Exception (SomeException, ArithException(..), MaskingState(..),
                          catch, throw, throwIO, throwTo, toException,
                          getMaskingState)
import ConcurrentBase (ThreadId(..), myThreadId, withMaskState)
import Control.Concurrent (forkIO, forkOn, threadDelay, threadWaitRead,
                           threadWaitWrite, yield)
import System.Posix.Types (Fd(..))
import STMBase (TVar, STM, stmState, stateSTM)
import qualified STMBase as S
import ParallelPrims (primPar)
import Unsafe.Coerce (unsafeCoerce)

type RW = State# RealWorld

-- an action for its effect
effect :: IO a -> RW -> RW
effect io s = case unIO io s of (# s1, _ #) -> s1

-- (an exception is a SomeException for them all; the argument's type is any)
raise# :: a -> b
raise# e = throw (unsafeCoerce e :: SomeException)

raiseIO# :: a -> RW -> (# RW, b #)
raiseIO# e = unIO (throwIO (unsafeCoerce e :: SomeException))

raiseUnderflow#, raiseOverflow#, raiseDivZero# :: (# #) -> b
raiseUnderflow# _ = throw Underflow
raiseOverflow# _ = throw Overflow
raiseDivZero# _ = throw DivideByZero

catch# :: (RW -> (# RW, a #)) -> (b -> RW -> (# RW, a #)) -> RW -> (# RW, a #)
catch# io h = unIO (IO io `catch` \e -> IO (h (unsafeCoerce (e :: SomeException))))

maskAsyncExceptions#, maskUninterruptible#, unmaskAsyncExceptions#
  :: (RW -> (# RW, a #)) -> RW -> (# RW, a #)
maskAsyncExceptions# io = unIO (withMaskState 1 (IO io))
maskUninterruptible# io = unIO (withMaskState 2 (IO io))
unmaskAsyncExceptions# io = unIO (withMaskState 0 (IO io))

-- (0 unmasked, 1 uninterruptibly masked, 2 interruptibly)
getMaskingState# :: RW -> (# RW, Int #)
getMaskingState# = unIO (fmap code getMaskingState)
  where code m = case m of
          Unmasked -> 0
          MaskedUninterruptible -> 1
          MaskedInterruptible -> 2

-- STM's representation: a function of the State# token, run inside a
-- transaction (STMBase keeps the running transaction's log)
pattern STM :: (RW -> (# RW, a #)) -> STM a
pattern STM m <- ((unIO . stmState) -> m)
  where STM m = stateSTM (IO m)

type TVar# s a = TVar a

atomically# :: (RW -> (# RW, a #)) -> RW -> (# RW, a #)
atomically# m = unIO (S.atomically (STM m))

retry# :: RW -> (# RW, a #)
retry# = unIO (stmState S.retry)

catchRetry# :: (RW -> (# RW, a #)) -> (RW -> (# RW, a #)) -> RW -> (# RW, a #)
catchRetry# a b = unIO (stmState (S.orElse (STM a) (STM b)))

catchSTM# :: (RW -> (# RW, a #)) -> (b -> RW -> (# RW, a #)) -> RW -> (# RW, a #)
catchSTM# a h = unIO (stmState (S.catchSTM (STM a) (\e -> STM (h (unsafeCoerce (e :: SomeException))))))

newTVar# :: a -> State# s -> (# State# s, TVar# s a #)
newTVar# x s = unsafeCoerce (unIO (S.newTVarIO x) (unsafeCoerce s))

readTVar#, readTVarIO# :: TVar# s a -> State# s -> (# State# s, a #)
readTVar# v s = unsafeCoerce (unIO (S.readTVarIO v) (unsafeCoerce s))
readTVarIO# = readTVar#

writeTVar# :: TVar# s a -> a -> State# s -> State# s
writeTVar# v x s = unsafeCoerce (effect (stmState (S.writeTVar v x)) (unsafeCoerce s))

sameTVar# :: TVar# s a -> TVar# s a -> Int
sameTVar# a b = if a == b then 1 else 0

delay#, waitRead#, waitWrite# :: Int -> State# s -> State# s
delay# n s = unsafeCoerce (effect (threadDelay n) (unsafeCoerce s))
waitRead# fd s = unsafeCoerce (effect (threadWaitRead (Fd (fromIntegral fd))) (unsafeCoerce s))
waitWrite# fd s = unsafeCoerce (effect (threadWaitWrite (Fd (fromIntegral fd))) (unsafeCoerce s))

-- (ThreadId's argument: ConcurrentBase)
type ThreadId# = Int

threadNumber :: IO ThreadId -> RW -> (# RW, ThreadId# #)
threadNumber = unIO . fmap (\(ThreadId n) -> n)

fork# :: (RW -> (# RW, a #)) -> RW -> (# RW, ThreadId# #)
fork# io = threadNumber (forkIO (IO io >> return ()))

forkOn# :: Int -> (RW -> (# RW, a #)) -> RW -> (# RW, ThreadId# #)
forkOn# n io = threadNumber (forkOn n (IO io >> return ()))

killThread# :: ThreadId# -> a -> RW -> RW
killThread# t e = effect (throwTo (ThreadId t) (unsafeCoerce e :: SomeException))

yield# :: RW -> RW
yield# = effect yield

myThreadId# :: RW -> (# RW, ThreadId# #)
myThreadId# = threadNumber myThreadId

labelThread# :: ThreadId# -> ByteArray# -> RW -> RW
labelThread# _ _ s = s

isCurrentThreadBound# :: RW -> (# RW, Int #)
isCurrentThreadBound# = unIO (fmap (\(ThreadId n) -> if n == 1 then 1 else 0) myThreadId)

par# :: a -> Int
par# a = primPar a 1

spark# :: a -> State# s -> (# State# s, a #)
spark# a s = primPar a (# s, a #)

numSparks# :: State# s -> (# State# s, Int #)
numSparks# s = (# s, 0 #)

-- there is no event log
traceEvent#, traceMarker# :: Addr# -> State# s -> State# s
traceEvent# _ s = s
traceMarker# _ s = s
traceBinaryEvent# :: Addr# -> Int -> State# s -> State# s
traceBinaryEvent# _ _ s = s

setThreadAllocationCounter# :: Int -> RW -> RW
setThreadAllocationCounter# _ s = s

-- hints
prefetchByteArray0#, prefetchByteArray1#, prefetchByteArray2#, prefetchByteArray3#
  :: ByteArray# -> Int -> State# s -> State# s
prefetchByteArray0# _ _ s = s
prefetchByteArray1# _ _ s = s
prefetchByteArray2# _ _ s = s
prefetchByteArray3# _ _ s = s
prefetchMutableByteArray0#, prefetchMutableByteArray1#, prefetchMutableByteArray2#,
  prefetchMutableByteArray3# :: MutableByteArray# s -> Int -> State# s -> State# s
prefetchMutableByteArray0# _ _ s = s
prefetchMutableByteArray1# _ _ s = s
prefetchMutableByteArray2# _ _ s = s
prefetchMutableByteArray3# _ _ s = s
prefetchAddr0#, prefetchAddr1#, prefetchAddr2#, prefetchAddr3#
  :: Addr# -> Int -> State# s -> State# s
prefetchAddr0# _ _ s = s
prefetchAddr1# _ _ s = s
prefetchAddr2# _ _ s = s
prefetchAddr3# _ _ s = s
prefetchValue0#, prefetchValue1#, prefetchValue2#, prefetchValue3#
  :: a -> State# s -> State# s
prefetchValue0# _ s = s
prefetchValue1# _ s = s
prefetchValue2# _ s = s
prefetchValue3# _ s = s
