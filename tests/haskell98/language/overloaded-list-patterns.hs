-- OverloadedLists: patterns and ranges as well as literals.
{-# LANGUAGE OverloadedLists, TypeFamilies, ViewPatterns #-}
import qualified Data.Map as M
import qualified Data.Set as S
import GHC.Exts (IsList(..))
m :: M.Map String Int
m = [("a",1),("b",2)]
s :: S.Set Int
s = [3,1,2,1]
newtype Bag = Bag [Int] deriving Show
instance IsList Bag where { type Item Bag = Int; fromList = Bag; toList (Bag x) = x }
f :: Bag -> Int
f [] = 0
f [x] = x
f (toList -> xs) = sum xs
main = do { print m; print s; print ([1..5] :: Bag); print (f [4]); print (f [1,2,3]); print (length ([1,2] :: [Int])) }
