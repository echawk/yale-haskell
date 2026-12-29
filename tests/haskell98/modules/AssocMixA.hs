{-# LANGUAGE TypeFamilies #-}
module AssocMixA (Gen(gen, Kid2), Kid, useKid, G2(..), S) where
class Gen m where
  data Kid m
  type Kid2 m
  gen :: m -> Kid m
useKid :: Gen m => m -> Kid m
useKid = gen
class G2 a where { data S a; mk :: a -> S a }
