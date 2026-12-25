-- Control.Monad.Fix (base).  RecursiveDo's rec and mdo use mfix
-- (parser/exp-parser.mumble).
module Control.Monad.Fix (MonadFix(mfix), fix) where

import Data.IORef
import System.IO.Unsafe (unsafeInterleaveIO)
import Data.Functor.Identity (Identity(..))
import PreludeModern (NonEmpty((:|)))
import Data.Ord (Down(Down))
import Data.Monoid (Dual(..), Sum(..), Product(..), First(..), Last(..), Alt(..), Ap(..))
import qualified Data.Semigroup as S

fix :: (a -> a) -> a
fix f = let x = f x in x

class Monad m => MonadFix m where
  mfix :: (a -> m a) -> m a

instance MonadFix Maybe where
  mfix f = let a = f (unJust a) in a
    where unJust (Just x) = x
          unJust Nothing = error "mfix Maybe: Nothing"

instance MonadFix [] where
  mfix f = case fix (f . head) of
             [] -> []
             (x : _) -> x : mfix (drop 1 . f)

-- the result is read lazily from a reference filled in afterwards
instance MonadFix IO where
  mfix k = do
    ref <- newIORef (error "mfix IO: value used before it is defined")
    ans <- unsafeInterleaveIO (readIORef ref)
    result <- k ans
    writeIORef ref result
    return result

instance MonadFix Identity where
  mfix f = Identity (fix (runIdentity . f))

instance MonadFix ((->) r) where
  mfix f = \r -> let a = f a r in a

instance MonadFix (Either e) where
  mfix f = let a = f (unRight a) in a
    where unRight (Right x) = x
          unRight _ = error "mfix Either: Left"

instance MonadFix NonEmpty where
  mfix f = case fix (f . neHead) of
             ~(x :| _) -> x :| mfix (neTail . f)
    where neHead ~(a :| _) = a
          neTail ~(_ :| as) = as

instance MonadFix Down where
  mfix f = Down (fix ((\(Down a) -> a) . f))
instance MonadFix Dual where
  mfix f = Dual (fix (getDual . f))
instance MonadFix Sum where
  mfix f = Sum (fix (getSum . f))
instance MonadFix Product where
  mfix f = Product (fix (getProduct . f))
instance MonadFix S.Min where
  mfix f = S.Min (fix (S.getMin . f))
instance MonadFix S.Max where
  mfix f = S.Max (fix (S.getMax . f))
instance MonadFix S.First where
  mfix f = S.First (fix (S.getFirst . f))
instance MonadFix S.Last where
  mfix f = S.Last (fix (S.getLast . f))
instance MonadFix First where
  mfix f = First (mfix (getFirst . f))
instance MonadFix Last where
  mfix f = Last (mfix (getLast . f))
instance MonadFix f => MonadFix (Alt f) where
  mfix f = Alt (mfix (getAlt . f))
instance MonadFix f => MonadFix (Ap f) where
  mfix f = Ap (mfix (getAp . f))
