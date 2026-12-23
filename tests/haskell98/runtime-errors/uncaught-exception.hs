-- A program's own exception, after what finally runs (YHS-3.7).
import Control.Exception

data BadInput = BadInput String deriving Show
instance Exception BadInput

main :: IO ()
main = throwIO (BadInput "line 3") `finally` putStrLn "cleaned up"
