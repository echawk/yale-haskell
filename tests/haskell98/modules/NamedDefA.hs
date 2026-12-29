{-# LANGUAGE NamedDefaults #-}
module NamedDefA (default Monoid, default Pick, Pick(..)) where
import Data.Monoid (Sum)

-- NamedDefaults: default C (T, ..) in effect wherever this module is
-- imported.
default Monoid (Sum Integer)

class Pick a where
  pick :: a -> String
  one  :: a
instance Pick Int where { pick n = "Int " ++ show n; one = 1 }
instance Pick Bool where { pick b = "Bool " ++ show b; one = True }

default Pick (Bool, Int)
