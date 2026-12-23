import Control.Exception
import System.IO
-- What an exception inside the string leaves written, and that it is caught
-- as its own type.
msg :: Either ErrorCall () -> String
msg (Left (ErrorCall m)) = m
msg (Right ()) = "written"

main :: IO ()
main = do
  r <- try (print [1, 2 `div` 0, 3]) :: IO (Either ArithException ())
  print r
  r <- try (putStrLn ("ab" ++ error "boo")) 
  putStrLn (msg r)
  r <- try (hPutStr stderr ("ab" ++ throw (userError "x"))) :: IO (Either IOException ())
  print r
  hSetBuffering stdout LineBuffering
  r <- try (putStr ("line1\nab" ++ error "boo")) 
  putStrLn (msg r)
