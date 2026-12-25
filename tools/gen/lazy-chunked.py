#!/usr/bin/env python3
"""Generate the modules of lazy ByteStrings and lazy Texts.

    tools/gen/lazy-chunked.py

Data.ByteString.Lazy, Data.ByteString.Lazy.Char8 and Data.Text.Lazy are
one design: a lazy list of nonempty strict chunks (bytestring's and
text's; the types are in Data.ByteString.Lazy.Internal and
Data.Text.Lazy.Internal), worked on a chunk at a time by the strict
module's functions, so that an infinite or a streamed value works and
only what is wanted is read.  CORE below is what the three share; the
rest is under each module's name.  Counts and indices are Int64.
"""
import os, re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIB = os.path.join(ROOT, 'lib', 'haskell98')

# T the lazy type, E its element, S the strict module (S.T its type)
CORE = '''
-- Making them

empty :: T
empty = Empty

singleton :: E -> T
singleton c = Chunk (S.singleton c) Empty

unpack :: T -> [E]
unpack = foldrChunks (\\c r -> S.unpack c ++ r) []

fromChunks :: [S.T] -> T
fromChunks = P.foldr chunk Empty

toChunks :: T -> [S.T]
toChunks = foldrChunks (:) []

cons :: E -> T -> T
cons c t = Chunk (S.singleton c) t

-- a cons that keeps the chunks from being all of one element
consJoin :: E -> T -> T
consJoin c (Chunk s t) | S.length s < 16 = Chunk (S.cons c s) t
consJoin c t = cons c t

snoc :: T -> E -> T
snoc t c = foldrChunks Chunk (singleton c) t

append :: T -> T -> T
append a b = foldrChunks Chunk b a

concat :: [T] -> T
concat = P.foldr append Empty

concatMap :: (E -> T) -> T -> T
concatMap f = concat . P.map f . unpack

-- Taking them apart

uncons :: T -> Maybe (E, T)
uncons Empty = Nothing
uncons (Chunk c cs) = Just (S.head c, chunk (S.tail c) cs)

unsnoc :: T -> Maybe (T, E)
unsnoc Empty = Nothing
unsnoc t = Just (init t, last t)

head :: T -> E
head (Chunk c _) = S.head c
head Empty = emptyError "head"

last :: T -> E
last Empty = emptyError "last"
last (Chunk c0 cs0) = go c0 cs0
  where go c Empty = S.last c
        go _ (Chunk c cs) = go c cs

tail :: T -> T
tail (Chunk c cs) = chunk (S.tail c) cs
tail Empty = emptyError "tail"

init :: T -> T
init Empty = emptyError "init"
init (Chunk c0 cs0) = go c0 cs0
  where go c Empty = chunk (S.init c) Empty
        go c (Chunk c' cs) = Chunk c (go c' cs)

null :: T -> Bool
null Empty = True
null _ = False

length :: T -> Int64
length = foldlChunks' (\\n c -> n + fromIntegral (S.length c)) 0

-- | compare (length t) n, no further than it takes
compareLength :: T -> Int64 -> Ordering
compareLength Empty n = compare 0 n
compareLength (Chunk c cs) n
  | n < 0 = GT
  | otherwise = compareLength cs (n - fromIntegral (S.length c))

-- Element by element

map :: (E -> E) -> T -> T
map f = foldrChunks (\\c r -> Chunk (S.map f c) r) Empty

reverse :: T -> T
reverse = go Empty
  where go a Empty = a
        go a (Chunk c cs) = go (Chunk (S.reverse c) a) cs

intersperse :: E -> T -> T
intersperse _ Empty = Empty
intersperse e (Chunk c cs) = Chunk (S.intersperse e c) (foldrChunks more Empty cs)
  where more d r = Chunk (S.cons e (S.intersperse e d)) r

intercalate :: T -> [T] -> T
intercalate s = concat . L.intersperse s

transpose :: [T] -> [T]
transpose = P.map pack . L.transpose . P.map unpack

foldl, foldl' :: (a -> E -> a) -> a -> T -> a
foldl f = foldlChunks (S.foldl f)
foldl' f = foldlChunks' (S.foldl' f)

foldl1, foldl1' :: (E -> E -> E) -> T -> E
foldl1 _ Empty = emptyError "foldl1"
foldl1 f (Chunk c cs) = foldl f (S.head c) (chunk (S.tail c) cs)
foldl1' _ Empty = emptyError "foldl1'"
foldl1' f (Chunk c cs) = foldl' f (S.head c) (chunk (S.tail c) cs)

foldr, foldr' :: (E -> a -> a) -> a -> T -> a
foldr f z = foldrChunks (\\c r -> S.foldr f r c) z
foldr' f z t = foldl' (\\k x r -> k $! f x r) id t z

foldr1, foldr1' :: (E -> E -> E) -> T -> E
foldr1 _ Empty = emptyError "foldr1"
foldr1 f (Chunk c0 cs0) = go c0 cs0
  where go c Empty = S.foldr1 f c
        go c (Chunk c' cs) = S.foldr f (go c' cs) c
foldr1' _ Empty = emptyError "foldr1'"
foldr1' f t = foldr' f (last t) (init t)

any, all :: (E -> Bool) -> T -> Bool
any p = foldrChunks (\\c r -> S.any p c || r) False
all p = foldrChunks (\\c r -> S.all p c && r) True

maximum, minimum :: T -> E
maximum Empty = emptyError "maximum"
maximum (Chunk c cs) = foldlChunks' (\\m d -> max m (S.maximum d)) (S.maximum c) cs
minimum Empty = emptyError "minimum"
minimum (Chunk c cs) = foldlChunks' (\\m d -> min m (S.minimum d)) (S.minimum c) cs

scanl :: (E -> E -> E) -> E -> T -> T
scanl f z = pack . P.scanl f z . unpack

scanl1 :: (E -> E -> E) -> T -> T
scanl1 f = pack . P.scanl1 f . unpack

scanr :: (E -> E -> E) -> E -> T -> T
scanr f z = pack . P.scanr f z . unpack

scanr1 :: (E -> E -> E) -> T -> T
scanr1 f = pack . P.scanr1 f . unpack

mapAccumL :: (acc -> E -> (acc, E)) -> acc -> T -> (acc, T)
mapAccumL _ z Empty = (z, Empty)
mapAccumL f z (Chunk c cs) = (z2, Chunk c' cs')
  where (z1, c') = S.mapAccumL f z c
        (z2, cs') = mapAccumL f z1 cs

mapAccumR :: (acc -> E -> (acc, E)) -> acc -> T -> (acc, T)
mapAccumR _ z Empty = (z, Empty)
mapAccumR f z (Chunk c cs) = (z2, Chunk c' cs')
  where (z1, cs') = mapAccumR f z cs
        (z2, c') = S.mapAccumR f z1 c

cycle :: T -> T
cycle Empty = emptyError "cycle"
cycle cs = cs' where cs' = foldrChunks Chunk cs' cs

iterate :: (E -> E) -> E -> T
iterate f = pack . P.iterate f

repeat :: E -> T
repeat c = cs where cs = Chunk (S.pack (P.replicate 4080 c)) cs

unfoldr :: (a -> Maybe (E, a)) -> a -> T
unfoldr f = pack . L.unfoldr f

unfoldrN :: Int64 -> (a -> Maybe (E, a)) -> a -> T
unfoldrN n f = pack . P.take (fromIntegral n) . L.unfoldr f

-- Pieces

take :: Int64 -> T -> T
take n _ | n <= 0 = Empty
take _ Empty = Empty
take n (Chunk c cs)
  | n < len = Chunk (S.take (fromIntegral n) c) Empty
  | otherwise = Chunk c (take (n - len) cs)
  where len = fromIntegral (S.length c)

drop :: Int64 -> T -> T
drop n t | n <= 0 = t
drop _ Empty = Empty
drop n (Chunk c cs)
  | n < len = Chunk (S.drop (fromIntegral n) c) cs
  | otherwise = drop (n - len) cs
  where len = fromIntegral (S.length c)

splitAt :: Int64 -> T -> (T, T)
splitAt n t | n <= 0 = (Empty, t)
splitAt _ Empty = (Empty, Empty)
splitAt n (Chunk c cs)
  | n < len = case S.splitAt (fromIntegral n) c of (a, b) -> (Chunk a Empty, Chunk b cs)
  | otherwise = let (a, b) = splitAt (n - len) cs in (Chunk c a, b)
  where len = fromIntegral (S.length c)

takeEnd, dropEnd :: Int64 -> T -> T
takeEnd n t | n <= 0 = Empty
            | otherwise = drop (length t - n) t
dropEnd n t | n <= 0 = t
            | otherwise = take (length t - n) t

takeWhile, dropWhile :: (E -> Bool) -> T -> T
takeWhile p t = fst (span p t)
dropWhile p Empty = Empty
dropWhile p (Chunk c cs)
  | S.null r = dropWhile p cs
  | otherwise = Chunk r cs
  where r = S.dropWhile p c

span, break :: (E -> Bool) -> T -> (T, T)
span _ Empty = (Empty, Empty)
span p t@(Chunk c cs)
  | S.null b = let (x, y) = span p cs in (Chunk c x, y)
  | S.null a = (Empty, t)
  | otherwise = (Chunk a Empty, Chunk b cs)
  where (a, b) = S.span p c
break p = span (not . p)

takeWhileEnd, dropWhileEnd :: (E -> Bool) -> T -> T
takeWhileEnd p = snd . spanEnd p
dropWhileEnd p = fst . spanEnd p

-- the longest suffix that satisfies the predicate, second
spanEnd :: (E -> Bool) -> T -> (T, T)
spanEnd p t = (fromChunks (P.reverse a), fromChunks b)
  where (a, b) = go (P.reverse (toChunks t)) []
        go [] ys = ([], ys)
        go (c : cs) ys
          | S.null front = go cs (c : ys)
          | otherwise = (front : cs, back : ys)
          where back = S.takeWhileEnd p c
                front = S.dropWhileEnd p c

group :: T -> [T]
group = groupBy (==)

groupBy :: (E -> E -> Bool) -> T -> [T]
groupBy eq t = case uncons t of
  Nothing -> []
  Just (x, xs) -> let (ys, zs) = span (eq x) xs in consJoin x ys : groupBy eq zs

inits, tails :: T -> [T]
inits = NE.toList . initsNE
tails = NE.toList . tailsNE

initsNE, tailsNE :: T -> NonEmpty T
initsNE t = Empty :| go id t
  where go _ Empty = []
        go f (Chunk c cs) = [ f (Chunk s Empty) | s <- P.drop 1 (S.inits c) ]
                            ++ go (f . Chunk c) cs
tailsNE t = case uncons t of
  Nothing -> Empty :| []
  Just (_, r) -> t :| NE.toList (tailsNE r)

isPrefixOf, isSuffixOf, isInfixOf :: T -> T -> Bool
isPrefixOf p t = isJust (stripPrefix p t)
isSuffixOf s t = isJust (stripSuffix s t)
isInfixOf p t = null p || not (null (snd (search (toStrict p) t)))

stripPrefix, stripSuffix :: T -> T -> Maybe T
stripPrefix Empty t = Just t
stripPrefix _ Empty = Nothing
stripPrefix (Chunk x xs) (Chunk y ys)
  | lx <= ly = case S.stripPrefix x y of
      Just r -> stripPrefix xs (chunk r ys)
      Nothing -> Nothing
  | otherwise = case S.stripPrefix y x of
      Just r -> stripPrefix (Chunk r xs) ys
      Nothing -> Nothing
  where lx = S.length x
        ly = S.length y
stripSuffix s t
  | n < 0 = Nothing
  | b == s = Just a
  | otherwise = Nothing
  where n = length t - length s
        (a, b) = splitAt n t

-- what is before the first occurrence of the strict, nonempty needle,
-- and the rest from it on; a chunk at a time, with the end of each that
-- could begin an occurrence kept for the next
search :: S.T -> T -> (T, T)
search p = go
  where
    m = S.length p
    go Empty = (Empty, Empty)
    go (Chunk c cs)
      | not (S.null b) = (chunk a Empty, Chunk b cs)
      | Chunk d ds <- cs =
          let keep = min (m - 1) (S.length c)
              (front, back) = S.splitAt (S.length c - keep) c
              (x, y) = go (Chunk (S.append back d) ds)
          in (chunk front x, y)
      | otherwise = (Chunk c Empty, Empty)
      where (a, b) = S.SEARCH p c

elem, notElem :: E -> T -> Bool
elem x = any (== x)
notElem x = all (/= x)

find :: (E -> Bool) -> T -> Maybe E
find p t = case dropWhile (not . p) t of
  Empty -> Nothing
  Chunk c _ -> Just (S.head c)

filter :: (E -> Bool) -> T -> T
filter p = foldrChunks (\\c r -> chunk (S.filter p c) r) Empty

partition :: (E -> Bool) -> T -> (T, T)
partition p t = (filter p t, filter (not . p) t)

index :: T -> Int64 -> E
index t i = case indexMaybe t i of
  Just x -> x
  Nothing | i < 0 -> moduleError "index" ("negative index: " ++ show i)
          | otherwise -> moduleError "index" ("index too large: " ++ show i)

indexMaybe :: T -> Int64 -> Maybe E
indexMaybe _ i | i < 0 = Nothing
indexMaybe t i = case drop i t of
  Empty -> Nothing
  Chunk c _ -> Just (S.head c)

zip :: T -> T -> [(E, E)]
zip a b = P.zip (unpack a) (unpack b)

copy :: T -> T
copy = foldrChunks (\\c r -> Chunk (S.copy c) r) Empty

emptyError :: String -> a
emptyError fun = moduleError fun "empty KIND"

moduleError :: String -> String -> a
moduleError fun msg = error ("Data.KIND2.Lazy." ++ fun ++ ':' : ' ' : msg)
'''

# the ByteString modules
BYTES = '''
pack :: [E] -> T
pack = go 32
  where go _ [] = Empty
        go n xs = let (a, b) = P.splitAt n xs
                  in Chunk (S.pack a) (go (min (n * 2) smallChunkSize) b)

-- | A cons onto the first chunk, when it is short.
cons' :: E -> T -> T
cons' = consJoin

replicate :: Int64 -> E -> T
replicate n w
  | n <= 0 = Empty
  | n < size = Chunk (S.replicate (fromIntegral n) w) Empty
  | r == 0 = whole
  | otherwise = Chunk (S.replicate (fromIntegral r) w) whole
  where size = fromIntegral smallChunkSize
        c = S.replicate smallChunkSize w
        whole = go q
        (q, r) = quotRem n size
        go 0 = Empty
        go k = Chunk c (go (k - 1))

breakEnd :: (E -> Bool) -> T -> (T, T)
breakEnd p = spanEnd (not . p)

-- | The haystack before the first occurrence, and the rest from it on.
breakSubstring :: T -> T -> (T, T)
breakSubstring p t
  | null p = (Empty, t)
  | otherwise = search (toStrict p) t

split :: E -> T -> [T]
split w = splitWith (== w)

splitWith :: (E -> Bool) -> T -> [T]
splitWith _ Empty = []
splitWith p t0 = go t0
  where go t = case break p t of
          (a, Empty) -> [a]
          (a, b) -> a : go (drop 1 b)

(!?) :: T -> Int64 -> Maybe E
(!?) = indexMaybe

elemIndex, elemIndexEnd :: E -> T -> Maybe Int64
elemIndex w = findIndex (== w)
elemIndexEnd w = findIndexEnd (== w)

elemIndices :: E -> T -> [Int64]
elemIndices w = findIndices (== w)

findIndex, findIndexEnd :: (E -> Bool) -> T -> Maybe Int64
findIndex p t = case findIndices p t of
  [] -> Nothing
  i : _ -> Just i
findIndexEnd p t = case findIndices p t of
  [] -> Nothing
  is -> Just (P.last is)

findIndices :: (E -> Bool) -> T -> [Int64]
findIndices p = go 0
  where go _ Empty = []
        go n (Chunk c cs) = P.map ((+ n) . fromIntegral) (S.findIndices p c)
                            ++ go (n + fromIntegral (S.length c)) cs

count :: E -> T -> Int64
count w = foldlChunks' (\\n c -> n + fromIntegral (S.count w c)) 0

zipWith :: (E -> E -> a) -> T -> T -> [a]
zipWith f a b = P.zipWith f (unpack a) (unpack b)

packZipWith :: (E -> E -> E) -> T -> T -> T
packZipWith f a b = pack (zipWith f a b)

unzip :: [(E, E)] -> (T, T)
unzip ps = (pack (P.map fst ps), pack (P.map snd ps))

sort :: T -> T
sort = fromStrict . S.sort . toStrict

-- Handles and files

putStr :: T -> IO ()
putStr = hPut stdout

getLine :: IO T
getLine = fmap fromStrict S.getLine

getContents :: IO T
getContents = hGetContents stdin

interact :: (T -> T) -> IO ()
interact f = getContents >>= putStr . f

readFile :: FilePath -> IO T
readFile f = openBinaryFile f ReadMode >>= hGetContents

writeFile, appendFile :: FilePath -> T -> IO ()
writeFile f t = withBinaryFile f WriteMode (\\h -> hPut h t)
appendFile f t = withBinaryFile f AppendMode (\\h -> hPut h t)

hPut, hPutStr :: Handle -> T -> IO ()
hPut h = foldrChunks (\\c r -> S.hPut h c >> r) (return ())
hPutStr = hPut

-- | (All are written: a handle here has no non-blocking mode.)
hPutNonBlocking :: Handle -> T -> IO T
hPutNonBlocking h t = hPut h t >> return Empty

hGetLine :: Handle -> IO T
hGetLine h = fmap fromStrict (S.hGetLine h)

hGet, hGetSome, hGetNonBlocking :: Handle -> Int -> IO T
hGet h n
  | n > defaultChunkSize = do
      c <- S.hGet h defaultChunkSize
      if S.length c < defaultChunkSize then return (chunk c Empty)
        else fmap (Chunk c) (hGet h (n - defaultChunkSize))
  | otherwise = fmap fromStrict (S.hGet h n)
hGetSome h n = fmap fromStrict (S.hGetSome h n)
hGetNonBlocking h n = fmap fromStrict (S.hGetNonBlocking h n)
'''

CHAR8 = '''
lines :: T -> [T]
lines Empty = []
lines t = case break (== '\\n') t of
  (a, b) -> a : lines (drop 1 b)

words :: T -> [T]
words t = case dropWhile isSpace t of
  Empty -> []
  t' -> case break isSpace t' of (a, b) -> a : words b

unlines, unwords :: [T] -> T
unlines ts = concat [ snoc t '\\n' | t <- ts ]
unwords = intercalate (singleton ' ')

dropSpace, strip :: T -> T
dropSpace = dropWhile isSpace
strip = dropWhileEnd isSpace . dropSpace

readInt :: T -> Maybe (Int, T)
readInt t = case readInteger t of
  Just (n, r) | n >= toInteger (minBound :: Int) && n <= toInteger (maxBound :: Int)
              -> Just (fromInteger n, r)
  _ -> Nothing

readInteger :: T -> Maybe (Integer, T)
readInteger t = case uncons t of
    Just ('-', r) -> fmap (\\(n, r') -> (negate n, r')) (digits r)
    Just ('+', r) -> digits r
    _ -> digits t
  where digits s = case span isDigit s of
          (Empty, _) -> Nothing
          (ds, r) -> Just (read (unpack ds), r)

putStrLn :: T -> IO ()
putStrLn = hPutStrLn stdout

hPutStrLn :: Handle -> T -> IO ()
hPutStrLn h t = hPut h (snoc t '\\n')
'''

TEXT = '''
pack :: String -> Text
pack [] = Empty
pack s = case P.splitAt defaultChunkSize s of
  (a, b) -> Chunk (S.pack a) (pack b)

unpackCString :: String -> Text
unpackCString = pack

-- as the strict function, on the whole text (its result may depend on
-- all of it)
whole :: (S.Text -> S.Text) -> Text -> Text
whole f = fromStrict . f . toStrict

chunks :: (S.Text -> S.Text) -> Text -> Text
chunks f = foldrChunks (chunk . f) Empty

toCaseFold, toLower, toUpper, toTitle :: Text -> Text
toCaseFold = chunks S.toCaseFold
toLower = chunks S.toLower
toUpper = chunks S.toUpper
toTitle = whole S.toTitle

justifyLeft, justifyRight, center :: Int64 -> Char -> Text -> Text
justifyLeft k c t
  | len >= k = t
  | otherwise = append t (replicateChar (k - len) c)
  where len = length t
justifyRight k c t
  | len >= k = t
  | otherwise = append (replicateChar (k - len) c) t
  where len = length t
center k c t
  | len >= k = t
  | otherwise = append (replicateChar l c) (append t (replicateChar r c))
  where len = length t
        r = d `div` 2
        l = d - r
        d = k - len

replicateChar :: Int64 -> Char -> Text
replicateChar n c = take n (repeat c)

replicate :: Int64 -> Text -> Text
replicate n t
  | null t || n <= 0 = Empty
  | n == 1 = t
  | otherwise = concat (P.replicate (fromIntegral n) t)

dropAround :: (Char -> Bool) -> Text -> Text
dropAround p = dropWhile p . dropWhileEnd p

strip, stripStart, stripEnd :: Text -> Text
strip = dropAround isSpace
stripStart = dropWhile isSpace
stripEnd = dropWhileEnd isSpace

needle :: String -> Text -> S.Text
needle fun Empty = moduleError fun "empty input"
needle _ t = toStrict t

breakOn, breakOnEnd :: Text -> Text -> (Text, Text)
breakOn p = search (needle "breakOn" p)
breakOnEnd p src = (reverse b, reverse a)
  where (a, b) = breakOn (reverse p) (reverse src)

breakOnAll :: Text -> Text -> [(Text, Text)]
breakOnAll p src = go id src
  where
    pat = needle "breakOnAll" p
    n = length p
    go before t = case search pat t of
      (_, Empty) -> []
      (a, b) -> let (hit, r) = splitAt n b
                in (before a, b) : go (before . append a . append hit) r

splitOn :: Text -> Text -> [Text]
splitOn p = go
  where pat = needle "splitOn" p
        n = length p
        go t = case search pat t of
          (a, Empty) -> [a]
          (a, b) -> a : go (drop n b)

replace :: Text -> Text -> Text -> Text
replace p d = intercalate d . splitOn (fromStrict (needle "replace" p))

split :: (Char -> Bool) -> Text -> [Text]
split p t = case break p t of
  (a, Empty) -> [a]
  (a, b) -> a : split p (drop 1 b)

chunksOf :: Int64 -> Text -> [Text]
chunksOf k t
  | k <= 0 = []
  | otherwise = case splitAt k t of
      (Empty, _) -> []
      (a, b) -> a : chunksOf k b

lines :: Text -> [Text]
lines Empty = []
lines t = case break (== '\\n') t of
  (a, b) -> a : lines (drop 1 b)

words :: Text -> [Text]
words t = case dropWhile isSpace t of
  Empty -> []
  t' -> case break isSpace t' of (a, b) -> a : words b

unlines, unwords :: [Text] -> Text
unlines ts = concat [ snoc t '\\n' | t <- ts ]
unwords = intercalate (singleton ' ')

commonPrefixes :: Text -> Text -> Maybe (Text, Text, Text)
commonPrefixes a0 b0 = case go a0 b0 of
    (Empty, _, _) -> Nothing
    r -> Just r
  where
    go a@(Chunk x xs) b@(Chunk y ys) = case S.commonPrefixes x y of
      Nothing -> (Empty, a, b)
      Just (p, x', y')
        | S.null x' || S.null y' ->
            let (q, r, s) = go (chunk x' xs) (chunk y' ys) in (Chunk p q, r, s)
        | otherwise -> (Chunk p Empty, Chunk x' xs, Chunk y' ys)
    go a b = (Empty, a, b)

spanM, spanEndM :: Monad m => (Char -> m Bool) -> Text -> m (Text, Text)
spanM p = go
  where go t = case uncons t of
          Nothing -> return (Empty, Empty)
          Just (c, r) -> do
            ok <- p c
            if ok then go r >>= \\(a, b) -> return (consJoin c a, b)
              else return (Empty, t)
spanEndM p t = spanM p (reverse t) >>= \\(a, b) -> return (reverse b, reverse a)

isAscii :: Text -> Bool
isAscii = all C.isAscii

findIndex :: (Char -> Bool) -> Text -> Maybe Int64
findIndex p = go 0
  where go _ Empty = Nothing
        go n (Chunk c cs) = case S.findIndex p c of
          Just i -> Just (n + fromIntegral i)
          Nothing -> go (n + fromIntegral (S.length c)) cs

count :: Text -> Text -> Int64
count p t = fromIntegral (P.length (splitOn (fromStrict (needle "count" p)) t)) - 1

zipWith :: (Char -> Char -> Char) -> Text -> Text -> Text
zipWith f a b = pack (P.zipWith f (unpack a) (unpack b))
'''

HEADER = '''{-# LANGUAGE PatternGuards #-}
-- %(module)s (%(package)s): generated by tools/gen/lazy-chunked.py; edit
-- that, not this file.
module %(module)s (
%(exports)s
  ) where

import Prelude (Char, Bool(..), Int, Integer, Maybe(..), Ordering(..), String, IO, FilePath,
                Eq(..), Ord(..), Num(..), Monad(..), fromIntegral, toInteger,
                quotRem, div, fst, snd, not, id, otherwise, read, show, error,
                minBound, maxBound, fmap, (&&), (||), (.), ($!), (++))
import qualified Prelude as P
import qualified Data.List as L
import qualified Data.List.NonEmpty as NE
import Data.List.NonEmpty (NonEmpty((:|)))
import Data.Maybe (isJust)
import Data.Int (Int64)
%(imports)s
'''


def names(text):
    """The names a template defines, in order."""
    out = []
    for m in re.finditer(r"(?m)^([a-z(][\w'!?(),\s]*?) ::", text):
        out += [n.strip() for n in m.group(1).split(',')]
    return out


PRIVATE = {'consJoin', 'search', 'emptyError', 'moduleError', 'whole', 'chunks',
           'replicateChar', 'needle'}


def wrap(items):
    lines, line = [], '   '
    for i, n in enumerate(items):
        item = ' ' + n + (',' if i < len(items) - 1 else '')
        if len(line) + len(item) > 78:
            lines.append(line)
            line = '   '
        line += item
    return '\n'.join(lines + [line])


def generate(module, package, ty, elem, body, extra_exports, imports, search, kind, kind2, drop=()):
    core = CORE
    for n in drop:      # an entry of CORE the module does not have
        core = core.replace(n, '')
    text = core.replace('SEARCH', search).replace('KIND2', kind2).replace('KIND', kind) + body
    text = re.sub(r'\bE\b', elem, text)
    text = re.sub(r'\bT\b', ty, text)
    exported = extra_exports + [n for n in names(text) if n not in PRIVATE]
    path = os.path.join(LIB, *module.split('.')) + '.hs'
    with open(path, 'w') as f:
        f.write(HEADER % {'module': module, 'package': package, 'imports': imports,
                          'exports': wrap(exported)} + text)
    print('wrote', os.path.relpath(path, ROOT), len(exported), 'names')


IO_IMPORT = '''import System.IO (Handle, IOMode(..), openBinaryFile, withBinaryFile, stdin, stdout)
import Data.ByteString.Lazy.Internal'''

generate('Data.ByteString.Lazy', 'bytestring', 'ByteString', 'Word8', BYTES,
         ['ByteString', 'LazyByteString', 'fromStrict', 'toStrict', 'foldrChunks',
          'foldlChunks', 'hGetContents'],
         'import Data.Word (Word8)\nimport qualified Data.ByteString as S\n' + IO_IMPORT,
         'breakSubstring', 'ByteString', 'ByteString')
generate('Data.ByteString.Lazy.Char8', 'bytestring', 'ByteString', 'Char', BYTES + CHAR8,
         ['ByteString', 'fromStrict', 'toStrict', 'foldrChunks', 'foldlChunks', 'hGetContents'],
         'import Data.Char (isSpace, isDigit)\nimport qualified Data.ByteString.Char8 as S\n'
         + IO_IMPORT, 'breakSubstring', 'ByteString', 'ByteString')
generate('Data.Text.Lazy', 'text', 'Text', 'Char', TEXT,
         ['Text', 'LazyText', 'fromStrict', 'toStrict', 'foldrChunks', 'foldlChunks'],
         'import Data.Char (isSpace)\nimport qualified Data.Char as C\n'
         'import qualified Data.Text as S\nimport Data.Text.Lazy.Internal hiding (empty)',
         'breakOn', 'input', 'Text')
