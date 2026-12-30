{-# LANGUAGE TemplateHaskell #-}
module PatSpliceGen where
import Language.Haskell.TH
p2 :: Q Pat
p2 = tupP [varP (mkName "a"), varP (mkName "b")]
expr :: Q Exp
expr = do
  name <- newName "foo"
  [| do { $(varP name) <- pure 3; pure ($(varE name) + 1) } |]
expr2 :: Q Exp
expr2 = do
  name <- newName "foo"
  [| do { y <- pure 3; let { $(varP name) = y }; pure ($(varE name) + 1) } |]
expr3 :: Q Exp
expr3 = do
  name <- newName "foo"
  let v = varP name
  [| \(x, $v) -> case x of { Just $v' -> ($(varE name), $(varE (mkName "q")), x); _ -> undefined } |]
 where v' = varP (mkName "q")
expr4 :: Q Exp
expr4 = [| [ $(varE (mkName "k")) | $(conP 'Just [varP (mkName "k")]) <- [Just 1, Nothing, Just 3] ] |]
expr5 :: Q Exp
expr5 = do
  n <- newName "z"
  lamE [ [p| (Just $(varP n), _) |] ] (varE n)
