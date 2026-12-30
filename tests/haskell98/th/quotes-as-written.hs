{-# LANGUAGE TemplateHaskell, TypeFamilies, TupleSections, OverloadedRecordDot, GADTs, RoleAnnotations, QuantifiedConstraints, TypeOperators #-}
import Language.Haskell.TH
import Data.Char (isAlphaNum, isSpace, isUpper)

data P = P { px :: Int, inner :: Q2 }
data Q2 = Q2 { qy :: Int }

-- Names, order and syntax of quoted declarations and expressions.
main :: IO ()
main = do
  p =<< [d| f :: Int -> Int
            f x = g x + 1
            data T a = MkT a | N { fld :: Int }
            g :: Int -> Int
            g y = y * 2
            class C a where { op :: a -> T a; type A a; type A a = Int }
            instance C Int where { type A Int = Bool; op = MkT }
            newtype W = W { unW :: Int }
            type S b = T b
            infixl 6 <+>
            (<+>) :: Int -> Int -> Int
            a <+> b = a - b |]
  p =<< [d| data G where { G1 :: G; G2 :: Int -> G } |]
  p =<< [d| data R a b
            type role R nominal phantom |]
  p =<< [d| class E a where { data D a; e :: a -> D a }
            instance E Int where { data D Int = D1 Int | D2; e = D1 } |]
  p =<< [| do { let { y = 5 }; z <- getLine; putStrLn z; return y } |]
  p =<< [| (, 'a', , True) |]
  p =<< [| \r -> r.inner.qy |]
  p =<< [| map (.inner.qy) |]
  where p :: Ppr a => a -> IO ()
        p = putStrLn . unwords . words . unqualified ' ' . pprint
        -- (GHC's versions differ in the modules of the Prelude's names)
        unqualified c s@(x : xs)
          | isUpper x, not (isAlphaNum c || c == '_')
          , (w, '.' : r@(y : _)) <- span (\d -> isAlphaNum d || d == '_') s
          , not (isSpace y) = unqualified c r
          | otherwise = x : unqualified x xs
        unqualified _ [] = []
