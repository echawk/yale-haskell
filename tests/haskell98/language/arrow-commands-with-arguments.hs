-- commands applied to arguments, case and \case commands, >-, blocks in (| |)
{-# LANGUAGE Arrows, LambdaCase, BlockArguments #-}
module Main where
import Control.Arrow
import qualified Control.Category as C
newtype SF a b = SF { runSF :: [a] -> [b] }
instance C.Category SF where { id = SF id; SF g . SF f = SF (g . f) }
instance Arrow SF where { arr f = SF (map f); first (SF f) = SF (uncurry zip . (f *** id) . unzip) }
g :: ArrowChoice a => Int -> a (Int,Int) Int
g x = proc (y,z) -> (case compare x y of
        LT -> \ a -> returnA -< x+a
        EQ -> \ b -> returnA -< y+z+b
        GT -> \ c -> returnA -< z+x
    ) 1
handle :: (ArrowPlus a) => a (b,s) c -> a (b,(String,s)) c -> a (b,s) c
handle f h = proc (b,s) -> (f -< (b,s)) <+> (h -< (b,("FAIL",s)))
h :: ArrowPlus a => a (Int,Int) Int
h = proc (x,y) -> ( (\z -> returnA -< x + z) <+> (\z -> returnA -< y + z) ) (x*y)
k :: ArrowPlus a => a (Int,Int) String
k = proc (x,y) ->
  (|handle
    (\msg -> returnA -< msg ++ show y)
    (\s msg -> returnA -< s ++ msg ++ show x)
  |) ("hello " ++ show x)
m :: ArrowChoice a => a (Maybe Int) Int
m = proc v -> (| id (\case { Just n -> n + 1 >- returnA; Nothing -> returnA -< 0 }) |) v
cmdIf :: Bool -> String
cmdIf = proc b -> (| id if b then "yes" >- returnA else "no" >- returnA |)
cmdDo :: Int -> Int
cmdDo = proc n -> (| id do { k <- (*2) -< n; (+1) -< k + n } |)
cmdL = proc n -> (if n > 3 then \a b -> returnA -< (a, b, n) else \b a -> returnA -< (a, b, 0)) 'x' 'y'
main = do
  print (map (g 5) [(1,2),(5,6),(8,9)])
  print (runKleisli h (3,4) :: [Int])
  print (runKleisli k (3,4) :: [String])
  print (map m [Just 4, Nothing], map cmdIf [True, False], cmdDo 5)
  print (cmdL 5, cmdL 1)
