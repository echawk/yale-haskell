import Control.Concurrent
import Control.Exception
import Control.Monad (void)
import System.IO
import System.Process

-- A thread that waits in a read of one handle leaves the others usable:
-- each cat's input is the output of the one before, written by a thread
main :: IO ()
main = do
  (r, _w) <- createPipe
  waiting <- forkIO (void (hGetLine r) `catch` \e -> const (return ()) (e :: SomeException))
  threadDelay 100000
  putStrLn "another handle while a thread waits to read"
  o <- foldl (>>=) (return "through five programs") (replicate 5 launch)
  putStrLn o
  killThread waiting
  putStrLn "done"

launch :: String -> IO String
launch i = do
  (hin, hout, _, _) <- runInteractiveProcess "cat" [] Nothing Nothing
  _ <- forkIO (hPutStr hin i >> hClose hin)
  hGetContents hout
