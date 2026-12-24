-- GHC.Exts' withDict: a class's dictionary from its method's value.
{-# LANGUAGE ConstraintKinds, RankNTypes, AllowAmbiguousTypes, TypeApplications, ScopedTypeVariables #-}
module Main where
import GHC.Exts (withDict)
class Given a where given :: a
give :: forall a r. a -> (Given a => r) -> r
give = withDict @(Given a) @a
main = print (give (3::Int) (given + 1 :: Int))
