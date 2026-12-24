{-# LANGUAGE TypeFamilies #-}
module Main where
import qualified Data.Ix as I
class Coll c where { data Ix c; ix :: Int -> Ix c; un :: Ix c -> Int }
instance Coll [a] where { data Ix [a] = LIx Int; ix = LIx; un (LIx n) = n }
data D = A | B | C deriving (Eq, Ord, Show, I.Ix)
main = print (un (ix 3 :: Ix [Int])) >> print (I.range (A, C))
