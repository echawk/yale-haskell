{-# LANGUAGE Strict #-}
-- Strict: the patterns of do, comprehensions, case and guards are strict
-- (YHS-3.10).
module Main where
import Control.Exception

bad :: String -> a
bad ~s = error s

probe :: String -> IO a -> IO ()
probe name ~act = do
  r <- try (act >> return ())
  putStrLn (name ++ ": " ++ either (\ ~e -> takeWhile (/= '\n') (show (e :: ErrorCall))) (const "value") r)

main :: IO ()
main = do
  probe "bind" (do { x <- return (bad "x"); return () })
  probe "lazy bind" (do { ~x <- return (bad "x"); return () })
  probe "wild" (do { _ <- return (bad "x"); return () })
  probe "bang wild" (do { !_ <- return (bad "x"); return () })
  probe "tuple parts" (do { (a, b) <- return (bad "a", bad "b"); return () })
  probe "tuple" (do { (a, b) <- return (bad "t"); return () })
  probe "lazy tuple" (do { ~(a, b) <- return (bad "t"); return () })
  probe "let" (do { let { y = bad "y" }; return () })
  probe "lazy let" (do { let { ~y = bad "y" }; return () })
  probe "as" (do { v@(Just _) <- return (Just (bad "j")); return () })
  probe "signature" (do { (x :: Int) <- return (bad "sig"); return () })
  probe "comprehension" (evaluate (length [() | x <- [bad "c", 1 :: Int]]))
  probe "comprehension let" (evaluate (length [() | _ <- [1 :: Int], let { x = bad "cl" }]))
  probe "case" (case bad "k" of { x -> return () })
  probe "lambda" ((\x -> return ()) (bad "l"))
  probe "lambda wild" ((\_ -> return ()) (bad "l"))
  probe "guard" (evaluate (if' (Just (bad "g"))))
  probe "function" (evaluate (fn (bad "f")))
  probe "where" (evaluate (wh 1))
  probe "view" (evaluate (nestedArg (Just (bad "n"))))
 where
  fn x = 1 :: Int
  wh :: Int -> Int
  wh n = 2 where { q = bad "w" }
  if' m | Just v <- m = 1 :: Int
        | otherwise = 2
  nestedArg (Just v) = 1 :: Int
  nestedArg Nothing = 2
