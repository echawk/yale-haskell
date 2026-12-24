-- makeLenses by hand: generated code updates a field by its global name.
{-# LANGUAGE TemplateHaskell #-}
import LensTH
data Foo = Foo { _bar :: Int, _baz :: String } deriving Show
makeLenses' ''Foo
main = do { print (view' bar (Foo 1 "a")); print (over' baz (++ "!") (Foo 1 "a")); putStrLn $(descr ''Foo) ; putStrLn $(descr ''Maybe); putStrLn $(descr ''Functor) }
