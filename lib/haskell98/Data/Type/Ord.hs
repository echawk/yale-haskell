{-# LANGUAGE DataKinds, TypeFamilies, TypeOperators, PolyKinds, GADTs, ExplicitNamespaces, UndecidableInstances, ConstraintKinds, NoStarIsType #-}
-- Data.Type.Ord (base): comparing types: numbers, strings and
-- characters.  (Compare chooses by its arguments' kind in GHC; kinds are
-- not checked here, so it asks which of the three they are.)
module Data.Type.Ord (
    Compare, OrderingI(LTI, EQI, GTI),
    type (<=), type (<=?), type (>=), type (>=?), type (>), type (>?),
    type (<), type (<?), Max, Min, OrdCond
  ) where

import GHC.TypeNats (type (<=), type (<=?))
import GHC.TypeOrd (Compare, OrderingI(LTI, EQI, GTI))

infix 4 >=?, >?, <?, >=, >, <

type family OrdCond (o :: Ordering) lt eq gt where
  OrdCond 'LT lt eq gt = lt
  OrdCond 'EQ lt eq gt = eq
  OrdCond 'GT lt eq gt = gt

type a >=? b = OrdCond (Compare a b) 'False 'True 'True
type a >? b = OrdCond (Compare a b) 'False 'False 'True
type a <? b = OrdCond (Compare a b) 'True 'False 'False

-- (as (<=): the constraint is not checked)
type a >= b = ()
type a > b = ()
type a < b = ()

type Max a b = OrdCond (Compare a b) b b a
type Min a b = OrdCond (Compare a b) a a b
