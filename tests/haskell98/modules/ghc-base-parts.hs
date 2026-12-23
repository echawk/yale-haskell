-- Modules of GHC's base that programs name: each is there and exports what
-- it is imported for.
module Main where

import qualified Control.Monad.ST.Lazy as L
import qualified Data.STRef.Lazy as L
import GHC.Classes (compareInt, eqInt)
import GHC.Enum (boundedEnumFrom)
import GHC.Float (word2Double)
import GHC.Exception.Type (ArithException (DivideByZero), divZeroException)
import GHC.IO (unsafeUnmask)
import GHC.Magic (inline, oneShot)
import qualified GHC.OldList as Old
import Numeric (showBin, showHFloat)
import GHC.Num.Integer (integerGcd, integerLog2)
import Control.Exception (getMaskingState, mask_)

count :: [Int]
count = L.runST (do { r <- L.newSTRef 0; let { go = do { n <- L.readSTRef r; L.writeSTRef r (n + 1); if n > 3 then return [] else fmap (n :) go } }; go })

main :: IO ()
main = do
  print (count)
  print (compareInt 1 2, eqInt 3 3)
  print (boundedEnumFrom False)
  print (divZeroException, DivideByZero)
  print (inline (+ 1) (oneShot (* 2) (4 :: Int)))
  print (integerGcd 12 18, integerLog2 1000)
  mask_ (unsafeUnmask getMaskingState) >>= print
  print (word2Double 3, Old.sort [3, 1, 2])
  putStrLn (showBin (10 :: Int) "")
  mapM_ (\x -> putStrLn (showHFloat (x :: Double) "")) [212.21, -0.0, 1, 0.1, 5.0e-324, 1 / 0]
