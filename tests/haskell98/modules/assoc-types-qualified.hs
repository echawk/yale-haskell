{-# LANGUAGE TypeFamilies #-}
-- Associated types listed among a class's methods, in an export and an
-- import list; and an instance of a class known by its qualified name only,
-- whose associated types are the class's, though a type here has the name.
import AssocMixA (Gen(gen, Kid2), Kid, useKid)
import qualified AssocMixA as A

data S = Here deriving Show

instance Gen Int where
  newtype Kid Int = KI Int
  type Kid2 Int = Bool
  gen = KI

f :: Kid Int -> Kid2 Int
f (KI n) = n > 2

instance A.G2 Bool where
  data S Bool = SB S
  mk _ = SB Here

g :: A.S Bool -> S
g (SB x) = x

main :: IO ()
main = do
  print (f (useKid 3))
  print (g (A.mk True))
