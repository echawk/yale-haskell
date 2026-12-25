-- Data.Text.Lazy.Read (text): Data.Text.Read for lazy Text.
module Data.Text.Lazy.Read (Reader, decimal, signed, hexadecimal, rational, double) where

import qualified Data.Text as S
import qualified Data.Text.Lazy as T
import qualified Data.Text.Read as R

type Reader a = T.Text -> Either String (a, T.Text)

lazily :: R.Reader a -> Reader a
lazily r t = fmap (\(a, rest) -> (a, T.fromStrict rest)) (r (T.toStrict t))

strictly :: Reader a -> R.Reader a
strictly r t = fmap (\(a, rest) -> (a, T.toStrict rest)) (r (T.fromStrict t))

decimal, hexadecimal :: Integral a => Reader a
decimal = lazily R.decimal
hexadecimal = lazily R.hexadecimal

signed :: Num a => Reader a -> Reader a
signed f = lazily (R.signed (strictly f))

rational :: Fractional a => Reader a
rational = lazily R.rational

double :: Reader Double
double = lazily R.double
