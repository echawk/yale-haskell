{-# LANGUAGE TemplateHaskell #-}
module Main where
import Language.Haskell.TH
data R = R { ra :: !Int, rb :: !Bool } deriving Show
$( [d| foreign import ccall "math.h sin" csin :: Double -> Double |] )
data Rec' = Rec' { alpha :: Int, beta :: String }
$(return [])
$(do TyConI (DataD _ _ _ _ [RecC cn fs] _) <- reify ''Rec'
     let x = mkName "x"
         shown (n, _, _) = [| $(stringE (nameBase n)) ++ "=" ++ show ($(varE n) $(varE x)) |]
     d <- funD (mkName "describe") [clause [varP x] (normalB [| $(stringE (nameBase cn)) : $(listE (map shown fs)) |]) []]
     s <- sigD (mkName "describe") [t| Rec' -> [String] |]
     return [s, d])
curryN :: Int -> Q Exp
curryN n = do
  f <- newName "f"
  xs <- mapM (\i -> newName ("x" ++ show i)) [1 .. n]
  return (LamE (VarP f : map VarP xs) (AppE (VarE f) (TupE (map (Just . VarE) xs))))
main :: IO ()
main = do
  print (csin 0)
  print $(do { TyConI (DataD _ _ _ _ cs _) <- reify ''R; litE (integerL (fromIntegral (length cs))) })
  mapM_ putStrLn (describe (Rec' 3 "z"))
  e <- runQ (curryN 3)
  putStrLn (pprint e)
  ds <- runQ [d| data T a = A a | B { f1 :: Int } deriving (Show, Eq); g :: Int -> Int; g x = x + 1 |]
  print (length ds)
