-- Threads that throw exceptions at each other all the time, while they and the
-- main thread evaluate the same lazy values: an exception that arrived between
-- the claim of a thunk and the note of it left the thunk claimed for good, and
-- the program waiting.
import Control.Concurrent
import Control.Exception
import Control.Monad
import Data.IORef

main :: IO ()
main = do
  r <- newIORef (0 :: Integer)
  over <- newIORef False
  v1 <- newEmptyMVar
  v2 <- newEmptyMVar
  t1 <- mask $ \restore -> forkIO (thrower restore over r v2)
  t2 <- mask $ \restore -> forkIO (thrower restore over r v1)
  putMVar v1 t1
  putMVar v2 t2
  forM_ [1 .. 20 :: Int] $ \_ -> do
    threadDelay 20000
    n <- readIORef r
    n `seq` return ()
  readIORef r >>= print . (> 0)
  writeIORef over True
  cleanups

thrower :: (IO () -> IO ()) -> IORef Bool -> IORef Integer -> MVar ThreadId -> IO ()
thrower restore over r v = readMVar v >>= run
  where
    run t = do
      stop <- readIORef over
      unless stop $
        restore (forever (work t)) `catch` \e -> const (run t) (e :: SomeException)
    work t = do
      killThread t
      i <- atomicModifyIORef r (\n -> (n + 1, n))
      _ <- evaluate i
      return ()

-- A handler runs once for each time its action was started, whichever
-- exception ends the action: its own, or another thread's on the way.
cleanups :: IO ()
cleanups = do
  started <- newIORef (0 :: Int)
  cleaned <- newIORef (0 :: Int)
  done <- newIORef False
  end <- newEmptyMVar
  t <- mask $ \restore -> forkIO $ do
    let loop = do
          stop <- readIORef done
          unless stop $ do
            modifyIORef' started (+ 1)
            restore (throwIO (userError "own")) `catch` \e ->
              const (modifyIORef' cleaned (+ 1)) (e :: SomeException)
            loop
    loop
    putMVar end ()
  forM_ [1 .. 300 :: Int] $ \_ -> throwTo t (userError "other")
  writeIORef done True
  takeMVar end
  a <- readIORef started
  b <- readIORef cleaned
  print (a == b, a > 100)
