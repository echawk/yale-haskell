{-# LANGUAGE OverloadedLabels, DataKinds, FlexibleInstances, MultiParamTypeClasses, ScopedTypeVariables, TypeApplications, UndecidableInstances, FlexibleContexts, AllowAmbiguousTypes #-}
import GHC.OverloadedLabels
import GHC.TypeLits
import GHC.Records
import Data.Proxy
newtype L = L String deriving Show
instance KnownSymbol s => IsLabel s L where fromLabel = L (symbolVal (Proxy :: Proxy s))
data Pt = Pt { px :: Int, py :: Int }
instance HasField l r a => IsLabel l (r -> a) where fromLabel = getField @l
main = do { print (#foo :: L); print (#px (Pt 1 2) + #py (Pt 1 2) :: Int) }
