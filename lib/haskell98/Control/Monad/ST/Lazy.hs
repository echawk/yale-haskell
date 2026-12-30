{-# LANGUAGE RankNTypes, MultiParamTypeClasses, FlexibleInstances #-}
-- Control.Monad.ST.Lazy (base): the state is a value of its own, asked for
-- by each strict action's run, so an action runs when its result or a later
-- state is demanded: a program may take a part of an endless computation.
module Control.Monad.ST.Lazy (
    ST, runST, fixST, strictToLazyST, lazyToStrictST, RealWorld, stToIO
  ) where

import PreludeModern
import qualified Control.Monad.ST as S
import qualified Control.Monad.ST.Unsafe as U
import Control.Monad.ST (RealWorld)
import Control.Monad.Fix (MonadFix(mfix))
import Data.Array.Base
import System.IO.Unsafe (unsafePerformIO)

-- The state after the actions so far: evaluating it runs them.
data State = State
data Result a = Result a

newtype ST s a = ST (State -> (a, State))
type role ST nominal representational

unST :: ST s a -> State -> (a, State)
unST (ST m) = m

instance Functor (ST s) where
  fmap f m = ST (\s -> let r = unST m s in (f (fst r), snd r))

instance Applicative (ST s) where
  pure a = ST (\s -> (a, s))
  mf <*> ma = mf >>= \f -> fmap f ma

instance Monad (ST s) where
  return = pure
  m >>= k = ST (\s -> let r = unST m s in unST (k (fst r)) (snd r))

instance MonadFix (ST s) where
  mfix = fixST

runST :: (forall s. ST s a) -> a
runST m = fst (unST m State)

fixST :: (a -> ST s a) -> ST s a
fixST k = ST (\s -> let r = unST (k (fst r)) s in r)

strictToLazyST :: S.ST s a -> ST s a
strictToLazyST m = ST (\s ->
  let r = runAfter s m
  in (case r of Result a -> a, case r of Result _ -> State))

runAfter :: State -> S.ST s a -> Result a
runAfter State m = unsafePerformIO (U.unsafeSTToIO (fmap Result m))
{-# NOINLINE runAfter #-}

lazyToStrictST :: ST s a -> S.ST s a
lazyToStrictST m = U.unsafeIOToST (runToEnd m)

runToEnd :: ST s a -> IO a
runToEnd m = return State >>= \s -> case unST m s of
  (a, end) -> end `seq` return a
{-# NOINLINE runToEnd #-}

stToIO :: ST RealWorld a -> IO a
stToIO = S.stToIO . lazyToStrictST

instance MArray (STArray s) e (ST s) where
  getBounds a = strictToLazyST (getBounds a)
  getNumElements a = strictToLazyST (getNumElements a)
  newArray b x = strictToLazyST (newArray b x)
  newArray_ b = strictToLazyST (newArray_ b)
  unsafeRead a i = strictToLazyST (unsafeRead a i)
  unsafeWrite a i x = strictToLazyST (unsafeWrite a i x)
