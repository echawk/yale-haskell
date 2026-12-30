-- Bindings that one branch, argument or other binding uses, and tests of a
-- value whose constructor an outer test told (float-in.mumble, and
-- *known-tags* in optimize.mumble).
module Main where

import Data.IORef
import System.IO.Unsafe (unsafePerformIO)
import Control.Exception (evaluate, ErrorCall (..), try)

data T = A Int | B Int Int | C
  deriving (Show, Eq)

counter :: IORef Int
counter = unsafePerformIO (newIORef 0)
{-# NOINLINE counter #-}

-- a value that counts how often it is computed
counted :: Int -> Int
counted n = unsafePerformIO (modifyIORef counter (+ 1) >> return (n * n))
{-# NOINLINE counted #-}

-- v in one branch, used by a function called many times: computed once
oneBranch :: Bool -> Int -> [Int] -> [Int]
oneBranch b n xs =
  let v = counted n
      w = v + 1
  in if b then map (\ x -> x + v + w) xs else xs

-- a chain, each used by the next
chain :: Int -> Int -> Int
chain n m =
  let a = counted n
      b = a * 2 + a
      c = if m > 3 then b + b else 0
      d = c + m
  in case m of
       0 -> 0
       1 -> n
       _ -> d - n

-- fields of a value that is only evaluated in some branch
fields :: Int -> T -> Int
fields k t =
  let x = case t of { A i -> i; B i _ -> i; C -> error "no x" }
      y = case t of { B _ j -> j; _ -> error "no y" }
  in if k == 0 then 0
     else case t of
            C     -> k
            A _   -> x + k
            B _ _ -> x * y + k

-- the tail of a list, not kept by the head's thunk
pairs :: [a] -> [(a, a)]
pairs l =
  let h = head l
      r = tail l
      h' = head r
  in if null l then [] else if null r then [] else (h, h') : pairs (tail r)

-- tests of what is known
again :: Maybe Int -> Maybe Int -> String
again a b
  | Nothing <- a = case a of { Nothing -> "n" ++ inner; Just _ -> "?" }
  | Just 0 <- a, Nothing <- b = case (a, b) of
      (Just _, Nothing) -> "0n"
      _                 -> "?"
  | otherwise = case a of
      Nothing -> "?"
      Just x  -> show x ++ inner
  where inner = case b of
          Nothing -> "-"
          Just y | Just z <- b, z == y -> show (y + z)
                 | otherwise -> "?"

three :: T -> [T] -> String
three t ts = case t of
  A _ -> "a" ++ rest
  _   -> case t of
           B _ _ -> "b" ++ rest
           A _   -> "?"
           C     -> "c" ++ (case t of { C -> rest; _ -> "?" })
  where rest = if null ts then "." else three (head ts) (tail ts)

main :: IO ()
main = do
  print (oneBranch False 3 [1, 2, 3])
  readIORef counter >>= print
  print (oneBranch True 3 [1 .. 5])
  readIORef counter >>= print
  print (map (chain 7) [0 .. 5])
  readIORef counter >>= print
  print [fields k t | k <- [0, 2], t <- [A 4, B 5 6, C]]
  print (pairs "abcdefg", length (pairs [1 .. 100001 :: Int]))
  putStrLn (unwords [again a b | a <- [Nothing, Just 0, Just 4], b <- [Nothing, Just 3]])
  putStrLn (three C [A 1, B 1 2, C, C, A 2])
  r <- try (evaluate (head (snd (span (/= 'z') "abc"))))
  putStrLn (either (\ e -> const "empty" (e :: ErrorCall)) show r)
