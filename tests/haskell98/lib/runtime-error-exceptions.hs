{-# LANGUAGE ScopedTypeVariables, MultiWayIf #-}
import Control.Exception
data R = A { fa :: Int } | B { fb :: !Int, fc :: Int } | N deriving Show
class C a where { m1 :: a -> Int; m2 :: a -> Int }
instance C Int where m1 = id
f :: Int -> Int
f 1 = 2
t n x = do
  r <- try (evaluate x)
  putStrLn (n ++ ": " ++ case r of
     Right _ -> "ok"
     Left e | Just (PatternMatchFail s) <- fromException e -> "PatternMatchFail"
            | Just (RecSelError s) <- fromException e -> "RecSelError"
            | Just (RecConError s) <- fromException e -> "RecConError"
            | Just (RecUpdError s) <- fromException e -> "RecUpdError"
            | Just (NoMethodError s) <- fromException e -> "NoMethodError"
            | Just (ErrorCall s) <- fromException e -> "ErrorCall"
            | Just NonTermination <- fromException e -> "NonTermination"
            | otherwise -> "other " ++ show e)
main = do
  t "fun" (f 2)
  t "case" (case Just 1 of Nothing -> 1)
  t "let" (let Just y = (Nothing :: Maybe Int) in y)
  t "lam" ((\(Just x) -> x) (Nothing :: Maybe Int))
  t "sel" (fa N)
  t "con" (fc (B { fb = 1 }))
  t "upd" ((let u r = r { fa = 1 } in fa (u N)))
  t "meth" (m2 (3 :: Int))
  t "guard" (let g x | x > 3 = 1 in g 2)
  t "multi" (if | False -> 1)
  t "err" (error "x" :: Int)
  t "loop" (let x = length (show x) in x)
