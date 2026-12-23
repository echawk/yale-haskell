{-# LANGUAGE FlexibleContexts, MultiParamTypeClasses, FlexibleInstances #-}
module Main where

class A a where { aa :: a -> String; ab :: a -> String }
instance A Int where { aa _ = "aInt"; ab _ = "abInt" }
class B a where { ba :: a -> String; bb :: a -> String }
instance B Char where { ba _ = "bChar"; bb _ = "bbChar" }

class L1 r where
  one :: (A r, B m) => r -> m -> String
  one r m = aa r ++ ba m
  two :: (A r, B m) => r -> m -> String
instance L1 Int where
  two r m = aa r ++ ba m

class L2 r e where
  one2 :: (A r, B m) => r -> e -> m -> String
  one2 r _ m = aa r ++ ba m
  two2 :: (A r, B m) => r -> e -> m -> String
instance L2 Int e where
  two2 r _ m = aa r ++ ba m

main = do
  putStrLn (one (3 :: Int) 'x')
  putStrLn (two (3 :: Int) 'x')
  putStrLn (two2 (3 :: Int) () 'x')
  putStrLn (one2 (3 :: Int) () 'x')
  putStrLn (g1 (3 :: Int) 'x')
  putStrLn (g2 (3 :: Int) 'x')
  putStrLn (three (4::Int) (3::Int) [()])
  putStrLn (three 'q' (3 :: Int) [()])
g1, g2 :: (A r, L1 r, B m) => r -> m -> String
g1 r m = one r m
g2 r m = two r m
class (Show r) => L3 r e where
  three :: (Monad m, A e, B r, Show (m a)) => r -> e -> m a -> String
  three r e m = ba r ++ aa e ++ show m ++ show r
instance (Show e, A e) => L3 Char e where
instance L3 Int e where
  three r e m = aa e ++ ba r ++ show m ++ show r
instance B Int where { ba _ = "bInt"; bb _ = "bbInt" }
