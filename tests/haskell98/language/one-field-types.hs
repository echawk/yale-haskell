{-# LANGUAGE BangPatterns, GADTs, ExistentialQuantification #-}
-- A type with one constructor and one lazy field: B undefined is a value, and
-- the field is evaluated only when it is used (YHS-3.8).
import Control.Exception
import Control.Monad (when)
import Data.IORef
import System.IO.Unsafe

data B a = B a
data R = R { val :: Int }
data E = forall a. Show a => E a
data G a where G :: Int -> G Int
data S = S !Int
data F = F (Int -> Int)
data Rec = Rec Rec
newtype N = N Int

probe :: String -> a -> IO ()
probe name x = do
  r <- try (evaluate x)
  putStrLn (name ++ ": " ++ either (\e -> const "bottom" (e :: SomeException)) (const "value") r)

boom :: a
boom = error "boom"

isB :: B a -> Bool
isB (B _) = True

strictB :: B a -> Int
strictB !b = 7

lazyArg :: B Int -> Int
lazyArg b = b `seq` 1

count :: IORef Int -> Int -> Int
count r n = unsafePerformIO (modifyIORef r (+ 1) >> return n)
{-# NOINLINE count #-}

mkB :: Int -> B Int
mkB n = B (n `div` 0)
{-# NOINLINE mkB #-}

unB :: B a -> a
unB (B x) = x

data P = P (B Int) !(B Int)

main :: IO ()
main = do
  probe "B undefined" (B boom)
  probe "B from a function" (mkB 1)
  probe "its field" (unB (mkB 1))
  probe "B itself bottom" (boom :: B Int)
  probe "match B undefined" (isB (B boom))
  probe "match a bottom B" (isB boom)
  probe "bang on B undefined" (strictB (B boom))
  probe "bang on a bottom B" (strictB boom)
  probe "seq B undefined" (lazyArg (B boom))
  probe "record" (R boom)
  probe "record update" ((R 1) { val = boom })
  probe "existential" (E (boom :: Int))
  probe "GADT" (G boom)
  probe "strict field" (S boom)
  probe "function field" (F boom)
  probe "newtype" (N boom)
  probe "$! B" ((const 1 $! B boom) :: Int)
  probe "strict field of B" (P boom (B boom))
  probe "strict field of a bottom B" (P (B 1) boom)
  probe "case of" (case B boom of B _ -> 1 :: Int)
  probe "let bang" (let !b = mkB 2 in 3 :: Int)
  probe "list of B" (foldr seq () [B boom, mkB 3 :: B Int])
  probe "nested" (B (B boom))
  probe "inner" (unB (B (B boom)))
  probe "inner bottom" (unB (B (boom :: B Int)))
  let loop = Rec loop
  probe "recursive" loop
  probe "recursive twice" (case loop of Rec (Rec r) -> r)
  -- the field is evaluated only when it is wanted
  r <- newIORef 0
  let b = B (count r 5)
  b `seq` return ()
  readIORef r >>= print
  print (unB b + unB b)
  readIORef r >>= print
