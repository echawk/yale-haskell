{-# LANGUAGE TypeFamilies #-}
module Main where
import Data.Kind
infixr 0 :->:
class HasTrie a where
  data (:->:) a :: Type -> Type
  trie :: (a -> b) -> (a :->: b)
  untrie :: (a :->: b) -> a -> b
  enumerate :: (a :->: b) -> [(a, b)]
instance HasTrie () where
  newtype () :->: a = U a
  trie f = U (f ()); untrie (U a) () = a; enumerate (U a) = [((), a)]
instance HasTrie Bool where
  data Bool :->: x = B x x
  trie f = B (f False) (f True); untrie (B f t) b = if b then t else f; enumerate (B f t) = [(False, f), (True, t)]
instance (HasTrie a, HasTrie b) => HasTrie (Either a b) where
  data Either a b :->: x = E (a :->: x) (b :->: x)
  trie f = E (trie (f . Left)) (trie (f . Right)); untrie (E s t) = either (untrie s) (untrie t)
  enumerate (E s t) = [(Left a, x) | (a, x) <- enumerate s] ++ [(Right b, x) | (b, x) <- enumerate t]
instance (HasTrie a, HasTrie b) => HasTrie (a, b) where
  newtype (a, b) :->: x = P (a :->: b :->: x)
  trie f = P (trie (trie . curry f)); untrie (P t) = uncurry (untrie . untrie t)
  enumerate (P t) = [((a, b), x) | (a, u) <- enumerate t, (b, x) <- enumerate u]
instance HasTrie x => HasTrie [x] where
  newtype [x] :->: a = L (Either () (x, [x]) :->: a)
  trie f = L (trie (f . either (const []) (uncurry (:))))
  untrie (L t) l = untrie t (case l of { [] -> Left (); x : xs -> Right (x, xs) })
  enumerate (L t) = [(either (const []) (uncurry (:)) e, a) | (e, a) <- enumerate t]
data family a :+ b
data instance Int :+ b = IB b deriving Show
newtype instance Bool `F2` b = F2 b deriving Show
data family F2 a b
memo f = untrie (trie f)
main = do
  let f = memo (\xs -> if null xs then 0 else f (tail xs) + f (drop 2 xs) + 1 :: Integer)
  print (f (replicate 80 True))
  print (take 5 (enumerate (trie (\(a, bs) -> (length bs, a || or bs)))) :: [((Bool, [Bool]), (Int, Bool))])
  print (IB 'x', F2 3)
