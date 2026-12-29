-- A Haskell 98 stand-in for nofib's NofibUtils (which uses CPP, foldl',
-- pure and <$>).  hash gives GHC's results: nofib's hash folds over a
-- 64-bit Int and relies on its wrap-around, which Haskell 98 leaves
-- undefined (Yale Haskell's Int is the 62-bit fixnum range), so it is
-- computed as two 32-bit halves and read as a signed 64-bit number.
-- salt returns its argument, as nofib's GHC branch does.
module NofibUtils (hash, salt) where

import Char (ord)

hash :: String -> Integer
hash = go 0 0
  where go :: Int -> Int -> String -> Integer
        go hi lo []     = signed (toInteger hi * 4294967296 + toInteger lo)
        go hi lo (c:cs) =
          let l   = ord c + lo * 31
              lo' = l `rem` 4294967296
              hi' = (hi * 31 + l `quot` 4294967296) `rem` 4294967296
          in hi' `seq` lo' `seq` go hi' lo' cs
        signed h = if h >= 2 ^ 63 then h - 2 ^ 64 else h

salt :: a -> IO a
salt = return
