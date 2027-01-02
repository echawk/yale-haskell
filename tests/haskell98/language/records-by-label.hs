{-# LANGUAGE TypeFamilies, DataKinds, UndecidableInstances, FunctionalDependencies, OverloadedLabels, AllowAmbiguousTypes, ViewPatterns, PatternSynonyms #-}
module Main where
-- extensible records with labels, row constraints, lenses by name, vinyl/superrecord style
import GHC.OverloadedLabels
import GHC.TypeLits
import GHC.Records
import Data.Kind
import Data.Proxy
import Data.Functor.Const
import Data.Functor.Identity
import Data.Type.Equality
data Label (l :: Symbol) = Label
instance (l ~ l') => IsLabel l (Label l') where fromLabel = Label
infix 6 :=
data (l :: Symbol) := (t :: Type) = Label l := t
infixr 5 :&
data Rec (r :: [Type]) where { RNil :: Rec '[]; (:&) :: (l := t) -> Rec r -> Rec ((l := t) ': r) }
type family Get (l :: Symbol) (r :: [Type]) :: Type where
  Get l ((l := t) ': r) = t
  Get l (x ': r) = Get l r
  Get l '[] = TypeError ('Text "no field " ':<>: 'ShowType l)
type family Ix (l :: Symbol) (r :: [Type]) :: Nat where { Ix l ((l := t) ': r) = 0; Ix l (x ': r) = 1 + Ix l r }
class Has (l :: Symbol) (r :: [Type]) t | l r -> t where { get :: Label l -> Rec r -> t; set :: Label l -> t -> Rec r -> Rec r }
instance {-# OVERLAPPING #-} (t ~ t') => Has l ((l := t) ': r) t' where { get _ ((_ := x) :& _) = x; set _ y ((l := _) :& r) = (l := y) :& r }
instance Has l r t => Has l (x ': r) t where { get l (_ :& r) = get l r; set l y (x :& r) = x :& set l y r }
type family All (c :: Type -> Constraint) (r :: [Type]) :: Constraint where { All c '[] = (); All c ((l := t) ': r) = (KnownSymbol l, c t, All c r) }
instance All Show r => Show (Rec r) where
  showsPrec _ r = showChar '{' . go r "" . showChar '}' where
    go :: All Show q => Rec q -> String -> ShowS
    go RNil _ = id
    go ((l := x) :& q) s = showString s . showString (symbolVal l) . showString " = " . shows x . go q ", "
instance All Eq r => Eq (Rec r) where
  RNil == RNil = True
  ((_ := x) :& r) == ((_ := y) :& q) = x == y && r == q
type Lens s t a b = forall f. Functor f => (a -> f b) -> s -> f t
field :: Has l r t => Label l -> Lens (Rec r) (Rec r) t t
field l f r = (\x -> set l x r) <$> f (get l r)
view :: ((a -> Const a a) -> s -> Const a s) -> s -> a
view l = getConst . l Const
over :: ((a -> Identity a) -> s -> Identity s) -> (a -> a) -> s -> s
over l f = runIdentity . l (Identity . f)
type family (++) a b where { '[] ++ b = b; (x ': a) ++ b = x ': (a ++ b) }
append :: Rec a -> Rec b -> Rec (a ++ b)
append RNil b = b
append (x :& a) b = x :& append a b
instance Has l r t => HasField l (Rec r) t where getField = get (Label :: Label l)
type Person = '["name" := String, "age" := Int]
older :: (Has "age" r Int) => Rec r -> Rec r
older = over (field #age) (+ 1)
greet :: (Has "name" r String, Has "age" r Int) => Rec r -> String
greet r = get #name r ++ " is " ++ show (get #age r)
pattern Named :: String -> Rec ("name" := String ': r)
pattern Named n <- (get (Label :: Label "name") -> n)
newtype Fld l = Fld ()
main :: IO ()
main = do
  let p = #name := "Ann" :& #age := 41 :& RNil :: Rec Person
      e = append p (#boss := p :& #pay := (2.5 :: Double) :& RNil)
  print p; print (older p); putStrLn (greet (older e))
  print (view (field #boss . field #name) e, over (field #boss . field #age) negate e)
  print (p == older p, older p == set #age 42 p)
  print (getField @"age" p, natVal (Proxy @(Ix "pay" (Person ++ '["boss" := (), "pay" := ()]))))
  case p of { Named n -> putStrLn n }
  print (get #pay e + 1)
