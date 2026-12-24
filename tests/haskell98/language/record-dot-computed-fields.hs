-- GHC.Records' HasField is solved for any type's field, at e.f and getField,
-- beside a program's own instances (computed fields).
{-# LANGUAGE OverloadedRecordDot, DuplicateRecordFields, NamedFieldPuns, RecordWildCards, DataKinds, FlexibleContexts, TypeApplications, AllowAmbiguousTypes, ScopedTypeVariables, UndecidableInstances #-}
module Main where
import GHC.Records
import qualified Data.Map as Map
data Pt a = Pt { x, y :: a } deriving (Show, Eq)
data Circle = Circle { centre :: Pt Double, r :: Double } | Dot { centre :: Pt Double } deriving Show
data Rect a = Rect { x :: a, y :: a, w :: Maybe a } deriving Show
instance HasField "norm" (Pt Double) Double where getField p = sqrt (p.x * p.x + p.y * p.y)
instance HasField "area" Circle Double where getField c = 3 * c.r * c.r
newtype App m = App { run :: Int -> m Int }
class Named a where nameOf :: a -> String
instance (HasField "label" a String) => Named a where nameOf v = "<" ++ v.label ++ ">"
data L = L { label :: String, sub :: Maybe L }
sumXY p = p.x + p.y
dist :: Pt Double -> Pt Double -> Double
dist a b = sqrt ((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
shift Pt{x, y} = Pt { x = y, y = x }
area' Rect{..} = x * y
main :: IO ()
main = do
  let p = Pt { x = 3, y = 4 } :: Pt Double
      c = Circle { centre = p, r = 2 }
  print (p.norm, c.area, c.centre.x, c.centre.norm, sumXY (p :: Pt Double))
  print (dist p (Pt 0 0), shift p, area' (Rect 2 3 Nothing))
  print (c { centre = Pt 1 1 }, (Dot p).centre.y)
  print (map (.centre.x) [c, Dot (Pt 9 9)])
  App { run = \n -> print n >> return (n + 1) }.run 5 >>= print
  putStrLn (nameOf (L "a" (Just (L "b" Nothing))) ++ maybe "" (.label) (L "a" (Just (L "b" Nothing))).sub)
  print (Map.lookup 1 (Map.fromList [(1, p)]) >>= \q -> Just q.x)
  print ((Rect { x = 'a', y = 'b', w = Nothing }) { x = 'z', w = Just 'q' })
  print $ (getField @"x" p, (\q -> (q :: Rect Int).w) (Rect 1 2 (Just 3)))
