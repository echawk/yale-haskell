{-# LANGUAGE DerivingStrategies, DeriveAnyClass, DefaultSignatures, TypeOperators, FlexibleContexts, ScopedTypeVariables, TypeApplications, AllowAmbiguousTypes, UndecidableInstances, DataKinds, KindSignatures, StandaloneDeriving, DerivingVia, FunctionalDependencies, PolyKinds, TypeFamilies #-}
module Main where
-- generic-data / cassava / validity style: metadata by Generic, deriving via generic wrappers
import GHC.Generics hiding (C)
import GHC.TypeLits
import Data.Kind
import Data.Proxy
import Data.List
import Data.Monoid
import Data.Word
import Data.Int
import Data.Bits
import Data.Char (chr, ord)
import qualified Data.Map as M

-- lenses by field name (generic-lens)
class HasField' (f :: Symbol) s a | f s -> a where field' :: Functor g => (a -> g a) -> s -> g s
instance (Generic s, GHas f (Rep s) a, HasTotal f (Rep s) ~ 'True) => HasField' f s a where field' g = fmap to . gfield @f g . from
class GHas (f :: Symbol) (r :: Type -> Type) a | f r -> a where gfield :: Functor g => (a -> g a) -> r x -> g (r x)
instance GHas f r a => GHas f (D1 c r) a where gfield g (M1 x) = M1 <$> gfield @f g x
instance GHas f r a => GHas f (C1 c r) a where gfield g (M1 x) = M1 <$> gfield @f g x
instance a ~ b => GHas f (S1 ('MetaSel ('Just f) p q r) (K1 i a)) b where gfield g (M1 (K1 a)) = M1 . K1 <$> g a
instance GHasProd (HasTotal f l) f l r a => GHas f (l :*: r) a where gfield = gprod @(HasTotal f l) @f
class GHasProd (b :: Bool) (f :: Symbol) l r a | b f l r -> a where gprod :: Functor g => (a -> g a) -> (l :*: r) x -> g ((l :*: r) x)
instance GHas f l a => GHasProd 'True f l r a where gprod g (l :*: r) = (:*: r) <$> gfield @f g l
instance GHas f r a => GHasProd 'False f l r a where gprod g (l :*: r) = (l :*:) <$> gfield @f g r
type family HasTotal (f :: Symbol) (r :: Type -> Type) :: Bool where
  HasTotal f (D1 c r) = HasTotal f r
  HasTotal f (C1 c r) = HasTotal f r
  HasTotal f (S1 ('MetaSel ('Just f) p q r) k) = 'True
  HasTotal f (S1 m k) = 'False
  HasTotal f (l :*: r) = Or (HasTotal f l) (HasTotal f r)
type family Or a b where { Or 'True b = 'True; Or 'False b = b }

newtype Generically' a = Generically' a
instance (Generic a, GSemi (Rep a)) => Semigroup (Generically' a) where Generically' a <> Generically' b = Generically' (to (gsappend (from a) (from b)))
instance (Generic a, GSemi (Rep a), GMon (Rep a)) => Monoid (Generically' a) where mempty = Generically' (to gmempty)
class GSemi f where gsappend :: f p -> f p -> f p
class GMon f where gmempty :: f p
instance GSemi U1 where gsappend _ _ = U1
instance GMon U1 where gmempty = U1
instance (GSemi f, GSemi g) => GSemi (f :*: g) where gsappend (a :*: b) (c :*: d) = gsappend a c :*: gsappend b d
instance (GMon f, GMon g) => GMon (f :*: g) where gmempty = gmempty :*: gmempty
instance GSemi f => GSemi (M1 i c f) where gsappend (M1 a) (M1 b) = M1 (gsappend a b)
instance GMon f => GMon (M1 i c f) where gmempty = M1 gmempty
instance Semigroup a => GSemi (K1 i a) where gsappend (K1 a) (K1 b) = K1 (a <> b)
instance Monoid a => GMon (K1 i a) where gmempty = K1 mempty

data Stats = Stats { total :: Sum Int, best :: Max' Int, names :: [String], sub :: Inner } deriving stock (Show, Generic, Eq) deriving (Semigroup, Monoid) via Generically' Stats
newtype Max' a = Max' (Maybe a) deriving stock (Show, Eq)
instance Ord a => Semigroup (Max' a) where Max' a <> Max' b = Max' (max a b)
instance Ord a => Monoid (Max' a) where mempty = Max' Nothing
data Inner = Inner { flag :: Any, seen :: M.Map Char (Sum Int) } deriving stock (Show, Generic, Eq)
deriving via Generically' Inner instance Semigroup Inner
deriving via Generically' Inner instance Monoid Inner

-- column names and shape of a record
class GCols f where gcols :: [(String, String)]
instance GCols f => GCols (D1 c f) where gcols = gcols @f
instance GCols f => GCols (C1 c f) where gcols = gcols @f
instance (GCols f, GCols g) => GCols (f :*: g) where gcols = gcols @f ++ gcols @g
instance (KnownSymbol n, TyName a) => GCols (S1 ('MetaSel ('Just n) p q r) (K1 i a)) where gcols = [(symbolVal (Proxy @n), tyName @a)]
class TyName a where tyName :: String
instance TyName Int where tyName = "int"
instance {-# OVERLAPPING #-} TyName String where tyName = "text"
instance TyName a => TyName [a] where tyName = "array of " ++ tyName @a
instance TyName a => TyName (Maybe a) where tyName = tyName @a ++ "?"
data Row = Row { ident :: Int, label :: String, tags :: [Maybe Int] } deriving stock (Generic, Show)

-- binary encoding, sums by constructor index
class Bin a where { put :: a -> [Word8]; get :: [Word8] -> Maybe (a, [Word8])
                  ; default put :: (Generic a, GBin (Rep a)) => a -> [Word8]; put = gput . from
                  ; default get :: (Generic a, GBin (Rep a)) => [Word8] -> Maybe (a, [Word8]); get bs = do { (r, k) <- gget bs; pure (to r, k) } }
class GBin f where { gput :: f p -> [Word8]; gget :: [Word8] -> Maybe (f p, [Word8]) }
instance GBin U1 where { gput _ = []; gget b = Just (U1, b) }
instance (GBin f, GBin g) => GBin (f :*: g) where { gput (a :*: b) = gput a ++ gput b; gget b = do { (x, k) <- gget b; (y, l) <- gget k; pure (x :*: y, l) } }
instance (GBin f, GBin g) => GBin (f :+: g) where { gput (L1 a) = 0 : gput a; gput (R1 a) = 1 : gput a; gget (0 : b) = do { (x, k) <- gget b; pure (L1 x, k) }; gget (1 : b) = do { (x, k) <- gget b; pure (R1 x, k) }; gget _ = Nothing }
instance GBin f => GBin (M1 i c f) where { gput (M1 a) = gput a; gget b = do { (x, k) <- gget b; pure (M1 x, k) } }
instance Bin a => GBin (K1 i a) where { gput (K1 a) = put a; gget b = do { (x, k) <- get b; pure (K1 x, k) } }
instance Bin Int32 where { put n = [fromIntegral (n `shiftR` s) | s <- [24, 16, 8, 0]]; get (a : b : c : d : r) = Just (foldl' (\acc w -> acc `shiftL` 8 .|. fromIntegral w) 0 [a, b, c, d], r); get _ = Nothing }
instance Bin Bool
instance Bin a => Bin [a]
instance Bin a => Bin (Maybe a)
instance (Bin a, Bin b) => Bin (Either a b)
instance (Bin a, Bin b, Bin c) => Bin (a, b, c)
data Tree a = Leaf | Node { left :: Tree a, value :: a, right :: Tree a } deriving stock (Show, Eq, Generic) deriving anyclass Bin

newtype I a = I { unI :: a }
instance Functor I where fmap f (I a) = I (f a)
newtype C r a = C { unC :: r }
instance Functor (C r) where fmap _ (C r) = C r
main :: IO ()
main = do
  let r = Row 7 "seven" [Just 1, Nothing]
  print (unC (field' @"label" C r))
  print (unI (field' @"ident" (I . (+ 1)) r))
  print (unC (field' @"inner" (field' @"n" C) (Outer 'x' (In 5 True))))
  let s i n = Stats (Sum i) (Max' (Just i)) [n] (Inner (Any (i > 2)) (M.fromList [(c, Sum 1) | c <- n]))
  print (mconcat [s 1 "ab", s 5 "b", s 2 "ca"])
  print (mempty :: Stats)
  print (gcols @(Rep Row))
  let t = Node (Node Leaf (-3 :: Int32) Leaf) 70000 Leaf; x = ([Left t, Right (Just True)], [Just (1 :: Int32), Nothing], False)
  print (put x)
  print (fmap (== (x, [])) (get (put x)))
  print (get [0, 1] :: Maybe (Tree Int32, [Word8]))
data Outer = Outer { ch :: Char, inner :: In } deriving stock (Generic, Show)
data In = In { n :: Int, b :: Bool } deriving stock (Generic, Show)
