-- Control.Monad.Trans.List (transformers before 0.6): a list monad
-- transformer; a monad only over a commutative one.
module Control.Monad.Trans.List (ListT(ListT, runListT), mapListT, liftCallCC, liftCatch) where

import Prelude hiding (mapM, concat)
import PreludeModern
import Control.Monad (MonadPlus(mzero, mplus), liftM)
import Control.Monad.IO.Class (MonadIO(..))
import Control.Monad.Trans.Class (MonadTrans(..))
import Data.Functor.Classes
import Control.Monad.Zip (MonadZip(mzipWith))
import Control.Monad.Fix (MonadFix(mfix))
import Data.Functor.Contravariant (Contravariant(contramap))
import Control.Monad.Cont.Class (MonadCont(callCC))
import Control.Monad.Error.Class (MonadError(throwError, catchError))
import Control.Monad.Reader.Class (MonadReader(ask, local, reader))
import Control.Monad.State.Class (MonadState(get, put, state))

newtype ListT m a = ListT { runListT :: m [a] }

mapListT :: (m [a] -> n [b]) -> ListT m a -> ListT n b
mapListT f m = ListT (f (runListT m))

instance Functor m => Functor (ListT m) where
  fmap f = mapListT (fmap (map f))
instance Foldable f => Foldable (ListT f) where
  foldMap f (ListT a) = foldMap (foldMap f) a
instance Traversable f => Traversable (ListT f) where
  traverse f (ListT a) = ListT <$> traverse (traverse f) a
instance Applicative m => Applicative (ListT m) where
  pure a = ListT (pure [a])
  f <*> v = ListT ((<*>) <$> runListT f <*> runListT v)
instance Applicative m => Alternative (ListT m) where
  empty = ListT (pure [])
  m <|> n = ListT ((++) <$> runListT m <*> runListT n)
instance Monad m => Monad (ListT m) where
  return = pure
  m >>= k = ListT (do
    a <- runListT m
    b <- mapM (runListT . k) a
    return (concat b))
instance Monad m => MonadFail (ListT m) where
  fail _ = ListT (return [])
instance Monad m => MonadPlus (ListT m) where
  mzero = ListT (return [])
  mplus m n = ListT (do { a <- runListT m; b <- runListT n; return (a ++ b) })
instance MonadTrans ListT where
  lift m = ListT (liftM (: []) m)
instance MonadIO m => MonadIO (ListT m) where
  liftIO = lift . liftIO

liftCallCC :: ((([a] -> m [b]) -> m [a]) -> m [a]) -> ((a -> ListT m b) -> ListT m a) -> ListT m a
liftCallCC callCC f = ListT (callCC (\c -> runListT (f (\a -> ListT (c [a])))))

liftCatch :: (m [a] -> (e -> m [a]) -> m [a]) -> ListT m a -> (e -> ListT m a) -> ListT m a
liftCatch catchE m h = ListT (runListT m `catchE` \e -> runListT (h e))

-- transformers' instances
instance (Eq1 m) => Eq1 (ListT m) where
  liftEq eq x y = liftEq (liftEq eq) (runListT x) (runListT y)

instance (Ord1 m) => Ord1 (ListT m) where
  liftCompare cmp x y = liftCompare (liftCompare cmp) (runListT x) (runListT y)

instance (Read1 m) => Read1 (ListT m) where
  liftReadsPrec rp rl = readsData (readsUnaryWith (liftReadsPrec rp' rl') "ListT" ListT)
    where rp' = liftReadsPrec rp rl
          rl' = liftReadList rp rl

instance (Show1 m) => Show1 (ListT m) where
  liftShowsPrec sp sl d m = showsUnaryWith (liftShowsPrec sp' sl') "ListT" d (runListT m)
    where sp' = liftShowsPrec sp sl
          sl' = liftShowList sp sl

instance (Eq1 m, Eq a) => Eq (ListT m a) where (==) = eq1
instance (Ord1 m, Ord a) => Ord (ListT m a) where compare = compare1
instance (Read1 m, Read a) => Read (ListT m a) where readsPrec = readsPrec1
instance (Show1 m, Show a) => Show (ListT m a) where showsPrec = showsPrec1

instance MonadZip m => MonadZip (ListT m) where
  mzipWith f (ListT a) (ListT b) = ListT (mzipWith (zipWith f) a b)

instance MonadFix m => MonadFix (ListT m) where
  mfix f = ListT (mfix (runListT . f . headL) >>= \xs -> case xs of
      [] -> return []
      x : _ -> liftM (x :) (runListT (mfix (mapListT (liftM tailL) . f))))
    where headL ~(x : _) = x
          tailL ~(_ : xs) = xs

instance Contravariant m => Contravariant (ListT m) where
  contramap f = ListT . contramap (fmap f) . runListT

-- mtl 2.2's
instance MonadCont m => MonadCont (ListT m) where
  callCC f = ListT (callCC (\c -> runListT (f (\a -> ListT (c [a])))))
instance MonadError e m => MonadError e (ListT m) where
  throwError = lift . throwError
  catchError m h = ListT (catchError (runListT m) (runListT . h))
instance MonadReader r m => MonadReader r (ListT m) where
  ask = lift ask
  local = mapListT . local
  reader = lift . reader
instance MonadState s m => MonadState s (ListT m) where
  get = lift get
  put = lift . put
  state = lift . state
