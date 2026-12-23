{-# LANGUAGE NamedFieldPuns, RecordWildCards #-}
-- A record pattern's fields are matched in the order they are written, not the
-- constructor's (YHS-3.10).
import Control.Exception

data T = T { x :: Bool, y :: Bool, z :: Int } | U { y :: Bool, w :: Char }
data P = P { px :: Int, py :: Int }

probe :: String -> a -> IO ()
probe name v = do
  r <- try (evaluate v)
  putStrLn (name ++ ": " ++ either (\e -> takeWhile (/= '\n') (show (e :: ErrorCall))) (const "value") r)

str :: String -> String -> IO ()
str name v = do
  r <- try (evaluate (length v) >> return v)
  putStrLn (name ++ ": " ++ either (\e -> takeWhile (/= '\n') (show (e :: ErrorCall))) id r)

f, g, h :: T -> String
f (T { y = True, x = True }) = "both"
f _ = "other"
g (T { x = True, y = True }) = "both"
g _ = "other"
h T { z = 3, x = False } = "three"
h T { y = False } = "not y"
h _ = "other"

k :: T -> String
k t = case t of
  T { z = 1, y = True, x = True } -> "one"
  U { w = 'c', y = True } -> "c"
  T { y = True, z = 2 } -> "two"
  _ -> "none"

lam :: P -> Int
lam = \P { py = 2, px = 1 } -> 3

nested :: (P, P) -> String
nested (P { py = 1, px = 1 }, P { py = 2, px = 2 }) = "yes"
nested _ = "no"

pun :: P -> Int
pun P { py = 5, px } = px
pun P { .. } = px + py

ex, ey, ez :: a
ex = error "x"
ey = error "y"
ez = error "z"

main :: IO ()
main = do
  str "f x bad" (f T { x = ex, y = False, z = 0 })
  str "g x bad" (g T { x = ex, y = False, z = 0 })
  str "f y bad" (f T { x = False, y = ey, z = 0 })
  str "g y bad" (g T { x = False, y = ey, z = 0 })
  str "f both bad" (f T { x = ex, y = ey, z = 0 })
  str "g both bad" (g T { x = ex, y = ey, z = 0 })
  str "h" (h T { x = ex, y = False, z = 4 })
  str "h z bad" (h T { x = ex, y = False, z = ez })
  str "h fall" (h T { x = True, y = False, z = 3 })
  str "h x then" (h T { x = ex, y = False, z = 3 })
  str "k 1" (k T { x = ex, y = ey, z = 1 })
  str "k 2" (k T { x = ex, y = False, z = 1 })
  str "k 3" (k T { x = ex, y = True, z = 2 })
  str "k 4" (k T { x = ex, y = ey, z = 5 })
  str "k U" (k U { y = ey, w = 'd' })
  str "k U2" (k U { y = ey, w = 'c' })
  probe "lam" (lam P { px = ex, py = ey })
  str "nested" (nested (P { px = ex, py = 0 }, ez))
  str "nested 2" (nested (P { px = 1, py = 1 }, P { px = ex, py = 0 }))
  probe "pun" (pun P { px = 1, py = ey })
  probe "pun 2" (pun P { px = ex, py = 5 })
  r <- try (do { P { py = 1, px = 1 } <- return P { px = ex, py = ey }; return () })
  putStrLn ("do: " ++ either (\e -> takeWhile (/= '\n') (show (e :: ErrorCall))) (const "value") r)
  probe "let" (let P { py = 1, px = q } = P { px = 3, py = ey } in q)
