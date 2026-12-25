{-# LANGUAGE OverloadedLists #-}
-- a numeric literal in an overloaded list has its constraints left on the
-- list type's Item, which defaulting has to find
import qualified Data.Map as M
import qualified Data.Sequence as Seq
import qualified Data.Set as S

twice :: [a] -> [a]
twice xs = xs ++ xs

main :: IO ()
main = do
  print (S.fromList [3, 1, 2])
  print (S.fromList [1.5])
  print (Seq.fromList [1.5, 2])
  print (twice [1.5])
  print (sum (twice [1, 2, 3]))
  print (M.fromList [(1, 'a'), (2, 'b')])
  print (M.toList [(1, 2.5)])
  print (S.member 2 [1, 2])
