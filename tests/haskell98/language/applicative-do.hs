-- ApplicativeDo: which statements are combined with <*> and which with >>=,
-- in a type that shows it, and types that are no Monad.
import Data.Functor.Const
import Data.Functor.Identity

newtype M a = M (Bool -> (Maybe String, a))

run :: String -> M a -> IO ()
run name (M m) = putStrLn (name ++ ": " ++ maybe "nothing" id (fst (m False)))

paren :: Bool -> String -> String
paren p s = if p then "(" ++ s ++ ")" else s

instance Functor M where
  fmap f (M m) = M (\ p -> fmap f (m p))
instance Applicative M where
  pure a = M (\ _ -> (Nothing, a))
  M f <*> M a = M (\ p -> let { (d1, g) = f True; (d2, x) = a True }
                          in (Just (paren p (maybe "pure" id d1 ++ " | " ++ maybe "pure" id d2)), g x))
instance Monad M where
  M m >>= k = M (\ p -> let { (d1, a) = m True; M n = k a; (d2, b) = n True }
                        in case (d1, d2) of
                             (Just x, Just y) -> (Just (paren p (x ++ "; " ++ y)), b)
                             (Nothing, y) -> (y, b)
                             (x, _) -> (x, b))
instance MonadFail M where fail _ = M (\ _ -> (Just "fail", undefined))

a, b, c, d :: M Int
[a, b, c, d] = [M (\ _ -> (Just [n], fromEnum n)) | n <- "abcd"]

newtype V e a = V (Either e a) deriving Show
instance Functor (V e) where fmap f (V x) = V (fmap f x)
instance Monoid e => Applicative (V e) where
  pure = V . Right
  V (Left x) <*> V (Left y) = V (Left (x <> y))
  V f <*> V x = V (f <*> x)

field :: String -> Maybe Int -> V [String] Int
field name = V . maybe (Left [name ++ " is missing"]) Right

form :: Maybe Int -> Maybe Int -> V [String] (Int, Int)
form x y = do
  w <- field "width" x
  let two = 2
  h <- field "height" y
  pure (w * two, h)

names :: Const [String] ()
names = do
  Const ["x"]
  _ <- Const ["y"]
  ~(p, q) <- Const ["z"]
  return $ const () (p, q :: Int)

main :: IO ()
main = do
  run "independent" (do { x <- a; y <- b; return (x + y) })
  run "last action" (do { x <- a; y <- b; const c (x + y) })
  run "chain" (do { x <- a; y <- const b x; return y })
  run "two halves" (do { x <- a; y <- const b x; z <- c; w <- const d z; return (y, w) })
  run "group then rest" (do { x <- a; y <- b; z <- const c x; w <- const d y; return (z, w) })
  run "strict pattern" (do { x <- a; (0, y) <- fmap ((,) 0) b; z <- c; return (x, y, z) })
  run "body statements" (do { a; b; x <- c; d; return x })
  run "let between" (do { x <- a; let { k = x + 1 }; y <- b; return (k + y) })
  print (form (Just 3) (Just 4))
  print (form Nothing Nothing)
  print (getConst names)
  print (runIdentity (do { x <- Identity 1; let { y = 2 }; z <- Identity (x + y); pure (x, y, z) }))
  r <- do { x <- pure 'p'; y <- pure (x, 'q'); return [x, snd y] }
  putStrLn r
