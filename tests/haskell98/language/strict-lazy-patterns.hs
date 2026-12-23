{-# LANGUAGE Strict, LambdaCase, ViewPatterns, TupleSections #-}
-- Strict: ~p is p without the pragma, so ~(a, b) is matched at once
-- (YHS-3.10).
module Main where
import Control.Exception

bad :: String -> a
bad ~s = error s

probe :: String -> a -> IO ()
probe name ~v = do
  r <- try (evaluate v)
  putStrLn (name ++ ": " ++ either (\ ~e -> takeWhile (/= '\n') (show (e :: ErrorCall))) (const "value") r)

newtype N a = N a
data B a = B a

one :: Int
one = 1

main :: IO ()
main = do
  probe "guard var" (g (bad "g"))
  probe "guard lazy" (gl (bad "g"))
  probe "arg lazy tuple" (lt (bad "t"))
  probe "arg lazy lazy tuple" (llt (bad "t"))
  probe "case lazy" (case bad "c" of { ~x -> one })
  probe "case wild" (case bad "c" of { _ -> one })
  probe "case lazy tuple" (case bad "ct" of { ~(a, b) -> one })
  probe "case lazy lazy tuple" (case bad "ct" of { ~(~(a, b)) -> one })
  probe "lambda case" ((\case { x -> one }) (bad "lc"))
  probe "lambda case lazy" ((\case { ~x -> one }) (bad "lc"))
  probe "newtype" (nt (N (bad "n")))
  probe "newtype arg" (nt (bad "na"))
  probe "nested lazy" (bx (B (bad "in")))
  probe "constructor strict" (B (bad "field"))
  probe "tuple con" (one, bad "tc" :: Int)
  probe "just" (Just (bad "j"))
  probe "let tuple" (let (a, b) = bad "lt" in one)
  probe "let lazy tuple" (let ~(a, b) = bad "lt" in one)
  probe "let tuple parts" (let (a, b) = (bad "p", one) in b)
  probe "let function" (let h x = bad "h" in one)
  probe "apply" (const one (bad "ap"))
  probe "multi" (mc one (bad "m"))
  probe "comp bang" (length [() | (x, _) <- [(one, bad "u")]])
  probe "comp lazy" (length [() | ~x <- [bad "u" :: Int]])
  probe "view" (vw (bad "v"))
  probe "do let" (doLet (Just one))
 where
  g m | v <- m = one
  gl m0 = h2 m0
  h2 ~m | ~v <- m = one
  lt ~(a, b) = one
  llt ~(~(a, b)) = one
  nt (N x) = one
  bx (B x) = one
  mc _ x = one
  vw (const one -> x) = x
  doLet :: Maybe Int -> Maybe Int
  doLet m = do { x <- m; let { y = bad "y" }; return x }
