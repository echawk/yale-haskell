-- RebindableSyntax: do takes the >>= and >> in scope.
{-# LANGUAGE RebindableSyntax #-}
import Prelude hiding ((>>=), (>>), return, ifThenElse)
import qualified Prelude as P
newtype W a = W (a, [String])
(>>=) :: W a -> (a -> W b) -> W b
W (a, w) >>= f = let W (b, w') = f a in W (b, w ++ w')
(>>) :: W a -> W b -> W b
a >> b = a >>= \_ -> b
return a = W (a, [])
tell s = W ((), [s])
ifThenElse :: Bool -> a -> a -> a
ifThenElse True a _ = a
ifThenElse False _ b = b
t = do { tell "a"; x <- return 3; if x > 2 then tell "big" else tell "small"; return (x * 2) }
main = let W (a, w) = t in print a P.>> print w
