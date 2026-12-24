-- a declaration quote with a class, GADT, type families, deriving
-- strategies and an operator of its own.
{-# LANGUAGE TemplateHaskell, TypeFamilies, GADTs, KindSignatures, StandaloneDeriving, DefaultSignatures, MultiParamTypeClasses, FunctionalDependencies, DerivingStrategies, GeneralizedNewtypeDeriving, RankNTypes, FlexibleInstances, FlexibleContexts, PatternSynonyms #-}
module Main where
import Language.Haskell.TH
import qualified Data.Kind as K
$( [d|
  infixl 6 |+|
  (|+|) :: Int -> Int -> Int
  a |+| b = a * 10 + b
  {-# INLINE (|+|) #-}
  data Sh = Ci { rad :: !Double } | Sq Double Double deriving (Show, Eq, Ord)
  newtype Age = Age Int deriving stock Show deriving newtype (Num, Eq)
  type Pt a = (a, a)
  class Area s where
    area :: s -> Double
    area _ = 0
    name' :: s -> String
  instance Area Sh where
    area (Ci r) = 3 * r * r
    area (Sq a b) = a * b
    name' _ = "sh"
  class Cv a b | a -> b where { cv :: a -> b }
  instance Cv Int String where { cv = show }
  data Ex = forall a. Show a => Ex a
  data G a where { GI :: Int -> G Int; GB :: Bool -> G Bool }
  deriving instance Show (G a)
  type family F a where { F Int = Bool; F Bool = Int }
  class Co c where { type El c :: K.Type; hd :: c -> El c }
  instance Co [a] where { type El [a] = a; hd = head }
  ev :: G a -> a
  ev (GI n) = n
  ev (GB b) = b
  sw :: Pt a -> Pt a
  sw (x, y) = (y, x)
  ap :: (forall x. x -> x) -> (Int, Bool)
  ap f = (f 1, f True)
  |] )
f :: F Int -> F Bool
f b = if b then 1 else 0
main = do
  print (1 |+| 2 |+| 3, Ci 2, Sq 1 2 < Ci 1, Age 3 + 4)
  print (map area [Ci 1, Sq 2 3], name' (Ci 1), cv (3 :: Int))
  putStrLn (concat [ "e" | _ <- [1,2] ]) 
  print (GI 4, GB True, ev (GI 4), ev (GB False), f True, hd "xyz", sw (1,2), ap id)
