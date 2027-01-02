{-# LANGUAGE GADTs, TypeFamilies, UndecidableInstances, FlexibleContexts, ScopedTypeVariables, TypeOperators #-}
module Main where
import Data.Kind
data HNil
data a :* b
data HList l where { HNil :: HList HNil; (:*) :: a -> HList t -> HList (a :* t) }
data First
data Next p
data HIndex i where { First :: HIndex First; Next :: HIndex p -> HIndex (Next p) }
type family T l where T (h :* t) = t
class C n l where { type F n l; w :: W n l }
data W n l where { W0 :: W First l; W1 :: (C p (T l)) => W (Next p) l }
instance C First l where { type F First l = l; w = W0 }
instance C p (T l) => C (Next p) l where { type F (Next p) l = F p (T l); w = W1 }
tl :: HList l -> HList (T l)
tl (_ :* t) = t
tl _ = undefined
h :: forall n l. C n l => HIndex n -> HList l -> HList (F n l)
h First l = l
h (Next p) l = case w :: W n l of { W1 -> h p (tl l); _ -> undefined }
main = case h (Next First) ('a' :* ("Test" :* HNil)) of { (x :* _) -> putStrLn x }
