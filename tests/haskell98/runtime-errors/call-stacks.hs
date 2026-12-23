{-# LANGUAGE ImplicitParams, RankNTypes #-}
-- HasCallStack (GHC.Stack): each use of a function that has it, on the
-- stack of the function it is in; none where the signature gives none
-- (YHS-3.7).
import GHC.Stack
import Control.Exception

f :: HasCallStack => Int -> String
f n = g n
  where g 0 = prettyCallStack callStack
        g k = h (k - 1)
h :: HasCallStack => Int -> String
h = f

noStack :: String
noStack = f 0

class C a where
  m :: HasCallStack => a -> String
instance C Int where
  m x = f x
instance C Bool where
  m _ = prettyCallStack callStack

frozen :: HasCallStack => String
frozen = withFrozenCallStack (f 0)

myHead :: HasCallStack => [a] -> a
myHead []    = error "empty"
myHead (x:_) = x

-- an implicit parameter of any name, if it is a CallStack
located :: (?loc :: CallStack) => Int -> String
located n = show n ++ " " ++ prettyCallStack ?loc

main :: IO ()
main = do
  putStrLn (f 0)
  putStrLn (f 1)
  putStrLn noStack
  putStrLn (located 7)
  putStrLn (m (0 :: Int))
  putStrLn (m True)
  putStrLn frozen
  let loc = f 0
  putStrLn loc
  print (map fst (getCallStack callStack))
  print (map (srcLocStartLine . snd) (getCallStack (let ?callStack = callStack in callStack)))
  r <- try (evaluate (myHead [])) :: IO (Either ErrorCall Int)
  putStrLn (either (const "caught") show r)
  print (null (getCallStack emptyCallStack))
  putStrLn (concatMap prettySrcLoc (map snd (getCallStack (here ()))))
  putStrLn (withStack callStack)
 where here :: HasCallStack => () -> CallStack
       here () = callStack
       withStack :: CallStack -> String
       withStack = show . length . getCallStack
