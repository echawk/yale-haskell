{-# LANGUAGE NoStarIsType, TemplateHaskell #-}
module TypeOperatorsTH where
import Language.Haskell.TH
import Language.Haskell.TH.Syntax (addModFinalizer, addTopDecls)
infixl 6 +
infixl 7 *
data (+) a b = Plus a b deriving Show
data (*) a b = Times a b deriving Show
int :: Q Type
int = conT ''Int
(.+), (.*) :: Q Type -> Q Type -> Q Type
a .+ b = uInfixT a (mkName "+") b
a .* b = uInfixT a (mkName "*") b
infixl 7 :*:
infixl 6 :+:
data E = N | E :+: E | E :*: E deriving Show
n :: Q Exp
n = conE 'N
twice :: a -> (a, a)
twice x = (x, x)
helper :: IO Int
helper = $(do addModFinalizer (do { d <- [d| topHelper x = (x * 2 :: Int) |]; addTopDecls d })
              [| return 1 |])
