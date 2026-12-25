{-# LANGUAGE TypeOperators #-}
-- Control.DeepSeq (deepseq).  rnf evaluates fully for the base types;
-- an instance without rnf (deriving NFData, or anyclass) evaluates to
-- weak head normal form only, where deepseq's Generic default would go
-- all the way (only when evaluation happens differs).
module Control.DeepSeq (
    NFData(rnf), deepseq, force, ($!!), (<$!!>), rwhnf, rnf1, rnf2,
    NFData1(liftRnf), NFData2(liftRnf2)
  ) where

import ControlDeepSeqBase
import PreludeModern (CallStack, SrcLoc(..))
import Data.Type.Equality ((:~:), (:~~:))
import Array (Array, bounds, elems)
import Data.Typeable (TypeRep, TyCon, typeRepFingerprint, tyConFingerprint)
import GHC.Fingerprint.Type (Fingerprint(..))
import Control.Exception (MaskingState)
import Data.STRef (STRef)
import Foreign.Ptr (Ptr, FunPtr)
import System.Mem.StableName (StableName)
import qualified Data.Functor.Product as F
import qualified Data.Functor.Sum as F
import Data.Ratio (Ratio)
import Data.Functor.Identity (Identity(Identity))
import Data.Functor.Const (Const(Const))
import Data.Proxy (Proxy(Proxy))
import Data.Fixed (Fixed)
import Data.Version (Version(..))
import Data.Void (Void, absurd)
import Data.Unique (Unique)
import Data.Ord (Down(..))
import Data.IORef (IORef)
import Control.Concurrent.MVar (MVar)
import ConcurrentBase (ThreadId)
import Control.Applicative (ZipList(..))
import Data.Functor.Compose (Compose(..))
import Numeric.Natural (Natural)
import qualified Data.Monoid as M
import qualified Data.Semigroup as S
import System.Exit (ExitCode(..))

instance NFData a => NFData (Identity a) where
  rnf (Identity a) = rnf a

instance NFData1 Identity where
  liftRnf r (Identity a) = r a

instance NFData a => NFData (Const a b) where
  rnf (Const a) = rnf a

instance NFData (Proxy a) where
  rnf Proxy = ()

-- (deepseq's, for GHC.Stack's types)
instance NFData CallStack where
  rnf s = s `seq` ()

instance NFData SrcLoc where
  rnf (SrcLoc p m f a b c d) = rnf p `seq` rnf m `seq` rnf f `seq` rnf a `seq`
                               rnf b `seq` rnf c `seq` rnf d

instance NFData1 Proxy where
  liftRnf _ Proxy = ()

-- deepseq's, for base's other types
instance NFData Natural
instance NFData Unique
instance NFData ThreadId

instance NFData Void where
  rnf = absurd

instance NFData Version where
  rnf (Version branch tags) = rnf branch `seq` rnf tags

instance NFData ExitCode where
  rnf (ExitFailure n) = rnf n
  rnf ExitSuccess = ()

-- (only the reference is evaluated)
instance NFData (IORef a)
instance NFData (MVar a)

instance NFData a => NFData (Down a) where
  rnf (Down a) = rnf a

instance NFData a => NFData (ZipList a) where
  rnf = rnf . getZipList

instance (NFData1 f, NFData1 g) => NFData1 (Compose f g) where
  liftRnf r = liftRnf (liftRnf r) . getCompose

instance (NFData1 f, NFData1 g, NFData a) => NFData (Compose f g a) where
  rnf = rnf1

instance NFData a => NFData (M.Dual a) where
  rnf = rnf . M.getDual

instance NFData a => NFData (M.Sum a) where
  rnf = rnf . M.getSum

instance NFData a => NFData (M.Product a) where
  rnf = rnf . M.getProduct

instance NFData a => NFData (M.First a) where
  rnf = rnf . M.getFirst

instance NFData a => NFData (M.Last a) where
  rnf = rnf . M.getLast

instance NFData M.All where
  rnf = rnf . M.getAll

instance NFData M.Any where
  rnf = rnf . M.getAny

instance NFData a => NFData (S.Min a) where
  rnf = rnf . S.getMin

instance NFData a => NFData (S.Max a) where
  rnf = rnf . S.getMax

instance NFData a => NFData (S.First a) where
  rnf = rnf . S.getFirst

instance NFData a => NFData (S.Last a) where
  rnf = rnf . S.getLast

instance (NFData a, NFData b) => NFData (S.Arg a b) where
  rnf (S.Arg a b) = rnf a `seq` rnf b

-- the rest of deepseq's instances for base's types
instance NFData MaskingState
instance NFData (Ptr a)
instance NFData (FunPtr a)
instance NFData (STRef s a)
instance NFData (StableName a)
instance NFData (a :~: b)
instance NFData (a :~~: b)

instance NFData Fingerprint where
  rnf (Fingerprint a b) = a `seq` b `seq` ()
instance NFData TypeRep where
  rnf t = rnf (typeRepFingerprint t)
instance NFData TyCon where
  rnf t = rnf (tyConFingerprint t)

instance NFData a => NFData (S.WrappedMonoid a) where
  rnf = rnf . S.unwrapMonoid

instance (NFData a, NFData b) => NFData (Array a b) where
  rnf x = rnf (bounds x) `seq` rnf (elems x)

instance (NFData1 f, NFData1 g) => NFData1 (F.Sum f g) where
  liftRnf r (F.InL x) = liftRnf r x
  liftRnf r (F.InR y) = liftRnf r y
instance (NFData1 f, NFData1 g, NFData a) => NFData (F.Sum f g a) where
  rnf = rnf1
instance (NFData1 f, NFData1 g) => NFData1 (F.Product f g) where
  liftRnf r (F.Pair x y) = liftRnf r x `seq` liftRnf r y
instance (NFData1 f, NFData1 g, NFData a) => NFData (F.Product f g a) where
  rnf = rnf1

-- the lifted classes
instance NFData1 S.Min where liftRnf r = r . S.getMin
instance NFData1 S.Max where liftRnf r = r . S.getMax
instance NFData1 S.First where liftRnf r = r . S.getFirst
instance NFData1 S.Last where liftRnf r = r . S.getLast
instance NFData1 S.WrappedMonoid where liftRnf r = r . S.unwrapMonoid
instance NFData1 M.Dual where liftRnf r = r . M.getDual
instance NFData1 M.Sum where liftRnf r = r . M.getSum
instance NFData1 M.Product where liftRnf r = r . M.getProduct
instance NFData1 Down where liftRnf r = r . (\(Down a) -> a)
instance NFData1 M.First where liftRnf r = liftRnf r . M.getFirst
instance NFData1 M.Last where liftRnf r = liftRnf r . M.getLast
instance NFData1 ZipList where liftRnf r = liftRnf r . getZipList
instance NFData1 Fixed where liftRnf _ = rwhnf
instance NFData1 Ratio where liftRnf _ = rwhnf
instance NFData1 Ptr where liftRnf _ = rwhnf
instance NFData1 FunPtr where liftRnf _ = rwhnf
instance NFData1 IORef where liftRnf _ = rwhnf
instance NFData1 MVar where liftRnf _ = rwhnf
instance NFData1 StableName where liftRnf _ = rwhnf
instance NFData1 (STRef s) where liftRnf _ = rwhnf
instance NFData2 STRef where liftRnf2 _ _ = rwhnf
instance NFData1 ((:~:) a) where liftRnf _ = rwhnf
instance NFData2 (:~:) where liftRnf2 _ _ = rwhnf
instance NFData1 ((:~~:) a) where liftRnf _ = rwhnf
instance NFData2 (:~~:) where liftRnf2 _ _ = rwhnf
instance NFData a => NFData1 (Const a) where liftRnf _ (Const a) = rnf a
instance NFData2 Const where liftRnf2 r _ (Const a) = r a
instance NFData a => NFData1 (S.Arg a) where liftRnf = liftRnf2 rnf
instance NFData2 S.Arg where liftRnf2 r s (S.Arg a b) = r a `seq` s b
instance NFData a => NFData1 (Array a) where liftRnf = liftRnf2 rnf
instance NFData2 Array where
  liftRnf2 r s x = r l `seq` r h `seq` liftRnf s (elems x) where (l, h) = bounds x

instance (NFData a1, NFData a2) => NFData1 ((,,) a1 a2) where
  liftRnf = liftRnf2 rnf
instance (NFData a1) => NFData2 ((,,) a1) where
  liftRnf2 r s (a1, a2, a3) = rnf a1 `seq` r a2 `seq` s a3
instance (NFData a1, NFData a2, NFData a3) => NFData1 ((,,,) a1 a2 a3) where
  liftRnf = liftRnf2 rnf
instance (NFData a1, NFData a2) => NFData2 ((,,,) a1 a2) where
  liftRnf2 r s (a1, a2, a3, a4) = rnf a1 `seq` rnf a2 `seq` r a3 `seq` s a4
instance (NFData a1, NFData a2, NFData a3, NFData a4) => NFData1 ((,,,,) a1 a2 a3 a4) where
  liftRnf = liftRnf2 rnf
instance (NFData a1, NFData a2, NFData a3) => NFData2 ((,,,,) a1 a2 a3) where
  liftRnf2 r s (a1, a2, a3, a4, a5) = rnf a1 `seq` rnf a2 `seq` rnf a3 `seq` r a4 `seq` s a5
instance (NFData a1, NFData a2, NFData a3, NFData a4, NFData a5) => NFData1 ((,,,,,) a1 a2 a3 a4 a5) where
  liftRnf = liftRnf2 rnf
instance (NFData a1, NFData a2, NFData a3, NFData a4) => NFData2 ((,,,,,) a1 a2 a3 a4) where
  liftRnf2 r s (a1, a2, a3, a4, a5, a6) = rnf a1 `seq` rnf a2 `seq` rnf a3 `seq` rnf a4 `seq` r a5 `seq` s a6
instance (NFData a1, NFData a2, NFData a3, NFData a4, NFData a5, NFData a6) => NFData1 ((,,,,,,) a1 a2 a3 a4 a5 a6) where
  liftRnf = liftRnf2 rnf
instance (NFData a1, NFData a2, NFData a3, NFData a4, NFData a5) => NFData2 ((,,,,,,) a1 a2 a3 a4 a5) where
  liftRnf2 r s (a1, a2, a3, a4, a5, a6, a7) = rnf a1 `seq` rnf a2 `seq` rnf a3 `seq` rnf a4 `seq` rnf a5 `seq` r a6 `seq` s a7
instance (NFData a1, NFData a2, NFData a3, NFData a4, NFData a5, NFData a6, NFData a7) => NFData1 ((,,,,,,,) a1 a2 a3 a4 a5 a6 a7) where
  liftRnf = liftRnf2 rnf
instance (NFData a1, NFData a2, NFData a3, NFData a4, NFData a5, NFData a6) => NFData2 ((,,,,,,,) a1 a2 a3 a4 a5 a6) where
  liftRnf2 r s (a1, a2, a3, a4, a5, a6, a7, a8) = rnf a1 `seq` rnf a2 `seq` rnf a3 `seq` rnf a4 `seq` rnf a5 `seq` rnf a6 `seq` r a7 `seq` s a8
instance (NFData a1, NFData a2, NFData a3, NFData a4, NFData a5, NFData a6, NFData a7, NFData a8) => NFData1 ((,,,,,,,,) a1 a2 a3 a4 a5 a6 a7 a8) where
  liftRnf = liftRnf2 rnf
instance (NFData a1, NFData a2, NFData a3, NFData a4, NFData a5, NFData a6, NFData a7) => NFData2 ((,,,,,,,,) a1 a2 a3 a4 a5 a6 a7) where
  liftRnf2 r s (a1, a2, a3, a4, a5, a6, a7, a8, a9) = rnf a1 `seq` rnf a2 `seq` rnf a3 `seq` rnf a4 `seq` rnf a5 `seq` rnf a6 `seq` rnf a7 `seq` r a8 `seq` s a9
