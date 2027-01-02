{-# LANGUAGE RecordWildCards, NamedFieldPuns, MultiWayIf, LambdaCase, ViewPatterns, PatternGuards, TupleSections, BangPatterns #-}
module Main where
import qualified Data.Map.Strict as M
import qualified Data.Set as S
import Data.Char
import Data.Maybe
import Data.List (sortOn, foldl', intercalate, unfoldr)
import Control.Monad.State.Strict
import Control.Monad.Except
import Text.Read (readMaybe)
-- a small scheme, in the style of husk
data Val = Atom String | List [Val] | Dot [Val] Val | Num Integer | Str String | Bool Bool | Prim String ([Val] -> Eval Val) | Fun { params :: [String], vararg :: Maybe String, body :: [Val], env :: Env }
type Env = [M.Map String Int]
data St = St { heap :: !(M.Map Int Val), next :: !Int, out :: [String] }
type Eval = StateT St (Either Err)
data Err = Unbound String | NotFun Val | Args Int [Val] | Mismatch String Val | Parse String
instance Show Val where
  show = \case Atom a -> a; List [Atom "quote", v] -> '\'' : show v; List vs -> "(" ++ unwords (map show vs) ++ ")"; Dot vs v -> "(" ++ unwords (map show vs) ++ " . " ++ show v ++ ")"; Num n -> show n; Str s -> show s; Bool b -> if b then "#t" else "#f"; Prim n _ -> "<" ++ n ++ ">"; Fun {params, vararg} -> "(lambda (" ++ unwords params ++ maybe "" (" . " ++) vararg ++ ") ...)"
instance Show Err where
  showsPrec _ (Unbound s) = showString "unbound " . showString s
  showsPrec _ (NotFun v) = showString "not a function: " . shows v
  showsPrec _ (Args n vs) = showString "expected " . shows n . showString " args, got " . showString (unwords (map show vs))
  showsPrec _ (Mismatch t v) = showString ("expected " ++ t ++ ", got ") . shows v
  showsPrec _ (Parse s) = showString "parse: " . showString s
toks :: String -> [String]
toks = unfoldr go where
  go (dropWhile isSpace -> s) = case s of
    "" -> Nothing
    c : r | c `elem` "()'" -> Just ([c], r)
    '"' : r | (a, _ : z) <- break (== '"') r -> Just ('"' : a, z)
    ';' : r -> go (dropWhile (/= '\n') r)
    _ -> Just (break (\c -> isSpace c || c `elem` "()'") s)
parse :: [String] -> Either Err (Val, [String])
parse [] = Left (Parse "eof")
parse (t : ts) = if
  | t == "(" -> list [] ts
  | t == "'" -> do { (v, r) <- parse ts; pure (List [Atom "quote", v], r) }
  | t == ")" -> Left (Parse "unexpected )")
  | '"' : s <- t -> ok (Str s)
  | Just n <- readMaybe t -> ok (Num n)
  | t `elem` ["#t", "#f"] -> ok (Bool (t == "#t"))
  | otherwise -> ok (Atom t)
 where
  ok = Right . (, ts)
  list acc (")" : r) = Right (List (reverse acc), r)
  list acc ("." : r) = parse r >>= \case { (v, ")" : r') -> Right (Dot (reverse acc) v, r'); _ -> Left (Parse "dot") }
  list acc r = parse r >>= \(v, r') -> list (v : acc) r'
parseAll s = go (toks s) where { go [] = Right []; go ts = do { (v, r) <- parse ts; (v :) <$> go r } }
alloc :: Val -> Eval Int
alloc v = state (\st@St {..} -> (next, st { heap = M.insert next v heap, next = next + 1 }))
look :: Env -> String -> Eval Int
look e s = maybe (throwError (Unbound s)) pure (listToMaybe (mapMaybe (M.lookup s) e))
eval :: Env -> Val -> Eval Val
eval e = \case
  Atom s -> look e s >>= \i -> gets ((M.! i) . heap)
  List [Atom "quote", v] -> pure v
  List [Atom "if", c, t, f] -> eval e c >>= \case { Bool False -> eval e f; _ -> eval e t }
  List [Atom "set!", Atom s, v] -> do { !x <- eval e v; i <- look e s; modify' (\st -> st { heap = M.insert i x (heap st) }); pure x }
  List (Atom "lambda" : ps : bs) -> pure (lam ps bs e)
  List (Atom "let" : List bs : rest) -> eval e (List (List (Atom "lambda" : List [n | List [n, _] <- bs] : rest) : [v | List [_, v] <- bs]))
  List (Atom "letrec" : List bs : rest) -> do
    is <- mapM (const (alloc (Bool False))) bs
    let e' = M.fromList (zip [n | List [Atom n, _] <- bs] is) : e
    forM_ (zip is bs) $ \(i, List [_, v]) -> eval e' v >>= \x -> modify' (\st -> st { heap = M.insert i x (heap st) })
    last <$> mapM (eval e') rest
  List (f : as) -> do { f' <- eval e f; as' <- mapM (eval e) as; apply f' as' }
  v -> pure v
lam (List ps) bs e = Fun [p | Atom p <- ps] Nothing bs e
lam (Dot ps (Atom r)) bs e = Fun [p | Atom p <- ps] (Just r) bs e
lam (Atom r) bs e = Fun [] (Just r) bs e
lam v _ _ = error ("lambda " ++ show v)
instance MonadFail (Either Err) where fail = Left . Parse
apply :: Val -> [Val] -> Eval Val
apply (Prim _ f) as = f as
apply Fun {..} as
  | length as < n || (length as > n && isNothing vararg) = throwError (Args n as)
  | otherwise = do
      is <- mapM alloc as1
      r <- traverse (\v -> (v,) <$> alloc (List rest)) vararg
      last <$> mapM (eval (M.fromList (maybe id (:) r (zip params is)) : env)) body
 where { n = length params; (as1, rest) = splitAt n as }
apply v _ = throwError (NotFun v)
num :: Val -> Eval Integer
num = \case { Num n -> pure n; v -> throwError (Mismatch "number" v) }
prims :: [(String, [Val] -> Eval Val)]
prims = [ (s, fmap (Num . foldl1 f) . mapM num) | (s, f) <- [("+", (+)), ("-", (-)), ("*", (*)), ("quotient", quot)] ] ++
  [ (s, \as -> mapM num as >>= \ns -> pure (Bool (and (zipWith f ns (drop 1 ns))))) | (s, f) <- [("=", (==)), ("<", (<)), (">", (>))] ] ++
  [ ("car", \case { [List (x : _)] -> pure x; [Dot (x : _) _] -> pure x; [v] -> throwError (Mismatch "pair" v); as -> throwError (Args 1 as) })
  , ("cdr", \case { [List (_ : xs)] -> pure (List xs); [Dot [_] x] -> pure x; [Dot (_ : xs) x] -> pure (Dot xs x); as -> throwError (Args 1 as) })
  , ("cons", \case { [x, List xs] -> pure (List (x : xs)); [x, Dot xs y] -> pure (Dot (x : xs) y); [x, y] -> pure (Dot [x] y); as -> throwError (Args 2 as) })
  , ("null?", \as -> pure (Bool (case as of { [List []] -> True; _ -> False }))), ("list", pure . List)
  , ("display", \as -> List [] <$ modify' (\st -> st { out = unwords (map show as) : out st }))
  , ("apply", \case { [f, List xs] -> apply f xs; as -> throwError (Args 2 as) }) ]
run :: String -> String
run s = case either Left (\vs -> runStateT (top vs) (St M.empty 0 [])) (parseAll s) of { Left e -> "error: " ++ show e; Right (vs, st) -> intercalate "; " (map show vs) ++ concatMap ("\n  | " ++) (reverse (out st)) ++ "  [" ++ show (next st) ++ "]" }
top vs = do { is <- mapM (\(n, f) -> (n,) <$> alloc (Prim n f)) prims; go (M.fromList is) vs } where
  go _ [] = pure []
  go g (List [Atom "define", Atom n, v] : r) = do { i <- alloc (Bool False); let { g' = M.insert n i g }; x <- eval [g'] v; modify' (\st -> st { heap = M.insert i x (heap st) }); go g' r }
  go g (v : r) = (:) <$> eval [g] v <*> go g r
main = mapM_ (putStrLn . run)
  [ "(+ 1 2) (* 2 3 4) '(a . (b c)) '(1 . 2)"
  , "(define fact (lambda (n) (if (< n 2) 1 (* n (fact (- n 1)))))) (fact 20) (fact 30)"
  , "(define map (lambda (f l) (if (null? l) '() (cons (f (car l)) (map f (cdr l)))))) (map (lambda (x) (* x x)) '(1 2 3)) map"
  , "(define c (let ((n 0)) (lambda () (set! n (+ n 1)) n))) (c) (c) (display (c) \"x\")"
  , "(letrec ((ev (lambda (n) (if (= n 0) #t (od (- n 1))))) (od (lambda (n) (if (= n 0) #f (ev (- n 1)))))) (list (ev 100) (od 7)))"
  , "((lambda (a . r) (list a r)) 1 2 3) (apply + '(1 2 3)) ; comment"
  , "(car 5)", "(foo)", "((lambda (x) x))", "(1 2)", "(+ 1 \"a\")", "(", ")", "(lambda x x)" ]
