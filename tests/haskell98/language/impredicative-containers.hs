-- ImpredicativeTypes: polymorphic values in lists and Maybe, and patterns on them.
{-# LANGUAGE ImpredicativeTypes #-}
ids :: [forall a. a -> a]
ids = [id, \x -> x]
app :: (forall a. a -> a) -> (Int, Bool)
app f = (f 1, f True)
h :: Maybe (forall a. [a] -> Int) -> Int
h (Just f) = f [1,2] + f "abc"
h Nothing = 0
main = do { print (map app ids); print (h (Just length)); print (length ids); print (app (head ids)); print (app $ id) }
