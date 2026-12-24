-- NumericUnderscores: several in a row.
{-# LANGUAGE NumericUnderscores, NegativeLiterals #-}
main = do { print 1_000__000; print (abs -5); print (-1 :: Int) }
