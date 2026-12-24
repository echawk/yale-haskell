-- ImplicitParams in a named constraint.
{-# LANGUAGE ImplicitParams, ConstraintKinds, RankNTypes #-}
module Main where

type Env = (?name :: String, ?depth :: Int)
type Logged a = (Env, Show a)

line :: Env => String -> String
line s = replicate (2 * ?depth) ' ' ++ ?name ++ ": " ++ s

logged :: Logged a => a -> String
logged x = line (show x)

deeper :: Env => (Env => r) -> r
deeper k = let ?depth = ?depth + 1 in k

main :: IO ()
main = do
  let ?name = "main"
      ?depth = 1
  putStrLn (line "start")
  putStrLn (deeper (logged (Just 'x')))
  putStrLn (line "end")
