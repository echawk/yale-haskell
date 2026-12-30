-- records indexed by their fields' names and types
{-# LANGUAGE DataKinds, GADTs, TypeFamilies, RankNTypes, PolyKinds, ConstraintKinds, UndecidableInstances, AllowAmbiguousTypes #-}
module Main where
import Data.Kind
import Data.Proxy
import GHC.TypeLits
newtype Field (s :: Symbol) a = Field a
data Rec :: [(Symbol, Type)] -> Type where
  RNil :: Rec '[]
  RCons :: KnownSymbol s => Field s a -> Rec r -> Rec ('(s, a) ': r)
pf :: Field s a -> Proxy s
pf _ = Proxy
class ShowRec r where showRec :: Rec r -> [String]
instance ShowRec '[] where showRec RNil = []
instance (Show a, ShowRec r) => ShowRec ('(s, a) ': r) where
  showRec (RCons f@(Field a) r) = (symbolVal (pf f) ++ "=" ++ show a) : showRec r
type family Lookup (s :: Symbol) (r :: [(Symbol, Type)]) :: Type where
  Lookup s ('(s, a) ': r) = a
  Lookup s ('(t, a) ': r) = Lookup s r
class Get s r where get :: Rec r -> Lookup s r
instance {-# OVERLAPPING #-} Get s ('(s, a) ': r) where get (RCons (Field a) _) = a
instance (Get s r, Lookup s ('(t, a) ': r) ~ Lookup s r) => Get s ('(t, a) ': r) where get (RCons _ r) = get @s r
field :: forall s a. a -> Field s a
field = Field
r0 :: Rec '[ '("name", String), '("age", Int)]
r0 = RCons (field "bob") (RCons (field 42) RNil)
type family KeysOf r where { KeysOf '[] = '[]; KeysOf ('(s,a) ': r) = s ': KeysOf r }
class Keys (ks :: [Symbol]) where keys :: [String]
instance Keys '[] where keys = []
instance (KnownSymbol k, Keys ks) => Keys (k ': ks) where keys = symbolVal (Proxy @k) : keys @ks
main = do
  mapM_ putStrLn (showRec r0)
  putStrLn (get @"name" r0)
  print (get @"age" r0 + 1)
  print (keys @(KeysOf '[ '("name", String), '("age", Int)]))
