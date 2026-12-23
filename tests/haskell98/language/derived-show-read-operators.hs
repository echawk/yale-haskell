{-# LANGUAGE TypeOperators #-}
import Data.List
data A = (:=:) deriving (Show, Read, Eq)
data B a = (:<>:) { x :: a, y :: a } deriving (Show, Read)
data C a b = (:+:) a b | a :*: b | Int `Foo` a deriving (Show, Read, Eq)
infixr 5 :*:
infixl 4 `Foo`
data R = R { (%%) :: Int, neg' :: Maybe Int, _id :: Double } deriving (Show, Read, Eq)
newtype N = N { unN :: Int } deriving (Show, Read, Eq, Ord)
main = do
  print (:=:)
  print (read "(:=:)" :: A)
  print ((:<>:) 1 2)
  print (Just ((:<>:) 1 2))
  print ((:+:) 'x' (3 :*: True :: C Int Bool))
  print (3 :*: (4 :*: 5) :: C Int (C Int Int))
  print ((3 :*: 4) :*: 5 :: C (C Int Int) Int)
  print (Just (-1 :*: 5) :: Maybe (C Int Int))
  print (3 `Foo` 'x' :: C Char Int, Just (3 `Foo` Just (-3)) :: Maybe (C (Maybe Int) ()))
  let r = R { (%%) = -3, neg' = Just (-3), _id = -2.5 }
  print r; print (Just r); print (read (show r) == r)
  print (read (show ((:+:) 'x' (3 :*: True :: C Int Bool))) == (:+:) 'x' (3 :*: True :: C Int Bool))
  print (read " N {unN= -3 } " :: N, read "[N {unN = 4}]" :: [N])
  print (showsPrec 11 (N (-3)) "")
