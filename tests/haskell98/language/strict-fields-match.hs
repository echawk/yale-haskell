import Control.Exception
data U = U !Bool Int deriving Show
data P = P { px :: !Int, py :: Int }
t :: String -> a -> IO ()
t n x = do { r <- try (evaluate x); putStrLn (n ++ case r of { Left (ErrorCall m) -> ": err " ++ m; Right _ -> ": ok" }) }
f :: U -> Int
f (U _ y) = y
g :: Bool -> Int -> U
g = U
main = do
  t "case" (case (U (error "OKU") 1) of { U x y -> y })
  t "seq" (U (error "a") 1 `seq` ())
  t "fun" (f (U (error "b") 1))
  let u = U (error "c") 1
  t "let" (case u of U _ y -> y)
  t "app" (case g (error "d") 2 of U _ y -> y)
  t "dollar" (case U (error "e") $ 2 of U _ y -> y)
  t "py" (py (P { px = error "f", py = 3 }))
  t "upd" (py ((P 1 2) { px = error "g" }))
  t "pat" (let U _ y = U (error "h") 1 in y)
  t "map" (sum (map f (map (\x -> U (if x > 1 then error "i" else True) x) [1,2])))
