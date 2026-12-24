{-# LANGUAGE TemplateHaskell, DataKinds, TypeFamilies, UndecidableInstances, ImplicitParams #-}
module Main where
import Language.Haskell.TH hiding (Type)
import Language.Haskell.TH.Syntax hiding (Type)
import Data.Proxy
import GHC.TypeLits
import Data.Kind
data N = Z | S N
class KN (n :: N) where kn :: Proxy n -> Int
instance KN 'Z where kn _ = 0
instance KN n => KN ('S n) where kn _ = 1 + kn (Proxy :: Proxy n)
$( [d|
    data family DF a
    data instance DF Int = DInt Int Bool deriving Show
    newtype instance DF [a] = DList [a] deriving Show
    class Coll c where { type Elem c; data Ix c; insert :: Elem c -> c -> c; ix :: Int -> Ix c; unix :: Ix c -> Int }
    instance Coll [a] where { type Elem [a] = a; data Ix [a] = LIx Int; insert = (:); ix = LIx; unix (LIx n) = n }
    |] )
two :: Proxy $( [t| 'S ('S 'Z) |] )
two = Proxy
sy :: Proxy $( [t| "hello" |] )
sy = Proxy
nt :: Proxy $( [t| 42 |] )
nt = Proxy
$( [d|
    f :: (?x :: Int) => Int
    f = let ?y = 2 in ?x + ?y |] )
type L = $( [t| '[Int, Bool] |] )
type family Len (l :: [Type]) :: Nat where { Len '[] = 0; Len (x ': xs) = 1 + Len xs }
main :: IO ()
main = do
  print (kn two)
  putStrLn (symbolVal sy)
  print (natVal nt)
  print (DInt 1 True, DList "ab")
  print (insert 'a' "b", unix (ix 3 :: Ix [Int]))
  print (let ?x = 3 in f)
  print (natVal (Proxy :: Proxy (Len L)))
  print $( [| let ?z = 1 :: Int in ?z + 1 |] )
