-- Values that threads evaluate and that need each other: the threads would
-- wait for ever; each gets the exception of an endless loop instead.
-- Threads that share a value without a loop are not disturbed.
import Control.Concurrent
import Control.Exception

outcome :: a -> IO String
outcome x = do
  r <- try (evaluate x)
  return (case r of Left NonTermination -> "loop"; Right _ -> "value")

inThreads :: [a] -> IO [String]
inThreads xs = do
  vars <- mapM (\ x -> do v <- newEmptyMVar
                          _ <- forkIO (outcome x >>= putMVar v)
                          return v) xs
  mapM takeMVar vars

main :: IO ()
main = do
  let a = last ([1 .. 20000] ++ [b]) :: Integer
      b = last ([2 .. 20000] ++ [a])
  inThreads [a, b] >>= print
  let c = last ([1 .. 20000] ++ [d]) :: Integer
      d = last ([2 .. 20000] ++ [e])
      e = last ([3 .. 20000] ++ [c])
  inThreads [c, d, e] >>= print
  let s = foldr (\ x k acc -> k $! (acc + x)) id [1 .. 300000] 0 :: Integer
      t = s + 1
      u = s + t
  inThreads [s, t, u, s] >>= print
  print (s, t, u)
