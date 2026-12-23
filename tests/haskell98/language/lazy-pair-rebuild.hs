import Control.Exception
f p = (fst p, snd p)
g ~(a,b) = (a,b)
main = do
  print (case f undefined of (_,_) -> 1)
  print (case g undefined of (_,_) -> 1)
  let (a,b) = h (a,b)
      h ~(x,y) = (1:map (+1) (take 2 x), 3)
  print (a,b)
