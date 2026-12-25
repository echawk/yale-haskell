{-# LANGUAGE ScopedTypeVariables #-}
-- Two local functions that call each other, their signatures repeating the
-- enclosing one's constraints on its scoped variable
import Control.Applicative
newtype St a = St { unSt :: String -> [(a, String)] }
newtype PP a = PP { unPP :: Int -> St a }
instance Functor St where fmap f (St g) = St (\s -> [(f a, r) | (a, r) <- g s])
instance Applicative St where { pure x = St (\s -> [(x, s)]); St f <*> St g = St (\s -> [(h a, r') | (h, r) <- f s, (a, r') <- g r]) }
instance Monad St where St g >>= k = St (\s -> concat [unSt (k a) r | (a, r) <- g s])
instance Functor PP where fmap f p = PP (\v -> fmap f (unPP p v))
instance Applicative PP where { pure x = PP (\_ -> pure x); f <*> x = PP (\v -> unPP f v <*> unPP x v) }
instance Monad PP where m >>= k = PP (\v -> unPP m v >>= \x -> unPP (k x) v)
class Alternative m => CP m where char :: Char -> m Char
instance Alternative PP where { empty = PP (\_ -> St (const [])); a <|> b = PP (\v -> St (\s -> case unSt (unPP a v) s of { [] -> unSt (unPP b v) s; r -> r })) }
instance CP PP where char c = PP (\_ -> St (\s -> case s of { d : r | d == c -> [(c, r)]; _ -> [] }))

w3 :: forall m. (Monad m, CP m) => m Int -> m [Int]
w3 d = verLoop [1]
  where
        verLoop :: (Monad m, CP m) => [Int] -> m [Int]
        verLoop acc = verLoop' acc <|> pure acc
        verLoop' :: (Monad m, CP m) => [Int] -> m [Int]
        verLoop' acc = char '.' >>= \_ -> d >>= \x -> verLoop (x : acc)
main = print (map fst (unSt (unPP (w3 (1 <$ char '1' <|> 2 <$ char '2')) 7) "1.2"))
