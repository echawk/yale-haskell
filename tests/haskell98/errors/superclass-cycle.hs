-- Classes that are superclasses of each other.
module Main where
class D a => C a
class C a => D a
main :: IO ()
main = print 1
