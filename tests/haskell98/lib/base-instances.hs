{-# LANGUAGE DerivingVia, DeriveGeneric, StandaloneDeriving #-}
-- base's instances for its own wrapper types
import Control.Applicative
import Control.Arrow (Kleisli(..), loop)
import Control.Monad.Fix
import Control.Monad.Zip
import Data.Bits
import Data.Coerce
import Data.Complex
import Data.Functor.Classes
import Data.Functor.Compose
import Data.Functor.Identity
import qualified Data.Functor.Product as F
import qualified Data.Functor.Sum as F
import Data.Ix
import Data.List.NonEmpty (NonEmpty(..))
import Data.Monoid
import Data.Ord
import Data.Proxy
import qualified Data.Semigroup as S
import Data.String
import Data.Type.Coercion
import Data.Type.Equality
import Data.Void
import Foreign.C.Types
import Foreign.Marshal
import Foreign.Storable
import GHC.Generics (Generic, Generically(..), Par1(..), U1(..), (:*:)(..), M1(..), from)

data Stats = Stats { count :: Sum Int, best :: S.Max Int, names :: [String] }
  deriving (Show, Generic)
  deriving (Semigroup) via (Generically Stats)

roundTrip :: (Eq a, Show a, Read a) => a -> IO ()
roundTrip x = do
  putStrLn (show x)
  putStrLn (if read (" ( " ++ show x ++ ") ") == x then "  read back" else "  DIFFERS")

stored :: (Storable a, Show a) => a -> IO ()
stored x = alloca (\p -> poke p x >> peek p >>= \y -> print (sizeOf x, alignment x, y))

main :: IO ()
main = do
  putStrLn "-- numbers"
  print (Identity 7 `div` 2, toRational (Const 2.5 :: Const Double ()), sqrt (Down 16), [Identity 'a' ..  Identity 'd'])
  print (minBound :: Down Bool, maxBound :: Sum Int8', (minBound, maxBound) :: (All, Any))
  print (range (Identity 1, Identity 3), index (Const 2, Const 9 :: Const Int ()) (Const 5), inRange (CInt 1, CInt 4) 5)
  print (popCount (Identity (255 :: Int)), Const 6 .&. (Const 3 :: Const Int ()), shiftL (Down 1) 4 :: Down Int)
  print (Ap (Just 3) + Ap (Just 4) * 2, (minBound, maxBound) :: (Ap Identity Bool, Ap Identity Bool), Alt [1, 2] <|> Alt [3])
  print (succ (S.Max 3), [S.Min 1 .. S.Min 4], fromEnum (S.First 'a'))
  putStrLn "-- read"
  roundTrip (Identity (-3))
  roundTrip (Just (Const "x" :: Const String Int))
  roundTrip [Down 2.5]
  roundTrip (Sum 1, Product 2, Dual "d", All True, Any False)
  roundTrip (First (Just 1), Last (Nothing :: Maybe Int))
  roundTrip (Compose [Just 1, Nothing])
  roundTrip (F.Pair [1] (Just 2))
  roundTrip [F.InL (Just 1), F.InR [2, 3]]
  roundTrip (Alt (Just 1), Ap [2])
  roundTrip (U1 :*: Par1 'x')
  roundTrip (Refl :: Int :~: Int, HRefl :: Int :~~: Int)
  putStrLn "-- storable"
  stored (1.5 :+ 2.5 :: Complex Double)
  stored (Identity (3 :: CInt))
  stored (Down 'c')
  putStrLn "-- monads"
  print (("a", "b", 1) >>= \x -> ("c", "d", x + 1), (,,,) "p" "q" "r" (+ 1) <*> ("s", "t", "u", 41))
  print (mzipWith (,) (Sum 1) (Sum 'x'), mzip (1 :+ 2) (3 :+ 4), munzip (Dual (1, 'c')))
  print (fmap (take 4) (mfix (\xs -> Right (1 : map (* 2) xs) :: Either () [Int])), take 3 (S.getMax (mfix (\xs -> S.Max (1 : xs)))))
  print (fmap (take 3) (mfix (\x -> (1 : x) :| [2 : x])))
  runKleisli (loop (Kleisli (\(n, ds) -> print n >> return (take n ds, n : ds)))) 3 >>= print
  print (Left 1 <> Right 'a' <> Left 2 :: Either Int Char, getAp (Ap (Just "x") <> Ap (Just "y")))
  putStrLn "-- lifted classes"
  print (liftCompare compare (Down 1) (Down 2), liftEq (==) (1 :+ 2) (1 :+ 3), compare1 (1, 'x', 2) (1, 'x', 3))
  putStrLn (showsPrec1 11 (1 :+ 2) "" ++ showsPrec1 11 (Down 'x') "" ++ showsPrec1 0 (1, 'c', "s") "" ++ showsPrec2 0 (1, 2, 'c', "s") "")
  print (readsPrec1 0 "(1,'c',5) rest" :: [((Int, Char, Int), String)])
  print (testEquality (Refl :: Int :~: Int) Refl, fmap (`coerceWith` (3 :: Int)) (testCoercion (Coercion :: Coercion Int Int) (Coercion :: Coercion Int (Sum Int))))
  putStrLn "-- the rest"
  print (Stats 1 2 ["a"] <> Stats 3 1 ["b"])
  print (fromString "abc" :: Identity String, reads "x" :: [(Void, String)], [minBound .. maxBound :: Proxy ()])
  print (Identity [1] <> Identity [2], mempty :: Compose Maybe [] Int')
type Int8' = Bool
type Int' = Int
