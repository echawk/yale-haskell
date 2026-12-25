-- Unicode's full case mappings (a character to several), and title case
import qualified Data.Text as T
import Data.Char

ranges :: String
ranges = concat [['\0' .. '\x4FF'], ['\x10A0' .. '\x10FF'], ['\x1E00' .. '\x1FFF'], ['\xFB00' .. '\xFB17']]

main :: IO ()
main = do
  mapM_ (\(name, f, simple) -> do
           putStrLn name
           print [ (ord c, map ord r) | c <- ranges, c /= '\x19B', c /= '\x264'
                 , let r = T.unpack (f (T.singleton c)), r /= [simple c] ])
    [ ("upper", T.toUpper, toUpper), ("lower", T.toLower, toLower)
    , ("title", T.toTitle, toTitle) ]
  print [ (c, toTitle c) | c <- ranges, toTitle c /= toUpper c ]
  print (T.toTitle (T.pack "hello world it's 1st x-ray (abc) \64257ne \223a don't"))
  print (T.toUpper (T.pack "stra\223e \64257"), T.toCaseFold (T.pack "Stra\223E \931 \7838"), T.toLower (T.pack "\304A"))
