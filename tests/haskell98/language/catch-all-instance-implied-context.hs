{-# LANGUAGE UndecidableInstances, UndecidableSuperClasses #-}
-- instance (Data XmlD t, Show t) => Xml t: its dictionary also takes the
-- superclass Sat (XmlD t) that Data XmlD t implies.
module Main where

class Sat a where dict :: a
class Sat (ctx a) => Data ctx a where
  gmap :: P ctx -> (forall d. Data ctx d => d -> r) -> a -> r
data P c = P
class Data XmlD a => Xml a where
  toXml :: a -> String
  toXml = tr
data XmlD a = XmlD { run :: a -> String }
instance Xml t => Sat (XmlD t) where dict = XmlD toXml
instance Data XmlD Int where gmap _ f n = f n
instance Data XmlD Bool where gmap _ f n = f (3 :: Int)
instance {-# OVERLAPPABLE #-} (Data XmlD t, Show t) => Xml t
instance Xml Int where toXml = show

tr :: Xml t => t -> String
tr x = gmap (P :: P XmlD) (run dict) x
main = putStrLn (toXml True)
