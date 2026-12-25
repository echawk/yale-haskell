{-# LANGUAGE DataKinds, PolyKinds, TypeFamilies #-}
-- GHC.TypeError (base): errors a program's types report.
module GHC.TypeError (ErrorMessage(..), TypeError, Assert) where

import GHC.TypeLits (ErrorMessage(..), TypeError)

-- the message, unless the condition holds
type family Assert check errMsg where
  Assert 'True _ = ()
  Assert _ errMsg = errMsg
