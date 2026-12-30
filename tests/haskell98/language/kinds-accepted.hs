{-# LANGUAGE GHC2021, DataKinds, TypeFamilies, GADTs, QuantifiedConstraints, UndecidableInstances, DefaultSignatures #-}
-- Right programs whose kinds are not all * -> *: the kind check
-- (tdecl/kinds.mumble) refuses none of them.
module Main where
import Data.Kind (Type, Constraint)
import Data.Proxy (Proxy (..))
import Data.Functor.Identity (Identity (..))
import Data.Functor.Const (Const (..))

-- kinds found from a use further on, and through each other
newtype Fix f = Fix (f (Fix f))
data Rose f a = Rose a (Branches f a)
newtype Branches f a = Branches (f (Rose f a))
newtype Compose f g a = Compose { getCompose :: f (g a) }
data Free f a = Pure a | Free (f (Free f a))
data Nest f a = Flat (f a) | Nest (Nest (Compose f Maybe) a)

-- a type parameter that nothing constrains has any kind (PolyKinds)
data Tagged t a = Tagged a
tagInt :: Tagged Int Char
tagInt = Tagged 'i'
tagMaybe :: Tagged Maybe Char
tagMaybe = Tagged 'm'
tagLit :: Tagged "lit" Char
tagLit = Tagged 'l'

-- used at two kinds by a declaration that defines it, with its signature
type T :: k -> Type
data T a where
  TInt :: T Int
  TApp :: T f -> T a -> T (f a)
  TMaybe :: T Maybe
depth :: T a -> Int
depth TInt = 1
depth TMaybe = 1
depth (TApp f a) = depth f + depth a

-- natural transformations, partially applied synonyms
type f ~> g = forall x. f x -> g x
type Id = Identity
type Err = Either String
type Two f = Compose f f
first :: [] ~> Maybe
first [] = Nothing
first (x : _) = Just x
two :: Two Maybe Int -> Maybe Int
two (Compose m) = m >>= id
hoist :: Functor g => (f ~> g) -> Free f a -> Free g a
hoist _ (Pure a) = Pure a
hoist h (Free x) = Free (fmap (hoist h) (h x))
size :: Foldable f => Free f a -> Int
size (Pure _) = 1
size (Free x) = 1 + foldr (\c n -> size c + n) 0 x

-- constraints as arguments and results
data Dict (c :: Constraint) where Dict :: c => Dict c
data Some (c :: Type -> Constraint) where Some :: c a => a -> Some c
type Both a = (Show a, Num a)
showSome :: Some Show -> String
showSome (Some a) = show a
both :: Both a => a -> String
both a = show (a + 1)
withDict :: Dict (Show a) -> a -> String
withDict Dict a = show a
instance (forall a. Show a => Show (f a)) => Show (Wrap f) where
  show (Wrap x) = "Wrap " ++ show x
newtype Wrap f = Wrap (f Int)

-- a class of constructors, of transformers, of indices
class HFunctor h where hmap :: (f ~> g) -> h f -> h g
newtype At a f = At (f a)
instance HFunctor (At a) where hmap h (At x) = At (h x)
class Lift t where lift' :: Monad m => m a -> t m a
newtype MaybeT m a = MaybeT { runMaybeT :: m (Maybe a) }
instance Lift MaybeT where lift' m = MaybeT (fmap Just m)
class Named (a :: k) where name :: Proxy a -> String
instance Named Int where name _ = "Int"
instance Named Maybe where name _ = "Maybe"
instance {-# OVERLAPPING #-} Named (Maybe Char) where name _ = "Perhaps Char"
instance Named 'True where name _ = "'True"
instance (Named f, Named a) => Named (f a) where
  name (_ :: Proxy (f a)) = name (Proxy :: Proxy f) ++ " " ++ name (Proxy :: Proxy a)

-- families, a length-indexed vector, a list of types
type family Elem (c :: Type) :: Type where
  Elem [a] = a
  Elem (f a) = a
type family Map (f :: a -> b) (xs :: [a]) :: [b] where
  Map f '[] = '[]
  Map f (x ': xs) = f x ': Map f xs
data HList (ts :: [Type]) where
  Nil :: HList '[]
  (:&) :: t -> HList ts -> HList (t ': ts)
infixr 5 :&
heads :: HList (Map Maybe '[Int, Bool]) -> (Maybe Int, Maybe Bool)
heads (a :& b :& Nil) = (a, b)
data Nat = Z | S Nat
data Vec (n :: Nat) a where
  VNil :: Vec 'Z a
  VCons :: a -> Vec n a -> Vec ('S n) a
toList :: Vec n a -> [a]
toList VNil = []
toList (VCons a v) = a : toList v
headOf :: [a] -> Elem [a]
headOf = head

-- functions and tuples as constructors
newtype Reader r a = Reader ((->) r a)
pairUp :: Functor ((,) b) => (b, Int) -> (b, Int)
pairUp = fmap (+ 1)
konst :: Const Int Maybe -> Int
konst (Const n) = n

main :: IO ()
main = do
  print (case (tagInt, tagMaybe, tagLit) of (Tagged a, Tagged b, Tagged c) -> [a, b, c])
  print (depth (TApp TMaybe (TApp TMaybe TInt)))
  print (first "xyz", two (Compose (Just (Just 3))))
  print (size (hoist first (Free [Free [Pure 'a'], Pure 'b'])))
  putStrLn (showSome (Some (1 :: Int)) ++ both (2 :: Int) ++ withDict Dict 'c')
  print (Wrap (Just 4))
  print (case hmap first (At "q") of At m -> m)
  print =<< runMaybeT (lift' (return 'r'))
  putStrLn (name (Proxy :: Proxy (Maybe Int)) ++ ", " ++ name (Proxy :: Proxy 'True) ++ ", " ++ name (Proxy :: Proxy (Maybe Char)))
  print (heads (Just 1 :& Just True :& Nil))
  print (toList (VCons 'a' (VCons 'b' VNil)), headOf "s")
  print (case Reader length of Reader f -> f "abc", pairUp ('p', 1), konst (Const 5))
