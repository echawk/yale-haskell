-- Control.Monad.Trans.Identity (transformers): the identity transformer.
module Control.Monad.Trans.Identity (
    IdentityT(IdentityT, runIdentityT), mapIdentityT,
    liftCallCC, liftCatch
  ) where

import Control.Monad.Fix (MonadFix(mfix))
import Data.Functor.Contravariant (Contravariant(contramap))
import Control.Monad.Signatures
import Prelude hiding (foldr)
import PreludeModern
import Monad (MonadPlus(mzero, mplus))
import Control.Monad.Trans.Class
import Control.Monad.IO.Class
import Data.Functor.Classes
import Control.Monad.Zip (MonadZip(mzipWith))

newtype IdentityT f a = IdentityT { runIdentityT :: f a }

mapIdentityT :: (m a -> n b) -> IdentityT m a -> IdentityT n b
mapIdentityT f = IdentityT . f . runIdentityT

instance Functor m => Functor (IdentityT m) where
  fmap f (IdentityT m) = IdentityT (fmap f m)

instance Applicative m => Applicative (IdentityT m) where
  pure = IdentityT . pure
  IdentityT f <*> IdentityT x = IdentityT (f <*> x)

instance Alternative m => Alternative (IdentityT m) where
  empty = IdentityT empty
  IdentityT m <|> IdentityT n = IdentityT (m <|> n)

instance Monad m => Monad (IdentityT m) where
  return = IdentityT . return
  IdentityT m >>= k = IdentityT (m >>= runIdentityT . k)

instance MonadFail m => MonadFail (IdentityT m) where
  fail = IdentityT . fail

instance MonadPlus m => MonadPlus (IdentityT m) where
  mzero = IdentityT mzero
  IdentityT m `mplus` IdentityT n = IdentityT (m `mplus` n)

instance Foldable f => Foldable (IdentityT f) where
  foldMap f (IdentityT t) = foldMap f t
  foldr f z (IdentityT t) = foldr f z t

instance Traversable f => Traversable (IdentityT f) where
  traverse f (IdentityT t) = IdentityT <$> traverse f t

instance MonadTrans IdentityT where
  lift = IdentityT

instance MonadIO m => MonadIO (IdentityT m) where
  liftIO = IdentityT . liftIO

-- Lifting other operations through IdentityT (transformers)
liftCallCC :: CallCC m a b -> CallCC (IdentityT m) a b
liftCallCC callCC f = IdentityT $ callCC $ \c -> runIdentityT (f (IdentityT . c))

liftCatch :: Catch e m a -> Catch e (IdentityT m) a
liftCatch f m h = IdentityT $ f (runIdentityT m) (runIdentityT . h)

-- transformers' (the transformed monad contravariant)
instance Contravariant f => Contravariant (IdentityT f) where
  contramap f = IdentityT . contramap f . runIdentityT

instance MonadFix m => MonadFix (IdentityT m) where
  mfix f = IdentityT (mfix (runIdentityT . f))

-- transformers' instances
instance (Eq1 m) => Eq1 (IdentityT m) where
  liftEq eq x y = liftEq eq (runIdentityT x) (runIdentityT y)

instance (Ord1 m) => Ord1 (IdentityT m) where
  liftCompare cmp x y = liftCompare cmp (runIdentityT x) (runIdentityT y)

instance (Read1 m) => Read1 (IdentityT m) where
  liftReadsPrec rp rl = readsData (readsUnaryWith (liftReadsPrec rp' rl') "IdentityT" IdentityT)
    where rp' = rp
          rl' = rl

instance (Show1 m) => Show1 (IdentityT m) where
  liftShowsPrec sp sl d m = showsUnaryWith (liftShowsPrec sp' sl') "IdentityT" d (runIdentityT m)
    where sp' = sp
          sl' = sl

instance (Eq1 m, Eq a) => Eq (IdentityT m a) where (==) = eq1
instance (Ord1 m, Ord a) => Ord (IdentityT m a) where compare = compare1
instance (Read1 m, Read a) => Read (IdentityT m a) where readsPrec = readsPrec1
instance (Show1 m, Show a) => Show (IdentityT m a) where showsPrec = showsPrec1

instance MonadZip m => MonadZip (IdentityT m) where
  mzipWith f (IdentityT a) (IdentityT b) = IdentityT (mzipWith f a b)
