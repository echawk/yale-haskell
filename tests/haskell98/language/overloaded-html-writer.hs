{-# LANGUAGE FunctionalDependencies, TypeFamilies, UndecidableInstances, OverloadedStrings, ExtendedDefaultRules, DerivingVia, DefaultSignatures #-}
module Main where
-- lucid style: an HTML writer monad with overloaded attributes; hspec-ish spec
import Data.String
import Data.Functor.Identity
import qualified Data.Map as M
import Control.Monad
import Control.Monad.State
import Data.IORef
import Data.List (intercalate, sort)
import Data.Monoid

newtype HtmlT m a = HtmlT { runHtmlT :: m (Endo String, a) }
type Html = HtmlT Identity
instance Monad m => Functor (HtmlT m) where fmap = liftM
instance Monad m => Applicative (HtmlT m) where { pure a = HtmlT (pure (mempty, a)); (<*>) = ap }
instance Monad m => Monad (HtmlT m) where HtmlT m >>= f = HtmlT $ do { (w, a) <- m; (w', b) <- runHtmlT (f a); pure (w <> w', b) }
instance MonadTrans HtmlT where lift m = HtmlT ((,) mempty <$> m)
instance MonadState s m => MonadState s (HtmlT m) where { get = lift get; put = lift . put }
instance (Monad m, a ~ ()) => IsString (HtmlT m a) where fromString = raw . concatMap esc
instance (Monad m, a ~ ()) => Semigroup (HtmlT m a) where (<>) = (>>)
instance (Monad m, a ~ ()) => Monoid (HtmlT m a) where mempty = pure ()
raw :: Monad m => String -> HtmlT m ()
raw s = HtmlT (pure (Endo (s ++), ()))
esc :: Char -> String
esc = \c -> case c of { '<' -> "&lt;"; '>' -> "&gt;"; '&' -> "&amp;"; '"' -> "&quot;"; c -> [c] }
data Attribute = Attribute String String deriving (Eq, Ord)
class With a where with :: a -> [Attribute] -> a
instance Monad m => With (HtmlT m a) where
  with (HtmlT m) as = HtmlT $ do { (w, a) <- m; let { (tag, rest) = break (`elem` " >") (appEndo w "") }; pure (Endo ((tag ++ concat [' ' : k ++ "=\"" ++ concatMap esc v ++ "\"" | Attribute k v <- as] ++ rest) ++), a) }
instance Monad m => With (HtmlT m a -> HtmlT m a) where with f as = \x -> with (f x) as
-- tag [attrs] body, or tag body
class Term arg result | result -> arg where { term :: String -> arg -> result }
instance (Monad m, f ~ HtmlT m a) => Term [Attribute] (f -> HtmlT m a) where term name as = with (el name) as
instance Monad m => Term (HtmlT m a) (HtmlT m a) where term name = el name
el :: Monad m => String -> HtmlT m a -> HtmlT m a
el n b = raw ("<" ++ n ++ ">") *> b <* raw ("</" ++ n ++ ">")
div_, p_, ul_, li_, h1_, a_ :: Term arg result => arg -> result
div_ = term "div"; p_ = term "p"; ul_ = term "ul"; li_ = term "li"; h1_ = term "h1"; a_ = term "a"
class_, href_ :: String -> Attribute
class_ = Attribute "class"
href_ = Attribute "href"
toHtml :: (Monad m, Show a) => a -> HtmlT m ()
toHtml = fromString . show
render :: Html a -> String
render = flip appEndo "" . fst . runIdentity . runHtmlT
renderT :: Monad m => HtmlT m a -> m String
renderT = fmap (flip appEndo "" . fst) . runHtmlT

page :: [(String, Int)] -> Html ()
page xs = div_ [class_ "main"] $ do
  h1_ "Totals & \"more\""
  ul_ . forM_ xs $ \(n, k) -> li_ [class_ (if k > 1 then "big" else "small")] (a_ [href_ ("/" ++ n)] (fromString n) >> ": " >> toHtml k)
  p_ (foldMap (toHtml . snd) xs)

counter :: HtmlT (State Int) ()
counter = replicateM_ 3 $ p_ $ do { n <- get; put (n * 2); toHtml n }

-- specs
data Tree = Group String [Tree] | It String (IO Result)
data Result = Ok | Fail String
newtype SpecM a = SpecM (State [Tree] a) deriving (Functor, Applicative, Monad) via (State [Tree])
class Example e where { check :: e -> IO Result }
instance Example Bool where check b = pure (if b then Ok else Fail "False")
instance a ~ () => Example (IO a) where check io = Ok <$ io
instance Example Result where check = pure
instance (Show a, Enum a, Num a, Example r) => Example (a -> r) where
  check f = go 0 where
          go n | n > 20 = pure Ok
          go n = check (f (fromIntegral n)) >>= \r -> case r of { Ok -> go (n + 1 :: Int); Fail m -> pure (Fail ("falsified by " ++ show (fromIntegral n `asTypeOf` arg f) ++ ": " ++ m)) }
          arg :: (b -> c) -> b
          arg _ = undefined
describe :: String -> SpecM () -> SpecM ()
describe n (SpecM m) = SpecM (modify (Group n (reverse (execState m [])) :))
it :: Example e => String -> e -> SpecM ()
it n e = SpecM (modify (It n (check e) :))
infix 1 `shouldBe`
shouldBe :: (Eq a, Show a) => a -> a -> Result
shouldBe a b | a == b = Ok | otherwise = Fail ("expected " ++ show b ++ ", got " ++ show a)
runSpec :: SpecM () -> IO ()
runSpec (SpecM m) = do
  bad <- newIORef (0 :: Int)
  let go i (Group n ts) = putStrLn (replicate i ' ' ++ n) >> mapM_ (go (i + 2)) ts
      go i (It n act) = act >>= \r -> case r of { Ok -> putStrLn (replicate i ' ' ++ "+ " ++ n); Fail e -> modifyIORef' bad (+ 1) >> putStrLn (replicate i ' ' ++ "- " ++ n ++ " (" ++ e ++ ")") }
  mapM_ (go 0) (reverse (execState m []))
  readIORef bad >>= \n -> putStrLn (show n ++ " failed")

main :: IO ()
main = do
  putStrLn (render (page [("x", 1), ("y<z", 22)]))
  putStrLn (evalState (renderT counter) 5)
  runSpec $ do
    describe "arith" $ do
      it "adds" (1 + 1 == (2 :: Int))
      it "is commutative" (\a b -> a + b == (b + a :: Int))
      it "has no 7" (\a -> a `shouldBe` (if a == 7 then 0 else a :: Integer))
      describe "nested" (it "io" (putStrLn "running"))
    describe "lists" $ it "sorts" (sort [3, 1, 2] `shouldBe` [1, 2, 3 :: Int])
