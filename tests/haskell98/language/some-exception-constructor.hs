{-# LANGUAGE ScopedTypeVariables, LambdaCase #-}
module Main where
import Control.Exception
import Control.Monad
import Data.Typeable (cast)
import System.IO.Error
import qualified Control.Exception as E (SomeException (..), throwIO)
data E1 = E1 Int deriving Show
instance Exception E1 where { toException = SomeException; displayException (E1 n) = "E1 with " ++ show n }
data Super = forall e. Exception e => Super e
instance Show Super where show (Super e) = "Super " ++ show e
instance Exception Super
data Sub = Sub deriving Show
instance Exception Sub where { toException = toException . Super; fromException x = do { Super e <- fromException x; cast e } }
main = do
  print (SomeException (userError "x"), SomeException DivideByZero, SomeException (ErrorCall "q"), SomeException (E1 1))
  putStrLn (displayException (SomeException (E1 2)))
  print (fmap (\(E1 n) -> n) (fromException (SomeException (E1 3))), (fromException (SomeException (userError "u")) :: Maybe IOException), (fromException (SomeException Overflow) :: Maybe ArithException))
  print (map (\case { SomeException e -> displayException e }) [toException (E1 4), SomeException (userError "w"), toException Sub])
  (throwIO (E1 5) `catch` \(e :: SomeException) -> putStrLn (displayException e))
  (throwIO (SomeException (E1 6)) `catch` \(E1 n) -> print n)
  (throwIO Sub `catch` \Sub -> putStrLn "sub"); (throwIO Sub `catch` \(e :: Super) -> print e)
  r <- try (evaluate (product [1, error "bad"])) :: IO (Either SomeException Int)
  putStrLn (either (\(SomeException e) -> "caught " ++ takeWhile (/= '\n') (show e)) show r)
  r <- try (E.throwIO (E.SomeException (ErrorCall "z"))); print (either (\(ErrorCall m) -> m) (const "") r)
  forM_ [SomeException (E1 7), SomeException Sub] $ \e -> case fromException e of { Just (E1 n) -> print n; _ -> putStrLn "other" }
