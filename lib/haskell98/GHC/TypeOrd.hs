{-# LANGUAGE DataKinds, TypeFamilies, TypeOperators, PolyKinds, GADTs, UndecidableInstances #-}
-- What Data.Type.Ord, GHC.TypeNats and GHC.TypeLits share: a comparison of
-- types and what a run-time comparison found out.  (Not a module of base.)
module GHC.TypeOrd (Compare, OrderingI(LTI, EQI, GTI)) where

import PreludeModern ()  -- what an equality in a context means

-- Computed by the compiler (util/type-utils.mumble's reduce-type-lits-app).
type family Compare a b :: Ordering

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
