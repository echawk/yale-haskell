-- Derived Read past 16 fields, where the fields are read in groups
-- (compiler/derived/text-binary.mumble's read-constructor): records,
-- positional constructors, parameters, operator fields, recursion,
-- parentheses, and texts that do not parse.
data P a = P Int Int Int Int Int Int Int a Int Int Int Int Int Int Int Int (Maybe a) [Double] 
         | Q a
  deriving (Show, Read, Eq)

data R a b = R { g1 :: Int, g2 :: Int, g3 :: Int, g4 :: Int, g5 :: Int, g6 :: Int, g7 :: Int, g8 :: Int, g9 :: Int, g10 :: Int, g11 :: Int, g12 :: Int, g13 :: Int, g14 :: Int, g15 :: Int,
    g16 :: a, (%%) :: b, next :: Maybe (R a b), g17 :: String, g18 :: String, g19 :: String, g20 :: String }
  deriving (Show, Read, Eq)

data S = S Bool Bool Bool Bool Bool Bool Bool Bool Bool Bool Bool Bool Bool Bool Bool Bool Bool deriving (Show, Read, Eq)

p :: a -> P a
p a = P 1 (-2) 3 4 5 6 7 a 9 10 11 12 13 14 15 (-16) (Just a) [1.5, -2]

r :: Maybe (R Char [Int]) -> R Char [Int]
r n = R 1 2 (-3) 4 5 (-6) 7 8 (-9) 10 11 (-12) 13 14 (-15) 'c' [1, -2] n "a" "b\"" "" "}"

s :: S
s = S False True False True False True False True False True False True False True False True False

parses :: Read a => String -> [(a, String)]
parses = reads

main :: IO ()
main = do
  print (read (show (p 'x')) == p 'x')
  print (read (" ( ( " ++ show (p (Q 'y')) ++ ") ) ") == p (Q 'y'))
  print (read (show [p "a", Q "b"]) == [p "a", Q "b"])
  print (read (show (r (Just (r Nothing)))) == r (Just (r Nothing)))
  print (read (show (r Nothing)) :: R Char [Int])
  print (parses (show s ++ " rest") :: [(S, String)])
  print (parses (drop 1 (show s)) :: [(S, String)])
  print (length (parses (take 60 (show s)) :: [(S, String)]))
  print (length (parses ("Just " ++ show s) :: [(Maybe S, String)]))
  print (length (parses ("Just (" ++ show s ++ ")") :: [(Maybe S, String)]))
  print (length (parses (takeWhile (/= '}') (show (r Nothing))) :: [(R Char [Int], String)]))
