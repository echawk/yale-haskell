module Main where
import GHC.Ix (Ix(unsafeIndex, range, index, inRange, unsafeRangeSize), indexError)
import Data.Ix (rangeSize)
import Data.Array
import Control.Exception
data C = C !Int !Int deriving (Eq, Ord, Show)
instance Ix C where
  unsafeIndex (C a b, C c d) (C r k) = unsafeIndex (a, c) r * unsafeRangeSize (b, d) + unsafeIndex (b, d) k
  index b i | inRange b i = unsafeIndex b i
            | otherwise = indexError b i "C"
  inRange (C a b, C c d) (C r k) = inRange (a, c) r && inRange (b, d) k
  range (C a b, C c d) = [C r k | r <- [a .. c], k <- [b .. d]]
  unsafeRangeSize (C a b, C c d) = (c - a + 1) * (d - b + 1)
data E = P | Q | R deriving (Eq, Ord, Show, Ix)
main = do
  let b = (C 1 1, C 2 3)
  print (index b <$> range b, rangeSize b, unsafeRangeSize (P, R), unsafeRangeSize ((1, 'a'), (3, 'c')))
  let a = listArray b [1 ..] :: Array C Int
  print (a ! C 2 2, accumArray (+) 0 b [(C 1 2, 3), (C 1 2, 4)] ! C 1 2)
  r <- try (print (a ! C 3 1)) :: IO (Either ErrorCall ())
  putStrLn (either (\(ErrorCall m) -> m) (const "?") r)
