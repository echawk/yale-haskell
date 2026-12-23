-- A value that depends on itself: a warning, and GHC's <<loop>> (YHS-3.7).
import Control.Exception

main :: IO ()
main = do
  r <- try (evaluate (let x = x + 1 :: Int in x))
  case r of
    Left NonTermination -> putStrLn "never ends"
    Right n             -> print n
