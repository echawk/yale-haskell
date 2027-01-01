{-# LANGUAGE UndecidableInstances, StandaloneDeriving, DeriveAnyClass, DerivingStrategies, DerivingVia, DeriveGeneric, DefaultSignatures #-}
module Main where
import Data.Functor.Const
import Data.Functor.Identity
import Data.Monoid
import GHC.Generics (Generic)
-- barbies / higher-kinded data
data Person f = Person { name :: f String, age :: f Int, tags :: f [Char] }
deriving instance (Show (f String), Show (f Int)) => Show (Person f)
deriving instance (Eq (f String), Eq (f Int)) => Eq (Person f)
deriving instance (Ord (f String), Ord (f Int)) => Ord (Person f)
btrav :: Applicative e => (forall a. f a -> e (g a)) -> Person f -> e (Person g)
btrav h (Person a b c) = Person <$> h a <*> h b <*> h c
bmap :: (forall a. f a -> g a) -> Person f -> Person g
bmap h = runIdentity . btrav (Identity . h)
newtype Fix f = In (f (Fix f))
deriving instance Show (f (Fix f)) => Show (Fix f)
deriving instance Eq (f (Fix f)) => Eq (Fix f)
deriving instance (Eq (Fix f), Ord (f (Fix f))) => Ord (Fix f)
data Ex r = L Int | Ad r r | Mu r r deriving (Show, Eq, Ord, Functor, Foldable, Traversable)
cata :: Functor f => (f a -> a) -> Fix f -> a
cata g (In x) = g (fmap (cata g) x)
data Cofree f a = a :< f (Cofree f a)
infixr 5 :<
deriving instance (Show a, Show (f (Cofree f a))) => Show (Cofree f a)
deriving instance (Eq a, Eq (f (Cofree f a))) => Eq (Cofree f a)
deriving instance Functor f => Functor (Cofree f)
deriving instance Foldable f => Foldable (Cofree f)
ann :: Functor f => (f a -> a) -> Fix f -> Cofree f a
ann g (In x) = let y = fmap (ann g) x in g (fmap (\(a :< _) -> a) y) :< y
newtype App f a = App (f a) deriving newtype (Functor, Applicative)
instance (Applicative f, Semigroup a) => Semigroup (App f a) where App a <> App b = App ((<>) <$> a <*> b)
instance (Applicative f, Monoid a) => Monoid (App f a) where mempty = App (pure mempty)
newtype Val = Val (Maybe String) deriving stock (Show, Eq) deriving (Semigroup, Monoid) via (App Maybe String)
class Pretty a where { pretty :: a -> String; default pretty :: Show a => a -> String; pretty = ("<" ++) . (++ ">") . show }
data Col = Red | Green deriving stock (Show, Eq, Ord, Enum, Bounded) deriving anyclass Pretty
deriving anyclass instance Show (f (Fix f)) => Pretty (Fix f)
instance (Pretty a, Pretty (f a)) => Pretty (Cofree2 f a) where pretty (C2 a x) = pretty a ++ pretty x
data Cofree2 f a = C2 a (f a)
instance Pretty a => Pretty (Maybe a) where pretty = foldMap pretty
main = do
  let p = Person (Just "ann") (Just 3) Nothing; e = In (Ad (In (L 1)) (In (Mu (In (L 2)) (In (L 3)))))
  print p
  print (btrav (fmap Identity) p, p == p, compare p (bmap (const Nothing) p))
  print (btrav (fmap Identity) p { tags = Just "xy" })
  print (getSum (getConst (btrav (Const . Sum . length) p)))
  print (e, e == e, compare e (In (L 0)))
  let g = \x -> case x of { L n -> n; Ad a b -> a + b; Mu a b -> a * b }
  print (cata g e, ann g e, sum (ann g e), fmap negate (ann g (In (L 4))))
  print (Val (Just "a") <> mempty <> Val (Just "b"), Val Nothing <> Val (Just ""))
  putStrLn (pretty Red ++ pretty e ++ pretty (C2 Green (Just Red)))
