{-# LANGUAGE TypeFamilies, DataKinds, ConstraintKinds, UndecidableInstances #-}
-- Type families applied to more arguments than they are declared with, and
-- at an argument that itself reduces.
module Main where
import Control.Monad.ST
import Data.Kind (Type, Constraint)
import Data.STRef

type family Mut (v :: Type -> Type) :: Type -> Type -> Type
type instance Mut Maybe = STRef

type family State (m :: Type -> Type)
type instance State (ST s) = s

freeze :: Mut Maybe (State (ST s)) a -> ST s (Maybe a)
freeze = fmap Just . readSTRef

new :: (forall s. ST s (Mut Maybe s a)) -> Maybe a
new p = runST (do { mv <- p; freeze mv })

type family FMut :: Type -> Type
type instance FMut = []
type family FState (m :: Type)
type instance FState Char = Int

total :: FMut (FState Char) -> Int
total = sum

rapp :: a -> (a -> r) -> r
rapp arg fun = fun arg

data Dict (c :: Constraint) where
  Dict :: c => Dict c

class Foo (e :: Type) (r :: [Type]) where foo :: proxy e -> proxy' r -> String
instance Foo e (e ': r) where foo _ _ = "head"

type family R :: [Type]
type family F (a :: [Type]) :: [Type]

-- (a given equality that mentions its own left-hand side)
dict :: (R ~ (Int ': F R)) => Dict (Foo Int R)
dict = Dict

main :: IO ()
main = do
  print (new (newSTRef 'x'))
  print ([1, 2, 3] `rapp` total)
