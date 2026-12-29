module MainIsLib (main, foo) where
main, foo :: IO ()
main = putStrLn "MainIsLib.main"
foo = putStrLn "MainIsLib.foo"
