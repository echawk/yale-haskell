-- instances written with splices in their methods' bodies.
{-# LANGUAGE TemplateHaskell, StandaloneDeriving, DerivingStrategies, DeriveAnyClass #-}
import EnumTH
data Color = Red | Green | Blue
deriveEnum ''Color
data Pair a b = Pair a b
genShow ''Pair
$(return [])
mkSel 1 3
main = do { print (allOf :: [Color]); putStrLn (myShow (Pair (1::Int) 'c')); print $(tupSum 4) ; print (sel_1_3 (1,2,3)) }
