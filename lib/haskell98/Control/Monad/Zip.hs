-- Control.Monad.Zip (base): monads that can be zipped.
module Control.Monad.Zip (MonadZip(mzip, mzipWith, munzip)) where

import PreludeModern
import Data.Functor.Identity (Identity(Identity))
import Data.List.NonEmpty (NonEmpty((:|)))
import qualified Data.List.NonEmpty as NE
import Data.Ord (Down(Down))
import Data.Monoid (Dual(..), Sum(..), Product(..), First(..), Last(..), Alt(..))
import Data.Proxy (Proxy(Proxy))
import Complex (Complex((:+)))

class Monad m => MonadZip m where
  mzip :: m a -> m b -> m (a, b)
  mzipWith :: (a -> b -> c) -> m a -> m b -> m c
  munzip :: m (a, b) -> (m a, m b)

  mzip = mzipWith (,)
  mzipWith f ma mb = fmap (\(a, b) -> f a b) (mzip ma mb)
  munzip mab = (fmap fst mab, fmap snd mab)

instance MonadZip [] where
  mzip = zip
  mzipWith = zipWith
  munzip = unzip

instance MonadZip Maybe where
  mzipWith f (Just a) (Just b) = Just (f a b)
  mzipWith _ _ _ = Nothing

instance MonadZip Identity where
  mzipWith f (Identity a) (Identity b) = Identity (f a b)

instance MonadZip NonEmpty where
  mzipWith = NE.zipWith

instance MonadZip Down where
  mzipWith f (Down a) (Down b) = Down (f a b)
instance MonadZip Dual where
  mzipWith f (Dual a) (Dual b) = Dual (f a b)
instance MonadZip Sum where
  mzipWith f (Sum a) (Sum b) = Sum (f a b)
instance MonadZip Product where
  mzipWith f (Product a) (Product b) = Product (f a b)
instance MonadZip First where
  mzipWith f (First a) (First b) = First (mzipWith f a b)
instance MonadZip Last where
  mzipWith f (Last a) (Last b) = Last (mzipWith f a b)
instance MonadZip f => MonadZip (Alt f) where
  mzipWith f (Alt a) (Alt b) = Alt (mzipWith f a b)
instance MonadZip Proxy where
  mzipWith _ _ _ = Proxy
instance MonadZip Complex where
  mzipWith f (a :+ b) (c :+ d) = f a c :+ f b d
