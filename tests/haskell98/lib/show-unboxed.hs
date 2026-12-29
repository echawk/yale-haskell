{-# LANGUAGE MagicHash #-}
-- Fields of an unboxed type are shown as literals (YHS-3.24).
import GHC.Exts
data R = R { a# :: Int#, b :: Double# } deriving Show
data I = Int# :% Char# deriving Show
infixl 4 :%
main = print (R 3# 2.5##) >> print (Just (-2# :% 'x'#))
