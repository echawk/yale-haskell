-- GHC.Prim.Exception (ghc-prim): the arithmetic errors that primops raise.
module GHC.Prim.Exception (
    raiseOverflow, raiseUnderflow, raiseDivZero
  ) where

import Control.Exception (throw, ArithException(..))

raiseOverflow, raiseUnderflow, raiseDivZero :: a
raiseOverflow = throw Overflow
raiseUnderflow = throw Underflow
raiseDivZero = throw DivideByZero
