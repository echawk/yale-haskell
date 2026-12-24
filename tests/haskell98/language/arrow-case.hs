-- Arrow notation: case and banana brackets on a stream arrow.
{-# LANGUAGE Arrows, LambdaCase #-}
import Control.Arrow
import qualified Control.Category as C
newtype SF a b = SF { runSF :: [a] -> [b] }
instance C.Category SF where { id = SF id; SF g . SF f = SF (g . f) }
instance Arrow SF where { arr f = SF (map f); first (SF f) = SF (\xs -> let (a,b) = unzip xs in zip (f a) b) }
instance ArrowChoice SF where left (SF f) = SF (\xs -> comb xs (f [x | Left x <- xs])) where { comb (Left _:ys) (z:zs) = Left z : comb ys zs; comb (Right r:ys) zs = Right r : comb ys zs; comb [] _ = [] }
dly x = SF (x:)
main = do
  print (runSF (proc x -> do { y <- dly 0 -< x; if x > 2 then returnA -< x + y else returnA -< y }) [1,2,3,4])
  print (runSF (proc x -> case x of { Left a -> returnA -< a; Right b -> returnA -< b * 10 }) [Left 1, Right 2])
  print (runSF (proc x -> (| untilA' (returnA -< x) |)) [1,2])
 where untilA' f = f
