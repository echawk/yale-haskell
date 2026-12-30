-- superclasses of a hidden multi-parameter constraint
{-# LANGUAGE GADTs, RankNTypes, MultiParamTypeClasses, FlexibleContexts #-}
module Main where
class Show (l a) => LC l a where hm :: l a -> String -> Maybe (l a)
data EL l a = forall l'. (LC l' a) => EL (l' a) (l' a -> l a)
tr :: LC l a => EL l a -> String
tr (EL x f) = show x ++ show (f x)
data M ts l a = M (EL l a) ts
instance (Show ts, Show (l a), LC l a) => Show (M ts l a) where
  show (M (EL x f) t) = show x ++ show t ++ show (f x)
instance (Show ts, LC l a) => LC (M ts l) a where
  hm (M (EL x f) t) s = case hm x s of { Just y -> Just (M (EL y f) t); Nothing -> Nothing }
instance LC [] Int where hm x _ = Just (0:x)
main = do
  let m = M (EL [1,2::Int] id) 'c'
  print m
  print (hm m "")
