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

infix 4 >=?, >?, <?, >=, >, <

-- Computed by the compiler (util/type-utils.mumble's reduce-type-lits-app).
type family Compare a b :: Ordering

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

data OrderingI a b where
  LTI :: Compare a b ~ 'LT => OrderingI a b
  EQI :: Compare a a ~ 'EQ => OrderingI a a
  GTI :: Compare a b ~ 'GT => OrderingI a b

instance Show (OrderingI a b) where
  showsPrec _ LTI = showString "LTI"
  showsPrec _ EQI = showString "EQI"
  showsPrec _ GTI = showString "GTI"
instance Eq (OrderingI a b) where
  LTI == LTI = True
  EQI == EQI = True
  GTI == GTI = True
  _ == _ = False
