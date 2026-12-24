{-# LANGUAGE TypeFamilies, GADTs, DataKinds #-}
module Main where
import Data.Kind (Type)
data family G a b
data instance G [a] b where
  G1 :: Int -> G [a] Int
  G2 :: a -> b -> G [a] b
  G3 :: { gx :: Bool } -> G [a] Bool
data instance G Int :: Type -> Type where
  H1 :: c -> G Int c
  H2 :: Show c => c -> G Int [c]
ev :: G [Int] b -> b
ev (G1 n) = n + 1
ev (G2 a b) = b
ev (G3 x) = not x
sh :: G Int c -> String
sh (H1 _) = "H1"
sh (H2 x) = show x
class C a where { data D a; f :: a -> D a }
instance C Int where { data D Int where { C1 :: Int -> D Int; C2 :: D Int }; f = C1 }
un :: D Int -> Int
un (C1 n) = n
un C2 = 0
main :: IO ()
main = do
  print (ev (G1 3), ev (G2 1 'x'), ev (G3 True), gx (G3 False))
  putStrLn (sh (H1 'c') ++ sh (H2 True))
  print (un (f 5), un C2)
