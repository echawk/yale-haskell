-- Control.Monad.Trans.Error (transformers before 0.6): a monad with
-- errors of a class with a message, now Control.Monad.Trans.Except's
-- (Control.Monad.Error).
module Control.Monad.Trans.Error (
    Error(..), ErrorList(..), ErrorT(..), mapErrorT, throwError, catchError
  ) where

import Control.Monad.Error
