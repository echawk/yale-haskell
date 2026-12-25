import Control.DeepSeq
import Control.Exception
import Data.Complex
import Data.List.NonEmpty (NonEmpty((:|)))
import Data.Monoid
import Data.Ratio
import Data.Version
import Numeric.Natural

bad :: NFData a => a -> IO ()
bad x = do
  r <- try (evaluate (rnf x))
  putStrLn (either (\e -> "forced: " ++ takeWhile (/= '\n') (show (e :: ErrorCall))) (const "fine") r)

main :: IO ()
main = do
  bad (makeVersion [1, 2], 3 :: Natural, Sum (1 :: Int))
  bad (makeVersion [1, error "part"])
  bad (Sum (error "sum" :: Int))
  bad (First (Just (error "first" :: Int)))
  bad ((1 :: Int) :| [2, error "tail"])
  bad (1 :+ (error "imaginary" :: Double))
  bad (3 % 4 :: Rational)
  bad [Left 'c', Right (error "right" :: Int)]
