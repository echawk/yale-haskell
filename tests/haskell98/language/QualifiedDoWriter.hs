module QualifiedDoWriter where
import Prelude hiding ((>>=), (>>), return, fmap, fail)
newtype W a = W (a, [String])
run :: W a -> (a, [String])
run (W p) = p
tell :: String -> W ()
tell s = W ((), [s])
return :: a -> W a
return x = W (x, [])
(>>=) :: W a -> (a -> W b) -> W b
W (a, w) >>= f = let W (b, w') = f a in W (b, w ++ w')
(>>) :: W a -> W b -> W b
m >> k = m >>= \_ -> k
mfix :: (a -> W a) -> W a
mfix f = let W (a, w) = f a in W (a, w)
join :: W (W a) -> W a
join m = m >>= id
fmap :: (a -> b) -> W a -> W b
fmap f (W (a, w)) = W (f a, w)
fail :: String -> W a
fail = error
