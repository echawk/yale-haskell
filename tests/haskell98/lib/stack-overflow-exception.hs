-- A stack overflow is an exception, StackOverflow, in the main thread and
-- in another; asynchronous exceptions are SomeAsyncException's.
import Control.Concurrent
import Control.Exception

deep :: Integer -> Integer
deep n | n > 10 ^ (30 :: Int) = 0
       | otherwise = n + deep (n + 1)

main :: IO ()
main = do
  r <- try (evaluate (deep 1)) :: IO (Either AsyncException Integer)
  print r
  s <- try (evaluate (deep 1)) :: IO (Either SomeAsyncException Integer)
  putStrLn (either (("caught: " ++) . show) show s)
  t <- try (try (evaluate (deep 1)) :: IO (Either ErrorCall Integer))
  putStrLn (either (\e -> "not an ErrorCall: " ++ show (e :: SomeException)) (const "?") t)
  done <- newEmptyMVar
  _ <- forkIO (try (evaluate (deep 1)) >>= putMVar done . either (\e -> show (e :: SomeException)) show)
  takeMVar done >>= putStrLn
  gone <- newEmptyMVar
  started <- newEmptyMVar
  w <- forkIO ((putMVar started () >> threadDelay 10000000) `catch` \e ->
                 putMVar gone (case fromException e of
                                 Just (SomeAsyncException x) -> "asynchronous: " ++ show x
                                 Nothing -> "synchronous: " ++ show e))
  takeMVar started
  killThread w
  takeMVar gone >>= putStrLn
  print (fmap show (fromException (toException ThreadKilled) :: Maybe AsyncException))
