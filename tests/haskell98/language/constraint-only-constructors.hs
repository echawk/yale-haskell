{-# LANGUAGE GADTs #-}
module Main where
data G a where { G1 :: Num a => G a; G2 :: Show a => G a; H :: G a }
data E = E1 | E2 deriving (Eq, Show)
f :: G a -> a -> a
f g x = (case g of { G1 -> x + x; _ -> x })
{-# NOINLINE f #-}
g :: G a -> a -> String
g G2 x = show x
g H _ = "H"
g G1 _ = "G1"
main = do
  gs <- pure [G1, G2, H, G1 :: G Int]
  print (map (`f` 3) gs, map (`g` 4) gs)
  mapM_ (\k -> case k of { H -> putStrLn "h"; G2 -> putStrLn "g2"; G1 -> putStrLn "g1" }) gs
