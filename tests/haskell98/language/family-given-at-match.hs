{-# LANGUAGE ConstraintKinds, GADTs, TypeFamilies #-}
-- A GADT match settles which constraint a given type family is (GHC's
-- tcrun043, and more).
import Data.Kind (Constraint)

data T
data F
data L a

data G a where
  Tish :: G T
  Fish :: G F
  List :: G a -> G (L a)

type family Needs a b :: Constraint
type instance Needs T b = Show b
type instance Needs F b = (Num b, Eq b)
type instance Needs (L a) b = Needs a b

g :: Needs a b => G a -> b -> Either String b
g Tish x = Left (show x)
g Fish x = Right (if x == 0 then x + 1 else x * 2)
g (List t) x = g t x

h :: (Needs a b, Ord b) => G a -> b -> b -> String
h Tish x y = if x < y then show x else show [x, y]
h Fish x y = if x + y > x then "more" else "not more"
h (List _) x y = if x > y then "gt" else "le"

main :: IO ()
main = do
  print (g Tish 'c')
  print (g Fish 0, g Fish 2.5)
  print (g (List (List Tish)) True, g (List Fish) (4 :: Integer))
  putStrLn (h Tish 1 2 ++ h Tish 'b' 'a' ++ h Fish 3 0 ++ h (List Fish) 2 1)
