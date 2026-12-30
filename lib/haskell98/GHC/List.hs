-- GHC.List (base): the list functions, and List, the list type
-- constructor by name.
module GHC.List (
    List, (!!), (++), all, and, any, augment, break, build, concat,
    concatMap, cycle, drop, dropWhile, elem, filter, foldl, foldl',
    foldl1, foldl1', foldr, foldr', foldr1, head, init, iterate,
    iterate', last, length, lookup, map, maximum, minimum, notElem,
    null, or, product, repeat, replicate, reverse, scanl, scanl',
    scanl1, scanr, scanr1, span, splitAt, sum, tail, take, takeWhile,
    uncons, unzip, unzip3, zip, zip3, zipWith, zipWith3
  ) where

import Data.List
import GHC.Exts (build, augment)
import qualified Data.Foldable as F (foldr')

type List = []

foldr' :: (a -> b -> b) -> b -> [a] -> b
foldr' = F.foldr'
