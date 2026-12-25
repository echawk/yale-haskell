{-# LANGUAGE StandaloneDeriving, DeriveDataTypeable, FlexibleContexts, UndecidableInstances #-}
-- Data.Data (base): "Scrap your boilerplate" generic programming.  The
-- class and its functions are DataDataBase's; here are its instances for
-- the types that module does not load.
module Data.Data (module DataDataBase) where

import DataDataBase hiding (intUnfold)
import qualified DataDataBase as B (intUnfold)
import qualified Data.Monoid as M
import qualified Data.Semigroup as S
import Data.Ord (Down(Down))
import Control.Applicative (ZipList(..), WrappedMonad(..))
import Data.Version (Version(..))
import Data.Void (Void)
import Numeric.Natural (Natural)
import Complex (Complex((:+)))
import Array (Array, Ix, bounds, elems, listArray)
import Data.Functor.Compose (Compose(..))
import qualified Data.Functor.Product as F
import qualified Data.Functor.Sum as F
import Foreign.Ptr (Ptr)

-- the rest of base's instances
deriving instance Data a => Data (M.Dual a)
deriving instance Data a => Data (M.Sum a)
deriving instance Data a => Data (M.Product a)
deriving instance Data a => Data (M.First a)
deriving instance Data a => Data (M.Last a)
deriving instance Data a => Data (S.Min a)
deriving instance Data a => Data (S.Max a)
deriving instance Data a => Data (S.First a)
deriving instance Data a => Data (S.Last a)
deriving instance Data a => Data (S.WrappedMonoid a)
deriving instance Data a => Data (Complex a)
deriving instance Data a => Data (ZipList a)
deriving instance Data M.All
deriving instance Data M.Any
deriving instance (Data a, Data b) => Data (S.Arg a b)
deriving instance Data Version
deriving instance (Typeable f, Typeable a, Data (f a)) => Data (M.Alt f a)
deriving instance (Typeable f, Typeable a, Data (f a)) => Data (M.Ap f a)
deriving instance (Typeable m, Typeable a, Data (m a)) => Data (WrappedMonad m a)
deriving instance (Typeable f, Typeable g, Typeable a, Data (f (g a))) => Data (Compose f g a)
deriving instance (Typeable f, Typeable g, Typeable a, Data (f a), Data (g a)) => Data (F.Product f g a)
deriving instance (Typeable f, Typeable g, Typeable a, Data (f a), Data (g a)) => Data (F.Sum f g a)

-- (as if getDown were not a field)
downConstr :: Constr
downConstr = mkConstr downDataType "Down" [] Prefix
downDataType :: DataType
downDataType = mkDataType "Down" [downConstr]

instance Data a => Data (Down a) where
  gfoldl f z (Down a) = z Down `f` a
  toConstr _ = downConstr
  gunfold k z _ = k (z Down)
  dataTypeOf _ = downDataType
  dataCast1 f = gcast1 f

instance Data Void where
  toConstr _ = error "Data.Data.toConstr(Void)"
  gunfold _ _ _ = error "Data.Data.gunfold(Void)"
  dataTypeOf _ = mkDataType "Void" []

naturalType :: DataType
naturalType = mkIntType "Numeric.Natural.Natural"
instance Data Natural where
  toConstr = mkIntegralConstr naturalType
  gunfold _ z = B.intUnfold z
  dataTypeOf _ = naturalType

instance Data a => Data (Ptr a) where
  toConstr _ = error "Data.Data.toConstr(Ptr)"
  gunfold _ _ = error "Data.Data.gunfold(Ptr)"
  dataTypeOf _ = mkNoRepType "GHC.Ptr.Ptr"

instance (Data a, Data b, Ix a) => Data (Array a b) where
  gfoldl f z a = z (listArray (bounds a)) `f` elems a
  toConstr _ = error "Data.Data.toConstr(Array)"
  gunfold _ _ = error "Data.Data.gunfold(Array)"
  dataTypeOf _ = mkNoRepType "Data.Array.Array"
