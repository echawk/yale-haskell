{-# LANGUAGE RankNTypes, ScopedTypeVariables #-}
-- Language.Haskell.TH.YaleSplice: Yale Haskell's own, not GHC's.  How a
-- splice's result reaches the compiler (src/compiler/th/splices.mumble):
-- as source text, printed with pprint, that the compiler parses where the
-- splice was.  The built-in syntax's names ((,), (), [], (:)), which pprint
-- qualifies as GHC does (GHC.Internal.Tuple.(,)), are printed as the
-- syntax; other global names stay qualified with their original module,
-- which the compiler resolves even where that module is not imported.
module Language.Haskell.TH.YaleSplice (
    spliceExpText, splicePatText, spliceTypeText, spliceDecsText, spliceTopDeclsText,
    yaleTypedQuote, yaleTypedSplice, yalePatExp
  ) where

import Data.Data
import Data.IORef
import Data.Char (isAlpha, ord)
import Data.List (isInfixOf, nub)
import Control.Monad (filterM)
import THPrims (primTHQuery)
import System.IO.Unsafe (unsafePerformIO)
import Language.Haskell.TH.Syntax
import Language.Haskell.TH.Ppr (pprint)

-- typed Template Haskell, on the untyped: [|| e ||] is
-- yaleTypedQuote [| e |], and $$(c) is $(yaleTypedSplice c)
-- (parser/exp-parser.mumble)
yaleTypedQuote :: Quote m => m Exp -> Code m a
yaleTypedQuote = unsafeCodeCoerce

yaleTypedSplice :: Quote m => Code m a -> m Exp
yaleTypedSplice = unTypeCode

-- pattern P = $(p) builds with the pattern as an expression (parser/
-- pattern-parser.mumble's pattern->exp)
yalePatExp :: Quote m => m Pat -> m Exp
yalePatExp = fmap patExp

patExp :: Pat -> Exp
patExp p = case p of
  LitP l        -> LitE l
  VarP n        -> VarE n
  TupP ps       -> TupE (map (Just . patExp) ps)
  UnboxedTupP ps -> UnboxedTupE (map (Just . patExp) ps)
  ConP n ts ps  -> foldl AppE (foldl AppTypeE (ConE n) ts) (map patExp ps)
  InfixP a n b  -> InfixE (Just (patExp a)) (ConE n) (Just (patExp b))
  UInfixP a n b -> UInfixE (patExp a) (ConE n) (patExp b)
  ParensP q     -> ParensE (patExp q)
  BangP q       -> patExp q
  RecP n fs     -> RecConE n [ (f, patExp q) | (f, q) <- fs ]
  ListP ps      -> ListE (map patExp ps)
  SigP q t      -> SigE (patExp q) t
  _             -> error "a pattern synonym with = needs a pattern that is also an expression"

spliceExpText :: Q Exp -> String
spliceExpText q = unsafePerformIO (fmap (pprint . yaleNames) (unQ q >>= finalized))

splicePatText :: Q Pat -> String
splicePatText q = unsafePerformIO (fmap (pprint . yaleNames) (unQ q >>= finalized))

spliceTypeText :: Q Type -> String
spliceTypeText q = unsafePerformIO (fmap (pprint . yaleNames) (unQ q >>= finalized))

spliceDecsText :: Q [Dec] -> String
spliceDecsText q = unsafePerformIO
  (fmap (pprint . yaleNames) (unQ q >>= finalized >>= visibleBinders (const True)))

-- A declaration's newName'd name is in scope in the rest of the module by
-- its own name, as in GHC, unless the module has that name already.
visibleBinders :: (Name -> Bool) -> [Dec] -> IO [Dec]
visibleBinders wanted ds = do
  let us = nub [ (ns, occString o, u)
               | (ns, n@(Name o (NameU u))) <- concatMap decBinders ds, wanted n ]
      single = [ p | p@(ns, o, _) <- us, length [ () | (ns', o', _) <- us, (ns', o') == (ns, o) ] == 1 ]
  free <- filterM (\(ns, o, _) -> fmap null (primTHQuery "own-name" (ns : ' ' : o))) single
  return (if null free then ds else everywhere (plainName [ (o, u) | (_, o, u) <- free ]) ds)

plainName :: forall a. Data a => [(String, Uniq)] -> a -> a
plainName free x = case cast x of
  Just (Name o (NameU u)) | (occString o, u) `elem` free ->
    case cast (Name o NameS) of
      Just y  -> y
      Nothing -> x
  _ -> x

-- What a declaration declares: types and classes (t), constructors (d) and
-- variables (v).
decBinders :: Dec -> [(Char, Name)]
decBinders d = case d of
  FunD n _                -> [('v', n)]
  ValD p _ _              -> [ ('v', n) | n <- patBinders p ]
  SigD n _                -> [('v', n)]
  ForeignD (ImportF _ _ _ n _) -> [('v', n)]
  DataD _ n _ _ cs _      -> ('t', n) : concatMap conBinders cs
  NewtypeD _ n _ _ c _    -> ('t', n) : conBinders c
  TypeDataD n _ _ cs      -> ('t', n) : concatMap conBinders cs
  DataInstD _ _ _ _ cs _  -> concatMap conBinders cs
  NewtypeInstD _ _ _ _ c _ -> conBinders c
  TySynD n _ _            -> [('t', n)]
  KiSigD n _              -> [('t', n)]
  DataFamilyD n _ _       -> [('t', n)]
  OpenTypeFamilyD h       -> familyBinder h
  ClosedTypeFamilyD h _   -> familyBinder h
  ClassD _ n _ _ ds       -> ('t', n) : concatMap decBinders ds
  InstanceD _ _ _ ds      -> concatMap instanceBinders ds
  PatSynD n _ _ _         -> [('d', n)]
  _                       -> []
  where familyBinder (TypeFamilyHead n _ _ _) = [('t', n)]
        instanceBinders i = case i of
          DataInstD _ _ _ _ _ _    -> decBinders i
          NewtypeInstD _ _ _ _ _ _ -> decBinders i
          _                        -> []

patBinders :: Pat -> [Name]
patBinders p = case p of
  VarP n     -> [n]
  TupP ps    -> concatMap patBinders ps
  ConP _ _ ps -> concatMap patBinders ps
  BangP q    -> patBinders q
  TildeP q   -> patBinders q
  SigP q _   -> patBinders q
  AsP n q    -> n : patBinders q
  _          -> []

conBinders :: Con -> [(Char, Name)]
conBinders c = case c of
  NormalC n _      -> [('d', n)]
  RecC n fs        -> ('d', n) : [('v', f) | (f, _, _) <- fs]
  InfixC _ n _     -> [('d', n)]
  ForallC _ _ k    -> conBinders k
  GadtC ns _ _     -> [('d', n) | n <- ns]
  RecGadtC ns fs _ -> [('d', n) | n <- ns] ++ [('v', f) | (f, _, _) <- fs]

-- the finalizers addModFinalizer left, run once the splice has (and any
-- they leave in turn)
finalized :: a -> IO a
finalized x = do
  fs <- atomicModifyIORef' yaleModFinalizers (\fs -> ([], fs))
  if null fs then return x else mapM_ unQ fs >> finalized x

-- the declarations addTopDecls added while the splice ran, taken once its
-- text (the argument) is (src/compiler/th/splices.mumble's run-splice):
-- they join the module
spliceTopDeclsText :: String -> String
spliceTopDeclsText text = unsafePerformIO $ do
  added <- atomicModifyIORef' yaleTopDecls (\ds -> (length text `seq` [], ds))
  -- a name that the splice does not mention is the module's, as those of a
  -- splice of declarations
  ds <- visibleBinders (\(Name o f) -> case f of
                          NameU u -> not ((occString o ++ '_' : show u) `isInfixOf` text)
                          _       -> False) added
  return (if null ds then "" else pprint (yaleNames ds))

yaleNames :: Data a => a -> a
yaleNames = everywhere (splitClauses . unresolvedOp . resolvedOperand . charList . builtinName)

-- a list of characters is a string, as in GHC's conversion of a splice,
-- and neither OverloadedLists nor OverloadedStrings makes it another type
charList :: forall a. Data a => a -> a
charList x = case cast x of
  Just (ListE es@(_ : _))
    | Just s <- mapM char es
    , Just y <- cast (SigE (LitE (StringL s)) (AppT ListT (ConT charName))) -> y
  _ -> x
  where
    char (LitE (CharL c)) = Just c
    char _                = Nothing
    charName = mkNameG_tc "ghc-internal" "GHC.Internal.Types" "Char"

-- a resolved operator's application in an unresolved one, in the
-- parentheses that pprint leaves out
resolvedOperand :: forall a. Data a => a -> a
resolvedOperand x = case cast x of
    Just (UInfixE a o b) | Just y <- cast (UInfixE (expr a) o (expr b)) -> y
    _ -> case cast x of
      Just (UInfixP a o b) | Just y <- cast (UInfixP (pat a) o (pat b)) -> y
      _ -> x
  where
    expr e@(InfixE (Just _) _ (Just _)) = ParensE e
    expr e = e
    pat p@(InfixP _ _ _) = ParensP p
    pat p = p

-- an unresolved operator of a type, marked for Ppr's pprInfixT to leave its
-- operands without parentheses: the parser resolves their fixities
unresolvedOp :: forall a. Data a => a -> a
unresolvedOp x = case cast x of
  Just (UInfixT a (Name o f) b) ->
    case cast (UInfixT a (Name (mkOccName ('\1' : occString o)) f) b) of
      Just y  -> y
      Nothing -> x
  _ -> x

everywhere :: (forall a. Data a => a -> a) -> (forall a. Data a => a -> a)
everywhere f x = f (gmapT (everywhere f) x)

builtinName :: forall a. Data a => a -> a
builtinName x = case cast x of
  Just n  -> case cast (unqualifyBuiltin n) of
               Just y  -> y
               Nothing -> x
  Nothing -> x

-- a function's clauses as declarations of their own: pprint prints those of
-- a let one below the other, which in braces need a semicolon between
splitClauses :: forall a. Data a => a -> a
splitClauses x = case cast x of
  Just (FunD f cs@(_ : _ : _) : ds) ->
    case cast ([ FunD f [c] | c <- cs ] ++ ds) of
      Just y  -> y
      Nothing -> x
  _ -> x

unqualifyBuiltin :: Name -> Name
unqualifyBuiltin n@(Name occ (NameG _ _ m))
  | modString m `elem` ["GHC.Internal.Tuple", "GHC.Internal.Types"]
  , builtinSyntax (occString occ) = Name occ NameS
  | otherwise = n
-- a newName's name keeps its unique: pprint would number the names it
-- prints from 0, and those of two splices (addTopDecls's) would clash
unqualifyBuiltin (Name occ (NameU u))
  | take 1 s /= "" && (isAlpha (head s) || head s == '_')
  = Name (mkOccName (s ++ "_" ++ show u)) NameS
  | otherwise = Name (mkOccName (s ++ '%' : map symbol (show u))) NameS
  where s = occString occ
        -- (an operator's digits as symbols)
        symbol c = "!#$&*+./<=" !! (ord c - ord '0')
unqualifyBuiltin n = n

builtinSyntax :: String -> Bool
builtinSyntax s = s `elem` ["()", "[]", ":"] || take 2 s == "(,"
