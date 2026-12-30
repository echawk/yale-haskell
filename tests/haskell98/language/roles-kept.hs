{-# LANGUAGE RoleAnnotations, DerivingVia, TypeFamilies, GADTs, QuantifiedConstraints #-}
-- Right uses of coerce and of role annotations: a phantom parameter may be
-- any type, a representational one a newtype apart, a nominal one the same.
import Data.Coerce
import Data.Functor.Compose
import Data.IORef
import Data.Monoid
import qualified Data.Functor.Const as C
import qualified Data.Map as M
import Foreign.Ptr

newtype Age = Age Int deriving (Eq, Ord, Show)

type role Tagged phantom representational
data Tagged t a = Tagged a deriving Show

type role Key nominal
newtype Key a = Key Int deriving Show

type role App representational nominal
data App f a = App (f a)

type role Partly _ nominal
data Partly f a = Partly (f Int)

data (a :&: b) = a :&: b deriving Show
type role (:&:) nominal representational

data Rec a = End | Rec a (Rec a) deriving Show

class C a where { meth :: a -> F a; list :: [a] -> Int }
type family F a
type instance F Int = Bool
type instance F Age2 = Bool
instance C Int where { meth = (> 0); list = length }
newtype Age2 = Age2 Int deriving C

newtype P a = P (Maybe a) deriving newtype (Functor, Applicative, Monad, Show)

quantified :: (forall a b. Coercible a b => Coercible (g a) (g b)) => g Int -> g Age
quantified = coerce

main :: IO ()
main = do
  print (coerce (Tagged 'x' :: Tagged Int Char) :: Tagged Bool Char)
  print (coerce (Tagged 1 :: Tagged Int Int) :: Tagged Bool Age)
  print (coerce (Key 3 :: Key Int) :: Key Age)          -- its constructor is known here
  print (coerce (M.fromList [('a', 1 :: Int)]) :: M.Map Char Age)
  print (coerce (True :&: (2 :: Int)) :: Bool :&: Age)
  print (coerce (Rec (1 :: Int) End) :: Rec Age)
  print (coerce (Compose [Just (1 :: Int)]) :: [Maybe Age])
  print (coerce (C.Const 'c' :: C.Const Char Int) :: C.Const Char Bool)
  print (quantified (Just 1))
  print (getSum (foldMap coerce [1 :: Int, 2, 3]) :: Int)
  print (meth (Age2 3), list [Age2 1, Age2 2])
  print (P (Just 1) >>= \x -> pure (x + 1 :: Int))
  r <- newIORef (5 :: Int)
  readIORef (coerce r :: IORef Age) >>= print
  print (coerce (nullPtr :: Ptr Int) == (nullPtr :: Ptr Char))
