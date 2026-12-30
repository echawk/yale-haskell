-- Data.List, Data.List.NonEmpty, Data.Char and Data.Map at their edges.
{-# LANGUAGE ScopedTypeVariables #-}
import Control.Exception
import Data.List
import qualified Data.List.NonEmpty as NE
import qualified Data.Map as M
import Data.Char
import Data.Foldable
import Data.Traversable
import Data.Function
import Data.Ord
import Data.Monoid
tr :: Show a => String -> a -> IO ()
tr n v = do { r <- try (evaluate (let s = show v in length s `seq` s)); putStrLn (n ++ ": " ++ either (\(e :: SomeException) -> "! " ++ takeWhile (/= '\n') (show e)) id r) }
main = do
  let xs = [3, 1, 2 :: Int]; e = [] :: [Int]
  tr "gt" (genericTake (-1) xs, genericDrop (-1) xs, genericSplitAt (-2) xs, genericReplicate (-1) 'x', genericLength xs :: Integer)
  tr "take" (take (-1) xs, drop (-1) xs, splitAt (-1) xs, replicate (-1) 'x', take 10 xs, drop 10 xs, splitAt 2 xs)
  tr "gi" (genericIndex xs (1 :: Integer)); tr "gi2" (genericIndex xs (5 :: Integer)); tr "gi3" (genericIndex xs (-5 :: Integer))
  tr "maxBy" (maximumBy (comparing negate) xs, minimumBy (comparing negate) xs, maximumBy (comparing (const 0)) xs, minimumBy (comparing (const 0)) xs)
  tr "maxByE" (maximumBy compare e); tr "minByE" (minimumBy compare e)
  tr "misc" (isPrefixOf "" "a", isSuffixOf "bc" "abc", isInfixOf "" "", isSubsequenceOf "ac" "abc", stripPrefix "ab" "abc", stripPrefix "x" "abc")
  tr "split" (span even xs, break even xs, dropWhileEnd isSpace "a b  ", partition odd xs, lines "a\n\nb\n", lines "a\n", unlines ["a", "b"], words " a  b ", unwords ["a", "", "b"])
  tr "group" (group [1, 1, 2, 1], groupBy ((==) `on` (`div` 10)) [1, 2, 11, 12, 3], inits "ab", tails "ab", subsequences "abc", permutations [1, 2, 3])
  tr "perm4" (permutations "abcd"); tr "trans" (transpose ["abc", "d", "", "ef"], intercalate ", " ["a", "b"], intersperse ',' "abc", intersperse ',' "")
  tr "sort" (sort "hello", sortBy (comparing Down) xs, sortOn snd [(1, 'b'), (2, 'a')], insert 2 [1, 3], insertBy (comparing negate) 2 [3, 1], nub [1, 2, 1], nubBy (\a b -> a `mod` 3 == b `mod` 3) [1 .. 6], delete 1 [2, 1, 1], [1, 2, 3, 3] \\ [3, 1], union [1, 1, 2] [2, 3, 3], intersect [1, 1, 2] [1])
  tr "zips" (zip3 [1, 2] "ab" [True], zipWith3 (,,) [1] [2] [3], unzip3 [(1, 'a', True)], zip4 [1] [2] [3] [4], zipWith (+) [1, 2] [3], unzip [(1, 'a'), (2, 'b')], lookup 2 [(1, 'a')])
  tr "scan" (scanl (+) 0 xs, scanl1 (+) xs, scanr (+) 0 xs, scanr1 (+) xs, scanl' (+) 0 xs, scanl1 (+) e, scanr1 (+) e, take 4 (iterate (* 2) 1), take 3 (iterate' (* 2) 1), mapAccumL (\a b -> (a + b, a * b)) 0 xs, mapAccumR (\a b -> (a + b, a * b)) 0 xs, unfoldr (\n -> if n > 3 then Nothing else Just (n, n + 1)) 1)
  tr "find" (find even xs, findIndex even xs, elemIndex 2 xs, elemIndices 1 [1, 2, 1], findIndices odd xs, uncons xs, uncons e, singleton 'a', lookup 1 [(1, 2)], zipWith5 (\a b c d e -> a + b + c + d + e) [1] [2] [3] [4] [5])
  tr "fold" (foldl' (flip (:)) [] xs, foldr' (:) [] xs, fold ["a", "b"], foldMap Sum xs, and [], or [], any even xs, all even xs, sum e, product e, concat [[1], [2]], concatMap show xs, notElem 1 xs, asum [Nothing, Just 1, Just 2], msum [[], [1]])
  tr "ne" (NE.head (1 NE.:| [2]), NE.group "aab", NE.toList (NE.map (+ 1) (1 NE.:| [2])), NE.nonEmpty e, NE.groupBy (==) "aab", NE.length (1 NE.:| []), NE.zip (1 NE.:| [2]) (3 NE.:| [4]))
  tr "maps" (M.toList (M.fromListWith (++) [(1, "a"), (2, "b"), (1, "c")]), M.foldrWithKey (\k v a -> k + length v + a) 0 (M.fromList [(1, "a")]), M.lookupMin (M.fromList [(2, 'a'), (1, 'b')]), M.elemAt 0 (M.fromList [(2, 'a')]), M.lookupLE 3 (M.fromList [(2, 'a'), (5, 'b')]), M.splitLookup 2 (M.fromList [(1, 'a'), (2, 'b'), (3, 'c')]))
  tr "chars" (map generalCategory "aA1 _-+$\n\1234", map toTitle "ab\454", isPunctuation '!', isSymbol '+', isSeparator ' ', isAlpha 'é', isAscii 'é', isLatin1 'é', isAsciiUpper 'A', isAsciiLower 'A', isControl '\n', isPrint '\n', isMark '\768', isNumber '½', isLetter 'x')
  tr "words" (zipWith3 zip3 [[1]] ["a"] [[True]], lines "a\r\nb", words "a\tb\nc\160d", zip [1 ..] "ab", last [1, 2], init [1, 2], null [], length "abc", reverse "abc")
  tr "insertAt" ([1, 2, 3] !! 0, elem 3 [1, 2], maximum "hello", minimum "hello", foldr1 (-) [5, 3, 1], foldl1 (-) [5, 3, 1], cycle [1, 2] !! 5, until (> 100) (* 2) 1, gcd 12 18, lcm 4 6)
  tr "cmp" (compare [1, 2] [1], compare (1, 'a') (1, 'b'), max "a" "b", [LT ..], (minBound, maxBound) :: (Bool, Char), comparing snd (1, 2) (2, 1), Down 3 < Down 2, clamp (0, 10) 11)
