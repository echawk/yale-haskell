-- Data.Kind (base): the names of kinds.  Kind annotations are skipped
-- (kinds are inferred), so these only need to exist for imports.
module Data.Kind (Type, Constraint) where

import PreludeModern (Type)

data Constraint
