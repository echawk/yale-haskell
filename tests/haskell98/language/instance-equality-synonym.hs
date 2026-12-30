{-# LANGUAGE AllowAmbiguousTypes, DataKinds, FunctionalDependencies, UndecidableInstances, TypeFamilies #-}
class HF x r a | x r -> a where gf :: r -> a
data V x = MkV { g1 :: x }
type I = Int
instance (a ~ Int, x ~ Int) => HF "g2" (V x) a where gf u = g1 u + 3
instance (a ~ I, x ~ I) => HF "g3" (V x) a where gf u = g1 u + 4
main = do
  print (gf @"g2" (MkV (100 :: Int)))
  print (gf @"g2" (MkV 100))
  print (gf @"g3" (MkV 100))
  print (gf @"g3" (MkV (100 :: Int)))
