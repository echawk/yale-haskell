{-# LANGUAGE DataKinds, GADTs, TypeFamilies, NoStarIsType, UndecidableInstances, StandaloneDeriving #-}
-- an equality with a type family's application in a constructor's
-- context: what a match on the constructor gives
module Main where
import GHC.TypeLits
import Data.Kind (Type)
import Data.Proxy
import Data.Type.Ord (Compare)

data Lo = Lo deriving Show
type family Pick (o :: Ordering) where { Pick 'LT = Lo; Pick 'EQ = Int; Pick 'GT = Bool }
pick :: OrderingI a b -> Pick (Compare a b)
pick LTI = Lo
pick EQI = 0 :: Int
pick GTI = True

type family C a b :: Ordering
type instance C Int Bool = 'LT
type instance C Bool Int = 'GT
data O a b where
  L :: C a b ~ 'LT => a -> b -> O a b
  G :: (C a b ~ 'GT, Show a) => a -> O a b
inCase :: O a b -> Pick (C a b)
inCase o = case o of { L _ _ -> Lo; G x -> length (show x) > 4 }

type family Elt c :: Type
type instance Elt [a] = a
type instance Elt (Maybe a) = a
data Coll c where
  Ints :: (Elt c ~ Int, Show c) => c -> (c -> [Int]) -> Coll c
  Chars :: (Elt c ~ Char) => (c -> String) -> c -> Coll c
total :: Coll c -> Elt c -> String
total (Ints c f) x = show c ++ show (sum (f c) + x)
total (Chars f c) x = x : f c
firstOf :: Coll c -> Maybe (Elt c)
firstOf (Ints c f) = case f c of { (x : _) -> Just x; [] -> Nothing }
firstOf (Chars f c) = Just (if null (f c) then '-' else head (f c))

data Nat' = Z | S Nat'
type family (n :: Nat') :+ (m :: Nat') :: Nat' where { 'Z :+ m = m; 'S n :+ m = 'S (n :+ m) }
data Vec n a where { Nil :: Vec 'Z a; (:>) :: a -> Vec n a -> Vec ('S n) a }
infixr 5 :>
data Split n a where Split :: (i :+ j ~ n) => Vec i a -> Vec j a -> Split n a
join' :: Split n a -> Vec n a
join' (Split a b) = app a b
app :: Vec n a -> Vec m a -> Vec (n :+ m) a
app Nil v = v
app (x :> xs) v = x :> app xs v
toL :: Vec n a -> [a]
toL Nil = []
toL (x :> xs) = x : toL xs

main :: IO ()
main = do
  print (pick (cmpNat (Proxy @1) (Proxy @2)), pick (cmpSymbol (Proxy @"x") (Proxy @"x")) + 1, pick (cmpNat (Proxy @3) (Proxy @2)))
  print (inCase (L (1 :: Int) True), inCase (G True :: O Bool Int))
  putStrLn (total (Ints [1, 2] id) 4); putStrLn (total (Chars id "bc") 'a')
  print (firstOf (Ints (Just 3) (foldr (:) [])), firstOf (Chars (const "") (Just 'x')))
  putStrLn (toL (join' (Split ('a' :> 'b' :> Nil) ('c' :> Nil))))
