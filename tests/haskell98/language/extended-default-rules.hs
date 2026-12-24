-- ExtendedDefaultRules: () and [] are defaults.
{-# LANGUAGE ExtendedDefaultRules #-}
import Data.Foldable
main = do { print []; print (mempty); for_ [1,2] print }
