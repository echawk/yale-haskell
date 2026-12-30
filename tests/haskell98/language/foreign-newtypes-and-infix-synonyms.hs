-- foreign imports through a polymorphic newtype, infix pattern synonyms, view patterns in fields
{-# LANGUAGE PatternSynonyms, ViewPatterns, LambdaCase #-}
module Main where
import Foreign.Ptr
import Foreign.C.Types
newtype R a = R (IO a)
foreign import ccall "math.h sin" csin :: CDouble -> R CDouble
foreign import ccall "stdlib.h abs" cabs :: Int -> Int
data Peano = Z | S Peano
pattern hd `Cons` tl = hd : tl
pattern Nil = [] :: [a]
data P = P { x, y :: Int }
f :: P -> Int
f (P { x = succ -> a, y = b }) = a * b
g = \ -- c
      case "1" -> 1
           "2" -> 2
           _ -> 3
main = do
  { let { R a = csin 0 } in a >>= print
  ; print (cabs (-3))
  ; print (f (P 2 3)); case "abc" of { h `Cons` _ -> print h; Nil -> print 'z' }
  ; print (g "2")
  }
