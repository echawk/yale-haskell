{-# LANGUAGE GHC2021, TypeFamilies, GADTs, QuantifiedConstraints, DerivingVia #-}
-- Right uses of coerce, GHC 9.4.7's output: type/coercions.mumble refuses
-- none of them.
module Main (main) where
import Data.Coerce
import Data.Functor.Compose
import Data.Functor.Const
import Data.Functor.Identity
import Data.IORef
import Data.Kind (Type)
import Data.Int
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map as M
import Data.Monoid
import Data.Ord (Down (..))
import Data.Proxy
import qualified Data.Semigroup as S
import Data.Type.Equality
import Control.Applicative
import Control.Arrow (Kleisli (..))
import Control.Monad.State
import Control.Monad.Reader
import Control.Monad.Writer
import Control.Monad.Except
import Foreign.C.Types
import Foreign.Ptr

newtype Age = Age Int deriving (Show, Eq, Ord)
newtype Years = Years Age deriving Show
newtype Pred a = Pred (a -> Bool)
newtype Wrap f a = Wrap (f a)
newtype Fix f = Fix (f (Fix f))
newtype Parser s a = Parser (StateT s Maybe a)
data Box a = Box a [a] deriving Show
data Tagged (t :: Type) a = Tagged a deriving Show
data P2 t = P2 deriving Show
data Under t = Under (P2 t) Int deriving Show
newtype Poly = Poly (forall a. a -> a)
data Rose a = Rose a [Rose a] deriving Show

-- by what is around: a constraint, an equality, a match
via :: Coercible a b => [a] -> [b]
via = coerce
equal :: a :~: b -> Maybe a -> Maybe b
equal Refl = coerce
data E a where { EI :: Int -> E Int; EA :: Age -> E Age }
ev :: E a -> a
ev (EI n) = coerce (Age n)
ev (EA n) = coerce (3 :: Int)
class Coercible (Rep a) a => HasRep a where
  type Rep a
  un :: a -> Rep a
  mk :: Rep a -> a
  mk = coerce
instance HasRep Age where { type Rep Age = Int; un = coerce }
lift1 :: (forall x y. Coercible x y => Coercible (f x) (f y)) => f Int -> f Age
lift1 = coerce
foldMap' :: (Foldable t) => (a -> Int) -> t a -> Int
foldMap' f = getSum . foldMap (coerce f)
runP :: Parser s a -> s -> Maybe (a, s)
runP = coerce
mapFix :: Fix f -> f (Fix f)
mapFix = coerce
inBox :: forall f a. Box (Wrap f a) -> Box (f a)
inBox = coerce
phantom :: Tagged t a -> Tagged u a
phantom = coerce
sumOf :: [Int] -> Int
sumOf xs = coerce (mconcat (coerce xs :: [Sum Int]))
sortDown :: M.Map k Age -> M.Map k Int
sortDown = coerce

main :: IO ()
main = do
  print (isInt (Age 6), with (Coerces :: Coerces Int Age) 3, same (Same (Age 2)))
  r <- newIORef (Age 1)
  print =<< readIORef (coerce r :: IORef Int)
  print (coerce (3 :: Int) :: Age, coerce (Years (Age 4)) :: Int, coerce (5 :: Int) :: Years)
  print (coerce (Box (Age 1) [Age 2]) :: Box Int)
  print (coerce (Under P2 3 :: Under Int) :: Under Bool, coerce (Tagged 'a' :: Tagged Int Char) :: Tagged () Char)
  print (coerce (Rose (Age 1) [Rose (Age 2) []]) :: Rose Int)
  print (via [Age 1] :: [Int], ev (EI 5), ev (EA (Age 5)))
  print (un (Age 9), mk 8 :: Age)
  print (lift1 (Just 3), foldMap' (+ 1) [1, 2, 3], runP (Parser (StateT (\s -> Just ('x', s + 1)))) (1 :: Int))
  print (inBox (Box (Wrap (Just 'b')) []), phantom (Tagged 'c' :: Tagged Int Char) :: Tagged Bool Char)
  print (sumOf [1, 2, 3], sortDown (M.fromList [('a', Age 1)]))
  print (coerce (Just (Down (3 :: Int))) :: Maybe Int, coerce [Identity 'a'] :: String)
  print (coerce (Const 'x' :: Const Char Int) :: Const Char Bool, coerce (Compose [Just (Age 1)]) :: [Maybe Int])
  print (coerce (Any True, All False) :: (Bool, Bool), coerce (Product (2 :: Int)) :: Sum Int)
  print (coerce (S.Max 'a', S.Min 'b') :: (Char, Char), coerce (First (Just 'f')) :: Maybe Char)
  print ((coerce (Endo (+ (1 :: Int))) :: Age -> Age) (Age 1), coerce (Dual "x") :: String)
  print (coerce (ZipList [1 :: Int]) :: [Age], (coerce (Pred (even :: Int -> Bool)) :: Age -> Bool) (Age 4))
  print (coerce (CInt 3) :: Int32, coerce (CDouble 1.5) :: Double, coerce (Age 1 :| [Age 2]) :: NonEmpty Int)
  print =<< (runKleisli (coerce ((\x -> return (x + 1)) :: Int -> IO Int)) (Age 2) :: IO Int)
  print (either id show (runExcept (coerce (Right 3 :: Either String Int)) :: Either String Age) `seq` ())
  print (coerce (Left 'l' :: Either Char Age) :: Either Char Int, runWriter (coerce ('w', "log")) :: (Char, String))
  print (getAlt (coerce [Just 'a', Nothing] & mconcat'))
  where x & f = f x
        mconcat' = mconcat :: [Alt Maybe Char] -> Alt Maybe Char

class Coercible Int a => IsInt a
instance IsInt Age
isInt :: IsInt a => a -> Int
isInt = coerce
data Coerces a b where Coerces :: Coercible a b => Coerces a b
with :: Coerces a b -> a -> b
with Coerces a = coerce a
data Same = forall a. Coercible a Int => Same a
same :: Same -> Int
same (Same a) = coerce a
