-- unsafeInterleaveIO and unsafeInterleaveST do not work out the action first.
import System.IO.Unsafe
import Control.Exception
import Control.Monad.ST.Unsafe
import Control.Monad.ST
main :: IO ()
main = do
  x <- unsafeInterleaveIO undefined
  putStrLn "a"
  let f = undefined :: Int -> IO Int
  y <- unsafeInterleaveIO (f 3)
  putStrLn "b"
  r <- try (evaluate (y :: Int)) :: IO (Either ErrorCall Int)
  putStrLn (either (const "err") show r)
  r <- try (evaluate (x :: Int)) :: IO (Either ErrorCall Int)
  putStrLn (either (const "err") show r)
  print (runST (unsafeInterleaveST undefined >>= \z -> return (const 1 (z :: Int))))
