{-# LANGUAGE TypeFamilies, UndecidableInstances #-}
-- an instance's head with a data family's application at a variable that the
-- argument before decides: EmbedAs m (Child m) (as in HSP)
class Gen m where
  data Child m
  text :: String -> Child m
  shown :: Child m -> String
class Gen m => EmbedAs m c where
  embed :: c -> [Child m]
newtype I a = I a
data Html
instance Gen Html where
  data Child Html = H String
  text = H
  shown (H s) = "<" ++ s ++ ">"
instance Gen m => Gen (I m) where
  newtype Child (I m) = C (Child m)
  text = C . text
  shown (C c) = "I " ++ shown c
instance Gen m => EmbedAs m (Child m) where
  embed c = [c]
instance {-# OVERLAPPABLE #-} EmbedAs m c => EmbedAs m [c] where
  embed = concatMap embed
instance {-# OVERLAPPING #-} Gen m => EmbedAs m String where
  embed s = [text s]
page :: [Child (I Html)]
page = embed [embed "a", embed "b" :: [Child (I Html)]]
main :: IO ()
main = mapM_ (putStrLn . shown) page
