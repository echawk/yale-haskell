{-# LANGUAGE TemplateHaskell #-}
-- reify at a field, a method, a function and a constructor of the module
-- itself, and at a type that a splice before declared (YHS-3.25).
import Language.Haskell.TH
import ReifyKind (kind)

data P a = P { px, py :: a, tag :: Maybe [a] } | Q { px :: a, on :: !Bool }

class Shape s where
  area :: s -> Double
  scaled :: Num n => n -> s -> s

plus :: Int -> Int -> Int
plus = (+)

$(return [DataD [] (mkName "R") [] Nothing
            [RecC (mkName "MkR") [(mkName "foo", Bang NoSourceUnpackedness NoSourceStrictness, ConT ''Int)]] []])

$(return [])

main :: IO ()
main = do
  putStrLn $(do { VarI n t _ <- reify 'px; stringE (nameBase n ++ " " ++ kind t) })
  putStrLn $(do { VarI n t _ <- reify 'tag; stringE (nameBase n ++ " " ++ kind t) })
  putStrLn $(do { VarI n t _ <- reify 'plus; stringE (nameBase n ++ " " ++ kind t) })
  putStrLn $(do { DataConI n _ p <- reify 'Q; stringE (nameBase n ++ " " ++ nameBase p) })
  putStrLn $(do { ClassOpI n t c <- reify 'area; stringE (nameBase n ++ " " ++ kind t ++ " " ++ nameBase c) })
  putStrLn $(do { ClassOpI n t c <- reify 'scaled; stringE (nameBase n ++ " " ++ kind t ++ " " ++ nameBase c) })
  putStrLn $(do { ClassOpI n t c <- reify 'succ; stringE (nameBase n ++ " " ++ kind t ++ " " ++ nameBase c) })
  putStrLn $(do { Just r <- lookupTypeName "R"
                ; TyConI (DataD _ n _ _ [RecC c [(f, _, t)]] _) <- reify r
                ; VarI _ ft _ <- reify f
                ; stringE (unwords [nameBase n, nameBase c, nameBase f, kind t, kind ft]) })
  putStrLn $(do { TyConI (DataD _ n _ _ _ _) <- reify ''R; stringE (nameBase n) })
  print (foo (MkR { foo = plus 40 2 }), px (P 1 2 Nothing))
