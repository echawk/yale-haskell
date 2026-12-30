-- equalities in constructors' contexts, derived Functor through other types
{-# LANGUAGE GADTs, DeriveFunctor, DeriveTraversable, DeriveAnyClass, DerivingStrategies, RankNTypes, MultiParamTypeClasses, StandaloneDeriving #-}
module Main where
data EQUAL x y where EQUAL :: x~y => EQUAL x y
foo :: EQUAL x y -> x -> y
foo EQUAL x = x
data Pair p where Pair :: p~(a,b) => a -> b -> Pair p
fs :: Pair (a,b) -> a
fs (Pair x _) = x
un :: Pair p -> p
un (Pair x y) = (x, y)
data T a = (a ~ ()) => T | (a ~ Int) => TI Int | O a
t :: T a -> a
t T = ()
t (TI n) = n
t (O a) = a
data V a = V [a] deriving (Functor, Show, Foldable, Traversable)
data C x a = C (V (P x a)) deriving (Functor, Foldable, Traversable)
data P x a = P (x a) deriving (Functor, Foldable, Traversable)
newtype Cp f g a = Cp (f (g a)) deriving (Functor)
data D f a = D (Cp f Maybe a) (Either Int a) deriving Functor
deriving instance Show (x a) => Show (P x a)
deriving instance Show (x a) => Show (C x a)
class Cls a b where { cn :: a -> b -> String; cn _ _ = "dflt" }
deriving anyclass instance Cls Int Bool
type m ~> n = forall a. m a -> n a
class MT t where lft :: Monad m => m ~> t m
data StateT s m a = StateT { runStateT :: s -> m (a, s) }
instance MT (StateT s) where
  lft xM = StateT $ \ s -> do { x <- xM ; return (x,s) }
newtype OS s m a = OS { runOS :: StateT s m a } deriving newtype (MT)
main = do
  print (foo EQUAL 'x', fs (Pair 'a' True), un (Pair 1 "b"))
  print (t T, t (TI 3), t (O 'c'))
  print (fmap (+1) (C (V [P [1,2], P []])), sum (C (V [P (Just 3)])))
  case fmap (+1) (D (Cp [Just 1]) (Right 2)) of D (Cp x) y -> print (x, y)
  putStrLn (cn (1 :: Int) True)
  runStateT (runOS (lft (print 5))) 'x' >>= print
