import Control.Exception
import qualified Data.ByteString as B
import qualified Data.Text.IO as T
import System.Directory
import System.IO
import System.IO.Error

-- what an IOError of a file that cannot be used says, apart from the
-- function it names
report :: String -> IO a -> IO ()
report name act = (act >> putStrLn (name ++ ": ok")) `catch` \e ->
  putStrLn (name ++ ": " ++ ioeGetErrorString e ++ reverse (takeWhile (/= ':') (reverse (show e)))
            ++ (if isDoesNotExistError e then " [does not exist]" else ""))

main :: IO ()
main = do
  report "readFile" (readFile "/no-such/x")
  report "writeFile" (writeFile "/no-such/x" "a")
  report "appendFile" (appendFile "/no-such/x" "a")
  report "openFile" (openFile "/no-such/x" ReadMode)
  report "openBinaryFile" (openBinaryFile "/no-such/x" ReadMode)
  report "bytes readFile" (B.readFile "/no-such/x")
  report "text readFile" (T.readFile "/no-such/x")
  report "a directory" (readFile "/")
  report "a directory, bytes" (B.readFile "/")
  report "removeFile" (removeFile "/no-such/x")
  report "listDirectory" (listDirectory "/no-such/x")
  report "renameFile" (renameFile "/no-such/x" "/no-such/y")
  report "copyFile" (copyFile "/no-such/x" "/no-such/y")
  report "setCurrentDirectory" (setCurrentDirectory "/no-such")
