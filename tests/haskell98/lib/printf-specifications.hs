import Text.Printf
import Control.Exception
import Data.Int
import Data.Word
import Numeric.Natural
import qualified Data.Text as T
import qualified Data.Text.Lazy as TL
import System.IO

newtype V = V (Int, Int)
instance PrintfArg V where
  formatArg (V (a, b)) f | fmtChar (vFmt 'V' f) == 'V' = formatString (show a ++ "/" ++ show b) (f { fmtChar = 's', fmtPrecision = Nothing })
  formatArg _ f = errorBadFormat (fmtChar f)

t :: String -> IO ()
t s = do
  r <- try (evaluate (length s)) :: IO (Either ErrorCall Int)
  either (\e -> putStrLn ("error: " ++ show e)) (const (putStrLn ("[" ++ s ++ "]"))) r

main :: IO ()
main = do
  t (printf "%d %5d %-5d| %05d %+d % d" (1 :: Int) (2 :: Int) (3 :: Int) (4 :: Int) (5 :: Int) (6 :: Int))
  t (printf "%x %X %#x %#o %b %#b %o" (255 :: Int) (255 :: Int) (255 :: Int) (8 :: Int) (5 :: Int) (5 :: Int) (0 :: Int))
  t (printf "%x %u" (-1 :: Int8) (-1 :: Int16))
  t (printf "%hhx %hx %lx" (-1 :: Int) (-1 :: Int) (-1 :: Int))
  t (printf "%x" (-1 :: Integer))
  t (printf "%.3d %8.3d %08.3d %.0d" (7 :: Int) (7 :: Int) (7 :: Int) (0 :: Int))
  t (printf "%s %10s %-10s| %.2s" "ab" "cd" "ef" "ghi")
  t (printf "%c%c %5c %-3c|" 'x' 'y' 'z' 'w')
  t (printf "%c" (65 :: Int))
  t (printf "%d" 'A')
  t (printf "%f %.2f %8.3f %-8.1f| %08.2f %+.1f" (1.5 :: Double) (2.345 :: Double) (3.14159 :: Double) (2.25 :: Double) (-1.5 :: Double) (2 :: Double))
  t (printf "%e %.2e %E" (1234.5 :: Double) (1234.5 :: Double) (0.001 :: Double))
  t (printf "%g %g %g %.3g %G" (1234.5 :: Double) (1e10 :: Double) (0.00001 :: Double) (3.14159 :: Double) (1e-10 :: Double))
  t (printf "%#.0f %#g" (2 :: Double) (1e10 :: Double))
  t (printf "%*d %-*d| %.*f" (6 :: Int) (42 :: Int) (6 :: Int) (42 :: Int) (2 :: Int) (3.14159 :: Double))
  t (printf "%*d|" (-6 :: Int) (42 :: Int))
  t (printf "%v %v %v %v" (1 :: Int) 'c' "s" (1.5 :: Double))
  t (printf "%v" (3 :: Word8))
  t (printf "100%% %s" (show [1 :: Int]))
  t (printf "%d" "x")
  t (printf "%s" (1 :: Int))
  t (printf "%q" (1 :: Int))
  t (printf "%d" (1 :: Int) (2 :: Int))
  t (printf "%d %d" (1 :: Int))
  t (printf "%")
  t (printf "%5")
  t (printf "%5" (1 :: Int))
  t (printf "%d %d" (12345678901234567890 :: Integer) (7 :: Natural))
  t (printf "%s %s" (T.pack "text") (TL.pack "lazy"))
  t (printf "%V %v|%12v" (V (1, 2)) (V (3, 4)) (V (5, 6)))
  t (printf "%.2V" (V (1, 2)))
  t (printf "%f %f %5.1f" (1 / 0 :: Double) (0 / 0 :: Double) (-1 / 0 :: Double))
  t (printf "%.3f %f" (0.0005 :: Float) (0.1 :: Float))
  printf "%s has %d\n" "io" (3 :: Int)
  hPrintf stdout "%s\n" "handle"
  let s = printf "%d-%d" (1 :: Int) (2 :: Int) :: String
  putStrLn s
  printf "none\n"
