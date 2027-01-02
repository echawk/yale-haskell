-- An IO action that is itself an error fails where it runs, inside what
-- catches, and one put off by unsafeInterleaveIO only when its value is
-- wanted.
import System.IO.Unsafe
import Control.Exception
import Control.Monad
import Control.Monad.ST
import qualified Control.Monad.ST.Lazy as L
import Control.Concurrent
import System.IO.Error
import System.IO (fixIO)
import System.Timeout
import Control.Monad.Fix
import Data.IORef
u :: IO a
u = undefined
h :: String -> ErrorCall -> IO ()
h s _ = putStrLn ("caught in " ++ s)
main :: IO ()
main = do
  u `catch` h "catch"
  handle (h "handle") u
  (try u :: IO (Either ErrorCall ())) >>= either (const (putStrLn "try")) return
  (u `finally` putStrLn "fin") `catch` h "finally"
  (u `onException` putStrLn "onEx") `catch` h "onException"
  bracket (return ()) (\_ -> putStrLn "release") (const u) `catch` h "bracket"
  mask_ u `catch` h "mask_"
  mask (\r -> r u) `catch` h "mask"
  uninterruptibleMask_ u `catch` h "umask"
  m <- newEmptyMVar
  _ <- forkFinally u (\r -> putMVar m (either (const "forked") (const "ok") (r :: Either SomeException ())))
  takeMVar m >>= putStrLn
  _ <- timeout 100000 u `catch` (\e -> h "timeout" e >> return Nothing)
  let io = seq (putStrLn undefined) "io not run"
  putStrLn io
  putStrLn (fst ("unused", unsafePerformIO u :: Int))
  void (return () >> return u >>= \x -> x) `catch` h "bind"
  when True u `catch` h "when"
  forM_ [1 :: Int] (const u) `catch` h "forM_"
  r <- newIORef (0 :: Int)
  modifyIORef r undefined
  _ <- (readIORef r >>= evaluate >> return ()) `catch` h "modify"
  xs <- fixIO (\xs -> return (1 : take 2 xs))
  print (xs :: [Int])
  catchIOError (u `catch` h "io") (const (putStrLn "no"))
  putStrLn (either (const "left") id (L.runST (return (Right "lazy") :: L.ST s (Either () String))))
