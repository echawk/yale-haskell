module Y where
import {-# SOURCE #-} X

y :: Int -> Int
y 0 = x'
y n = y (n - 1)
