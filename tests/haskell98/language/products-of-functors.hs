{-# LANGUAGE DataKinds, GADTs, TypeFamilies, PolyKinds, UndecidableInstances, UndecidableSuperClasses, AllowAmbiguousTypes, QuantifiedConstraints, DefaultSignatures, DeriveAnyClass, DerivingStrategies, FunctionalDependencies #-}
module Main where
-- generics-sop / vinyl / dependent-map / constraints style
import Data.Kind
import Data.Proxy
import Data.Type.Equality
import Data.Typeable
import GHC.Generics (Generic, Rep, from, to, M1(..), K1(..), (:*:)(..), (:+:)(..), U1(..), V1, Selector(..), Constructor(..), Datatype(..), D1, C1, S1)
import GHC.TypeLits
import Data.Functor.Identity
import Data.Functor.Const
import Data.Functor.Product
data NP (f :: k -> Type) (xs :: [k]) where { Nil :: NP f '[]; (:*) :: f x -> NP f xs -> NP f (x ': xs) }
infixr 5 :*
data NS (f :: k -> Type) (xs :: [k]) where { Z :: f x -> NS f (x ': xs); S :: NS f xs -> NS f (x ': xs) }
type family All (c :: k -> Constraint) (xs :: [k]) :: Constraint where { All c '[] = (); All c (x ': xs) = (c x, All c xs) }
class (All c xs) => AllF c xs; instance All c xs => AllF c xs
class (forall x. Show x => Show (f x)) => ShowF f; instance (forall x. Show x => Show (f x)) => ShowF f
instance (ShowF f, All Show xs) => Show (NP f xs) where
  showsPrec _ Nil = showString "Nil"
  showsPrec d (x :* xs) = showParen (d > 5) (showsPrec 6 x . showString " :* " . showsPrec 5 xs)
hmap :: (forall x. f x -> g x) -> NP f xs -> NP g xs
hmap _ Nil = Nil
hmap h (x :* xs) = h x :* hmap h xs
hcmap :: forall c f g xs. All c xs => Proxy c -> (forall x. c x => f x -> g x) -> NP f xs -> NP g xs
hcmap _ _ Nil = Nil
hcmap p h (x :* xs) = h x :* hcmap p h xs
hcollapse :: NP (Const a) xs -> [a]
hcollapse Nil = []
hcollapse (Const a :* xs) = a : hcollapse xs
htraverse :: Applicative m => (forall x. f x -> m (g x)) -> NP f xs -> m (NP g xs)
htraverse _ Nil = pure Nil
htraverse h (x :* xs) = (:*) <$> h x <*> htraverse h xs
hzip :: NP f xs -> NP g xs -> NP (Product f g) xs
hzip Nil Nil = Nil
hzip (a :* as) (b :* bs) = Pair a b :* hzip as bs
type family Code a :: [[Type]]
class SOP a where { toSOP :: a -> NS (NP Identity) (Code a); fromSOP :: NS (NP Identity) (Code a) -> a }
data Expr = Lit Int | Add Expr Expr | Neg { unNeg :: Expr } deriving stock (Show, Eq, Generic)
type instance Code Expr = '[ '[Int], '[Expr, Expr], '[Expr]]
instance SOP Expr where
  toSOP (Lit n) = Z (Identity n :* Nil)
  toSOP (Add a b) = S (Z (Identity a :* Identity b :* Nil))
  toSOP (Neg a) = S (S (Z (Identity a :* Nil)))
  fromSOP (Z (Identity n :* Nil)) = Lit n
  fromSOP (S (Z (Identity a :* Identity b :* Nil))) = Add a b
  fromSOP (S (S (Z (Identity a :* Nil)))) = Neg a
  fromSOP (S (S (S x))) = case x of {}
type family AllAll (c :: k -> Constraint) (xss :: [[k]]) :: Constraint where { AllAll c '[] = (); AllAll c (xs ': xss) = (All c xs, AllAll c xss) }
class Size a where { size :: a -> Int; default size :: (SOP a, AllAll Size (Code a)) => a -> Int; size = gsize . toSOP }
gsize :: AllAll Size xss => NS (NP Identity) xss -> Int
gsize (Z xs) = 1 + sum (hcollapse (hcmap (Proxy :: Proxy Size) (Const . size . runIdentity) xs))
gsize (S n) = gsize n
instance Size Int where size _ = 1
deriving anyclass instance Size Expr
-- dependent map keyed by typed tags
data Tag a where { TInt :: Tag Int; TStr :: Tag String; TList :: Tag a -> Tag [a] }
instance TestEquality Tag where
  testEquality TInt TInt = Just Refl
  testEquality TStr TStr = Just Refl
  testEquality (TList a) (TList b) = (\Refl -> Refl) <$> testEquality a b
  testEquality _ _ = Nothing
data Some f where Some :: Tag a -> f a -> Some f
newtype DMap f = DMap [Some f]
insertD :: Tag a -> f a -> DMap f -> DMap f
insertD t v (DMap xs) = DMap (Some t v : [s | s@(Some t' _) <- xs, Nothing <- [testEquality t t']])
lookupD :: Tag a -> DMap f -> Maybe (f a)
lookupD _ (DMap []) = Nothing
lookupD t (DMap (Some t' v : r)) = case testEquality t t' of { Just Refl -> Just v; Nothing -> lookupD t (DMap r) }
showBy :: Tag a -> a -> String
showBy TInt n = show n
showBy TStr s = s
showBy (TList t) xs = concatMap (('/' :) . showBy t) xs
-- Generic metadata
class GDesc (f :: Type -> Type) where gdesc :: Proxy f -> [String]
instance (Datatype d, GDesc f) => GDesc (D1 d f) where gdesc _ = (datatypeName (undefined :: D1 d f ()) ++ ":") : gdesc (Proxy :: Proxy f)
instance (GDesc f, GDesc g) => GDesc (f :+: g) where gdesc _ = gdesc (Proxy :: Proxy f) ++ gdesc (Proxy :: Proxy g)
instance (Constructor c, GDesc f) => GDesc (C1 c f) where gdesc _ = [conName (undefined :: C1 c f ()) ++ (if conIsRecord (undefined :: C1 c f ()) then "{" else "(") ++ unwords (gdesc (Proxy :: Proxy f))]
instance (GDesc f, GDesc g) => GDesc (f :*: g) where gdesc _ = gdesc (Proxy :: Proxy f) ++ gdesc (Proxy :: Proxy g)
instance (Selector s, Typeable t) => GDesc (S1 s (K1 i t)) where gdesc _ = [selName (undefined :: S1 s (K1 i t) ()) ++ "::" ++ show (typeRep (Proxy :: Proxy t))]
instance GDesc U1 where gdesc _ = []
-- type-level sorting with symbols
type family Insert (s :: Symbol) (xs :: [Symbol]) :: [Symbol] where { Insert s '[] = '[s]; Insert s (x ': xs) = InsertCmp (CmpSymbol s x) s x xs }
type family InsertCmp (o :: Ordering) s x xs where { InsertCmp 'GT s x xs = x ': Insert s xs; InsertCmp 'EQ s x xs = x ': xs; InsertCmp 'LT s x xs = s ': x ': xs }
type family Sort (xs :: [Symbol]) :: [Symbol] where { Sort '[] = '[]; Sort (x ': xs) = Insert x (Sort xs) }
class KnownSyms (xs :: [Symbol]) where syms :: [String]
instance KnownSyms '[] where syms = []
instance (KnownSymbol x, KnownSyms xs) => KnownSyms (x ': xs) where syms = symbolVal (Proxy @x) : syms @xs
main :: IO ()
main = do
  let np = Identity 1 :* Identity "two" :* Identity 'c' :* Nil :: NP Identity '[Int, String, Char]
  print np
  print (hcollapse (hcmap (Proxy @Show) (Const . show . runIdentity) np))
  print (htraverse (\(Identity x) -> if True then Just (Just x) else Nothing) np)
  print (hzip np (hmap (\(Identity x) -> [x, x]) np))
  let e = Add (Lit 3) (Neg (Add (Lit 1) (Lit 2)))
  print (fromSOP (toSOP e) == e, size e)
  let d = insertD (TList TInt) (Identity [1, 2]) (insertD TStr (Identity "s") (insertD TInt (Identity 5) (insertD TInt (Identity 4) (DMap []))))
  print (runIdentity <$> lookupD TInt d, runIdentity <$> lookupD (TList TInt) d, fmap runIdentity (lookupD (TList TStr) d))
  putStrLn (case d of DMap xs -> unwords [showBy t v | Some t (Identity v) <- xs])
  mapM_ putStrLn (gdesc (Proxy :: Proxy (Rep Expr)))
  print (syms @(Sort '["pear", "apple", "fig", "apple", "zoo"]))
