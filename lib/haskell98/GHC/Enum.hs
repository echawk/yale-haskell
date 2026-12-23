-- GHC.Enum (base): Enum and Bounded.
module GHC.Enum (
    Bounded(..), Enum(..), boundedEnumFrom, boundedEnumFromThen, succError,
    predError, toEnumError
  ) where



boundedEnumFrom :: (Enum a, Bounded a) => a -> [a]
boundedEnumFrom n = map toEnum [fromEnum n .. fromEnum (maxBound `asTypeOf` n)]

boundedEnumFromThen :: (Enum a, Bounded a) => a -> a -> [a]
boundedEnumFromThen n1 n2
  | i2 >= i1 = map toEnum [i1, i2 .. fromEnum (maxBound `asTypeOf` n1)]
  | otherwise = map toEnum [i1, i2 .. fromEnum (minBound `asTypeOf` n1)]
  where i1 = fromEnum n1
        i2 = fromEnum n2

succError, predError :: String -> a
succError t = error (t ++ ".succ: bad argument")
predError t = error (t ++ ".pred: bad argument")

toEnumError :: Show a => String -> Int -> (a, a) -> b
toEnumError t i bnds = error
  ("Enum.toEnum{" ++ t ++ "}: tag (" ++ show i ++ ") is outside of bounds " ++ show bnds)
