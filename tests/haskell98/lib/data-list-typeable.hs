-- Data [a] has Typeable [a]: cast to a list type inside gmapQ.
{-# LANGUAGE TemplateHaskell, RankNTypes, ScopedTypeVariables #-}
module Main where
import Data.Data
data D = D Int | E [D] deriving (Data, Show)
ty :: Data a => a -> String
ty x = show (typeOf x)
isL :: Data a => a -> Bool
isL x = case cast x of { Just (y :: [D]) -> True; _ -> False }
isL2 :: Data a => a -> Bool
isL2 x = case cast x of { Just (D _ : ds) -> True; _ -> False }
isD :: Data a => a -> Bool
isD x = case cast x of { Just (D _) -> True; _ -> False }
main = do
  print (gmapQ ty (E [D 1]), gmapQ isL (E [D 1]), isL [D 1], gmapQ ty [D 1], gmapQ isD [D 1])
  print (isL2 [D 1], isL2 [E []], gmapQ isL2 (E [D 1]))
  print (typeRep (Proxy :: Proxy [D]) == head (gmapQ typeOf (E [D 1])))
