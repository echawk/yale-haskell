{-# LANGUAGE FlexibleContexts, GeneralizedNewtypeDeriving #-}
-- Functions that return functions and call each other take the argument
-- themselves (backend/group-arity.mumble), unless that would repeat work:
-- what an application shares is still computed once.
module Main (main) where
import Control.Monad.State.Strict
import Data.IORef
import System.IO.Unsafe (unsafePerformIO)

counter :: IORef Int
counter = unsafePerformIO (newIORef 0)
{-# NOINLINE counter #-}

expensive :: Int -> Int
expensive n = unsafePerformIO (modifyIORef counter (+ 1) >> return (sum [1 .. n]))
{-# NOINLINE expensive #-}

-- shared t's work, for all calls of (adder 10)
adder, adder' :: Int -> Int -> Int
adder n | n > 5 = let t = expensive n in \ x -> x + t
        | otherwise = adder' (n + 1)
adder' n = let k = adder n in \ x -> k (x + 1)

-- mutually recursive, for any monad with a counter
data Expr = Num Int | Expr :+: Expr | If Test Expr Expr
data Test = Expr :=: Expr | Not Test

newtype Eval a = Eval (State Int a)
  deriving (Functor, Applicative, Monad, MonadState Int)

runEval :: Eval a -> Int -> (a, Int)
runEval (Eval m) = runState m

eval :: MonadState Int m => Expr -> m Int
eval (Num n) = return n
eval (a :+: b) = do
  x <- eval a
  y <- eval b
  modify (+ 1)
  return (x + y)
eval (If t a b) = do
  c <- test t
  if c then eval a else eval b

test :: MonadState Int m => Test -> m Bool
test (a :=: b) = do
  x <- eval a
  y <- eval b
  return (x == y)
test (Not t) = not <$> test t

big :: Int -> Expr
big 0 = Num 1
big n = If (Not (e :=: Num n)) (e :+: Num n) e where e = big (n - 1)

-- an error in one of them comes when it is applied, or before: not at all
-- when the function is not used
first, second :: Int -> Int -> Int
first 0 = \ x -> x
first n = second (n - 1)
second n | n < 0 = error "negative"
         | otherwise = first (n - 1)

main :: IO ()
main = do
  let f = adder 10
      g = adder 3
  print (map f [1 .. 5], map g [1 .. 5])
  readIORef counter >>= print
  print (runEval (eval (big 12)) 0)
  print (runState (eval (big 12)) 100)
  print (map (first 4) [1, 2, 3])
  print (length [first 3, second 0])
