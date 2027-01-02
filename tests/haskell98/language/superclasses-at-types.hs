{-# LANGUAGE UndecidableInstances, UndecidableSuperClasses, GADTs, ConstraintKinds, QuantifiedConstraints, TypeFamilies, DefaultSignatures, FunctionalDependencies, AllowAmbiguousTypes #-}
module Main where
import Data.Kind
import qualified Data.Map as M
class (Show (f Int), Monoid (f String)) => Box f where box :: a -> f a; unb :: f a -> Maybe a
instance Box [] where { box x = [x]; unb = foldr (\a _ -> Just a) Nothing }
instance Box Maybe where { box = Just; unb = id }
useBox :: forall f. Box f => f String -> String
useBox s = show (box 3 :: f Int) ++ maybe "" id (unb (s <> mempty <> box "!"))
class (Ord (Key c), Show (Key c)) => Coll c where
  type Key c; type Key c = Int
  ins :: Key c -> c -> c
  keys :: c -> [Key c]
  showKeys :: c -> String
  showKeys = unwords . map show . keys
  default ins :: (c ~ [Key c]) => Key c -> c -> c
  ins = (:)
instance Coll [Int] where keys = id
instance Coll (M.Map Char b) where { type Key (M.Map Char b) = Char; ins k m = M.adjust id k m; keys = M.keys }
maxKey :: Coll c => c -> Maybe (Key c)
maxKey c = case keys c of { [] -> Nothing; ks -> Just (maximum ks) }
data Some (c :: Type -> Constraint) where Some :: c a => a -> Some c
class (Show a, Ord a) => SO a; instance (Show a, Ord a) => SO a
cmpS :: Some SO -> String
cmpS (Some a) = show a ++ show (a < a) ++ show (maximum [a, a])
data Rec a = Rec a (Maybe (Rec [a]))
instance (Show a, forall x. Show x => Show [x]) => Show (Rec a) where
  show (Rec a r) = show a ++ maybe "" (("/" ++) . show) r
class Conv a b | a -> b where conv :: a -> b
instance Conv Int String where conv = show
instance (Conv a b, Show b) => Conv [a] [b] where conv = map conv
data Two a = Two a
instance (Conv a b, Conv b c, Show c) => Conv (Two a) (Maybe c) where conv (Two a) = Just (conv (conv a))
instance Conv Char Int where conv = fromEnum
cv :: (Conv a b, Show b, Show a) => a -> String
cv a = show a ++ show (conv a) ++ show (conv [a])
poly :: forall a. (Show a, Show (Maybe a)) => Int -> a -> String
poly 0 a = show (Just a)
poly n a = poly (n - 1) (a, [a])
main = do
  putStrLn (useBox ["x"] ++ useBox (Just "y"))
  putStrLn (showKeys (ins 4 [1, 2 :: Int]) ++ showKeys (M.fromList [('a', ()), ('b', ())]))
  print (maxKey [1, 9, 3 :: Int], maxKey (M.fromList [('q', 1)]))
  mapM_ (putStrLn . cmpS) [Some 'a', Some (Just [1]), Some (Left 3 :: Either Int ())]
  print (Rec 'a' (Just (Rec "b" (Just (Rec ["c"] Nothing)))))
  putStrLn (cv (3 :: Int))
  print (conv (Two (35 :: Int)))
  putStrLn (poly 2 'x')
