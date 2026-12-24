-- Arrow notation: case, rec, control operators, applied lambda commands.
{-# LANGUAGE Arrows, LambdaCase #-}
module Main where
import Control.Arrow
import qualified Control.Category as C
newtype Auto a b = Auto (a -> (b, Auto a b))
instance C.Category Auto where
  id = Auto (\a -> (a, C.id))
  Auto g . Auto f = Auto (\a -> let { (b, f') = f a; (c, g') = g b } in (c, g' C.. f'))
instance Arrow Auto where
  arr f = Auto (\a -> (f a, arr f))
  first (Auto f) = Auto (\(a, c) -> let (b, f') = f a in ((b, c), first f'))
instance ArrowChoice Auto where
  left (Auto f) = Auto (\e -> case e of { Left a -> let (b, f') = f a in (Left b, left f'); Right c -> (Right c, left (Auto f)) })
instance ArrowLoop Auto where
  loop (Auto f) = Auto (\b -> let ((c, d), f') = f (b, d) in (c, loop f'))
run :: Auto a b -> [a] -> [b]
run _ [] = []
run (Auto f) (x : xs) = let (y, a) = f x in y : run a xs
delay :: a -> Auto a a
delay x = Auto (\y -> (x, delay y))
total :: Num a => Auto a a
total = go 0 where go n = Auto (\x -> let s = n + x in (s, go s))
counter :: Auto Bool Int
counter = proc reset -> do
  rec let output = if reset then 0 else next
      next <- delay 0 -< output + 1
  returnA -< output
classify :: Auto (Either Int String) String
classify = proc e -> case e of
  Left n | even n -> do { t <- total -< n; returnA -< "even " ++ show t }
         | n > 10, let m = n * 2 -> returnA -< "big " ++ show m
  Left n -> returnA -< "odd " ++ show n
  Right s@(c : _) -> do
    k <- total -< 1
    returnA -< s ++ show (k :: Int) ++ [c]
  Right [] -> returnA -< "empty"
both' :: ArrowChoice a => a (e, ()) b -> a (e, ()) c -> a (e, ()) (b, c)
both' f g = f &&& g
handle' :: Arrow a => a (e, ()) b -> a (e, (b, ())) c -> a (e, ()) c
handle' f h = proc (e, ()) -> do { b <- f -< (e, ()); h -< (e, (b, ())) }
forms :: Auto Int (Int, Int)
forms = proc x -> do
  y <- (| handle' (total -< x) (\t -> returnA -< t * 100 + x) |)
  z <- (returnA -< y) `handle'` \w -> returnA -< w + 1
  (| both' (returnA -< y) (if x > 2 then returnA -< z else total -< 1) |)
lam :: Auto (Maybe Int) Int
lam = proc m -> (\k -> case m of { Nothing -> returnA -< k; Just j -> do { let { k = j + 1 }; returnA -< k * 2 } }) 7
main :: IO ()
main = do
  print (run counter [False, False, True, False, False])
  mapM_ putStrLn (run classify [Left 2, Left 3, Left 13, Right "ab", Left 4, Right "", Right "c"])
  print (run forms [1, 2, 3, 4])
  print (run lam [Nothing, Just 3])
  print (run (proc (a, b) -> if a then total -< b else do { c <- total -< b * 10; returnA -< negate c }) [(True, 1), (False, 1), (True, 2), (False, 3)])
