{-# LANGUAGE TemplateHaskell, TypeFamilies #-}
module Main where
import Language.Haskell.TH
import FamilyShape
infixl 1 :=>
infixr 6 :@:
class a :=> b
type family a :@: b
type family F a
type instance F Int = Bool
type instance F [a] = Maybe a
data family DF a
data instance DF Int = DI | DJ Int
newtype instance DF [a] = DL a
type family Cl a where { Cl Int = Bool; Cl a = Char }
$(return [])
main :: IO ()
main = do
  mapM_ putStrLn [$(reify ''F >>= stringE . shape), $(reify ''DF >>= stringE . shape), $(reify ''Cl >>= stringE . shape)]
  mapM_ putStrLn [$(reifyFixity ''(:=>) >>= stringE . show), $(reifyFixity ''(:@:) >>= stringE . show), $(reifyFixity ''(->) >>= stringE . show), $(reifyFixity ''F >>= stringE . show)]
