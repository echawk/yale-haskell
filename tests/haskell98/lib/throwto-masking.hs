-- throwTo returns once the exception is raised in the thread; a handler runs
-- masked; two exceptions are both delivered; threadStatus.  (GHC's
-- concurrent/should_run conc014, conc015a, conc068, conc070 and conc073.)
module Main where

import Control.Concurrent
import Control.Exception
import Control.Monad
import GHC.Conc

wait :: Int -> IO ()
wait n = do { m <- newEmptyMVar; _ <- forkIO (threadDelay n >> putMVar m ()); takeMVar m }

handled :: String -> IO () -> IO ()
handled n act = act `catch` \e -> do
  s <- getMaskingState
  putStrLn (n ++ ": " ++ show (e :: ErrorCall) ++ " " ++ show s)

main :: IO ()
main = do
  me <- myThreadId
  -- the exception waits until the first handler is done
  forM_ [1 .. 5 :: Int] $ \_ -> do
    m <- newEmptyMVar
    _ <- forkIO (takeMVar m >> throwTo me (ErrorCall "foo"))
    handled "outer" $ do
      throwIO (ErrorCall "wibble") `catch` \e -> do
        putMVar m ()
        _ <- evaluate (sum [1 .. 10000 :: Int])
        putStrLn ("done " ++ show (e :: ErrorCall))
      wait 500000
  -- two in a row
  forM_ [1 .. 5 :: Int] $ \_ -> do
    m <- newEmptyMVar
    m2 <- newEmptyMVar
    _ <- forkIO (do takeMVar m
                    throwTo me (ErrorCall "one")
                    throwTo me (ErrorCall "two")
                    putMVar m2 ())
    handled "caught2" $ do
      mask $ \restore -> do
        putMVar m ()
        handled "caught1" (restore (wait 500000))
      takeMVar m2
  getMaskingState >>= print
  -- killThread waits for the thread to take it
  done <- newEmptyMVar
  forM_ [1 .. 200 :: Int] $ \_ -> forkIO (return ()) >>= killThread
  t1 <- forkIO (threadDelay 100000000 `finally` putMVar done ())
  t2 <- forkIO (newEmptyMVar >>= takeMVar >>= \() -> return ())
         `catch` \e -> throwIO (e :: SomeException)
  threadDelay 20000
  threadStatus t1 >>= print
  killThread t1
  takeMVar done
  threadDelay 20000
  threadStatus t1 >>= print
  killThread t2
  -- bound threads
  b <- newEmptyMVar
  isCurrentThreadBound >>= print
  _ <- forkIO (isCurrentThreadBound >>= putMVar b)
  takeMVar b >>= print
  _ <- forkOS (isCurrentThreadBound >>= putMVar b)
  takeMVar b >>= print
