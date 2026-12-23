-- GHC.Exception.Type (base): the class of exceptions, and those of
-- arithmetic.
module GHC.Exception.Type (
    Exception(..), SomeException(..), ArithException(..), divZeroException,
    overflowException, ratioZeroDenomException, underflowException
  ) where

import Control.Exception (Exception(..), SomeException(..), ArithException(..))

divZeroException, overflowException, ratioZeroDenomException, underflowException :: SomeException
divZeroException = toException DivideByZero
overflowException = toException Overflow
ratioZeroDenomException = toException RatioZeroDenominator
underflowException = toException Underflow
