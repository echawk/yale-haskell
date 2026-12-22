-- Derived Show past 32 fields, where the fields are shown in groups
-- (compiler/derived/text-binary.mumble's show-record-chunks): several
-- constructors, a parameter, an operator field, precedences and laziness.
data T a
  = A { a0 :: Int, a1 :: Int, a2 :: Int, a3 :: Int, a4 :: Int, a5 :: Int, a6 :: Int, a7 :: Int, a8 :: Int, a9 :: Int, a10 :: Int, a11 :: Int, a12 :: Int, a13 :: Int, a14 :: Int, a15 :: Int, a16 :: Int, a17 :: Int, a18 :: Int, a19 :: Int, a20 :: Int, a21 :: Int, a22 :: Int, a23 :: Int, a24 :: Int, a25 :: Int, a26 :: Int, a27 :: Int, a28 :: Int, a29 :: Int, a30 :: Int, a31 :: Int, a32 :: Int, a33 :: Int, a34 :: Int, a35 :: Int, a36 :: Int, a37 :: Int, a38 :: Int, a39 :: Int, (<+>) :: Maybe a, lastOne :: a }
  | B a
  | C { c0 :: Maybe Int, c1 :: Maybe Int, c2 :: Maybe Int, c3 :: Maybe Int, c4 :: Maybe Int, c5 :: Maybe Int, c6 :: Maybe Int, c7 :: Maybe Int, c8 :: Maybe Int, c9 :: Maybe Int, c10 :: Maybe Int, c11 :: Maybe Int, c12 :: Maybe Int, c13 :: Maybe Int, c14 :: Maybe Int, c15 :: Maybe Int, c16 :: Maybe Int, c17 :: Maybe Int, c18 :: Maybe Int, c19 :: Maybe Int, c20 :: Maybe Int, c21 :: Maybe Int, c22 :: Maybe Int, c23 :: Maybe Int, c24 :: Maybe Int, c25 :: Maybe Int, c26 :: Maybe Int, c27 :: Maybe Int, c28 :: Maybe Int, c29 :: Maybe Int, c30 :: Maybe Int, c31 :: Maybe Int, c32 :: Maybe Int }
  deriving Show

a :: a -> T a
a x = A (-1) 1 (-3) 3 (-5) 5 (-7) 7 (-9) 9 (-11) 11 (-13) 13 (-15) 15 (-17) 17 (-19) 19 (-21) 21 (-23) 23 (-25) 25 (-27) 27 (-29) 29 (-31) 31 (-33) 33 (-35) 35 (-37) 37 (-39) 39 (Just x) x

c :: Int -> T ()
c n = C (Just n) Nothing Nothing Nothing Nothing (Just n) Nothing Nothing Nothing Nothing (Just n) Nothing Nothing Nothing Nothing (Just n) Nothing Nothing Nothing Nothing (Just n) Nothing Nothing Nothing Nothing (Just n) Nothing Nothing Nothing Nothing (Just n) Nothing Nothing

main :: IO ()
main = do
  print (a 'q')
  print (Just (a (B 'z')))
  print [c (-1), B ()]
  putStrLn (showsPrec 11 (c 2) "!")
  putStrLn (take 20 (show (a (undefined :: Int))))
