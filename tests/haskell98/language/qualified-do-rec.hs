{-# LANGUAGE QualifiedDo, RecursiveDo #-}
module Main where
import qualified QualifiedDoWriter as W
main :: IO ()
main = do
  let (x, ws) = W.run $ W.do
        W.tell "a"
        rec let ys = 1 : map (* 2) zs
            zs <- W.return (take 4 ys)
        W.tell (show zs)
        W.return (sum zs)
  print (x :: Int)
  print ws
  print (fst (W.run (W.mdo { as <- W.return (take 3 (0 : bs)); bs <- W.return (map (+ 1) as); W.return bs })) :: [Int])
