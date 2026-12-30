{-# LANGUAGE TemplateHaskell #-}
-- The names in what lift gives are those of a quoted name.
import Language.Haskell.TH
import Language.Haskell.TH.Syntax (lift)

main :: IO ()
main = do
  ConE n <- runQ (lift (Nothing :: Maybe Int))
  print (n == 'Nothing)
  AppE (ConE j) _ <- runQ (lift (Just 'x'))
  print (j == 'Just)
  AppE (ConE l) _ <- runQ (lift (Left 'x' :: Either Char Int))
  print (l == 'Left)
  AppE (ConE r) _ <- runQ [| Right 'x' |]
  print (r == 'Right)
  ConE t <- runQ (lift True)
  print (t == 'True)
