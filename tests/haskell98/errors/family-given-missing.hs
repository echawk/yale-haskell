{-# LANGUAGE ConstraintKinds, GADTs, TypeFamilies #-}
-- The match on Any settles nothing about the family.
import Data.Kind (Constraint)

data T
data G a where
  Tish :: G T
  Any :: G a

type family Needs a b :: Constraint
type instance Needs T b = Show b

g :: Needs a b => G a -> b -> Either String b
g Tish x = Left (show x)
g Any x = Right (x + 1)

main :: IO ()
main = print (g Tish 3)
