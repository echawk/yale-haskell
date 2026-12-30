module	PreludeText (
	reads, shows, read, lex,
	showChar, showString, readParen, showParen,
	readLitChar, showLitChar, lexLitChar ) where

{-#Prelude#-}  -- Indicates definitions of compiler prelude symbols

-- lex, lexLitChar and readLitChar follow the Haskell 98 Report
-- (report/PreludeText.hs and libraries/code/Char.hs; see the notice in
-- PreludeChar.hs).

import PreludeChar(isSpace, isAlpha, isDigit, isAlphaNum, isUpper,
		   isOctDigit, isHexDigit, digitToInt, ord, chr)
import PreludeNumeric(readDec, readOct, readHex, scanBased, spanExponent)
import PreludePrims(primErrorAt, primUnicodeIsSymbol)
import PreludeArray(listArray, (!), assocs)

reads 	        :: (Read a) => ReadS a
reads		=  readsPrec 0

shows 	    	:: (Show a) => a -> ShowS
shows		=  showsPrec 0

read 	    	:: (Read a) => String -> a
read	    	=  readAt ""

-- read in a program, given where (PreludeList's headAt)
readAt 	    	:: (Read a) => String -> String -> a
readAt at s 	=  case [x | (x,t) <- reads s, ("","") <- lex t] of
			[x] -> x
			[]  -> primErrorAt at "Prelude.read: no parse"
			_   -> primErrorAt at "Prelude.read: ambiguous parse"

-- show is a method of Show (PreludeCore).

showChar    	:: Char -> ShowS
showChar    	=  (:)

showString  	:: String -> ShowS
showString  	=  (++)

showParen   	:: Bool -> ShowS -> ShowS
showParen b p 	=  if b then showChar '(' . p . showChar ')' else p

readParen   	:: Bool -> ReadS a -> ReadS a
readParen b g	=  if b then mandatory else optional
		   where optional r  = g r ++ mandatory r
			 mandatory r = [(x,u) | ("(",s) <- lex r,
						(x,t)   <- optional s,
						(")",u) <- lex t    ]

lex		 :: ReadS String
lex ""		 =  [("","")]
lex (c:s)
   | isSpace c	 =  lex (dropWhile isSpace s)
lex ('\'':s)	 =  [('\'':ch++"'", t) | (ch,'\'':t)  <- lexLitChar s,
					 ch /= "'" ]
lex ('"':s)	 =  [('"':str, t)      | (str,t) <- lexString s]
		    where
		    lexString ('"':s) = [("\"",s)]
		    lexString s = [(ch++str, u)
					 | (ch,t)  <- lexStrItem s,
					   (str,u) <- lexString t  ]

		    lexStrItem ('\\':'&':s) =  [("\\&",s)]
		    lexStrItem ('\\':c:s) | isSpace c
					   =  [('\\':c:gap ++ "\\",t) |
					       (gap,'\\':t) <- [span isSpace s]]
		    lexStrItem s	   =  lexLitChar s

lex (c:s) | isSingle c = [([c],s)]
	  | isSym c    = [(c:sym,t)	  | (sym,t) <- [span isSym s]]
	  | isAlpha c || c == '_'
		       = [(c:nam,t)	  | (nam,t) <- [span isIdChar s]]
	  | isDigit c  = [lexNumber (c:s)]
	  | otherwise  = []    -- bad character
	     where
	      isSingle c =  c `elem` ",;()[]{}`"
	      isSym c	 =  c `elem` "!@#$%&*+./<=>?\\^|:-~"
			    || primUnicodeIsSymbol c
	      isIdChar c =  isAlphaNum c || c `elem` "_'"

-- a number's text; as base's, with 0x1f and the like, and an e only where
-- an exponent follows
lexNumber	 :: String -> (String, String)
lexNumber s	 =  case scanBased s of
		      Just (_, t) -> (take (length s - length t) s, t)
		      Nothing ->
			case span isDigit s of
			  (ds, '.':t@(c:_)) | isDigit c ->
			    case span isDigit t of
			      (fs, u) -> case spanExponent u of
					   (e, v) -> (ds ++ '.' : fs ++ e, v)
			  (ds, t) -> case spanExponent t of
				       (e, u) -> (ds ++ e, u)

lexLitChar	    :: ReadS String
lexLitChar ('\\':s) =  map (prefix '\\') (lexEsc s)
	where
	  lexEsc (c:s)	   | c `elem` "abfnrtv\\\"'" = [([c],s)]
	  lexEsc ('^':c:s) | c >= '@' && c <= '_'    = [(['^',c],s)]

	  -- Numeric escapes
	  lexEsc ('o':s)	       = [('o':ds,t) | (ds,t) <- code 8 isOctDigit s]
	  lexEsc ('x':s)	       = [('x':ds,t) | (ds,t) <- code 16 isHexDigit s]
	  lexEsc s@(d:_)   | isDigit d = code 10 isDigit s

	  lexEsc s@(c:_)   | isUpper c = take 1 [(mne,t) | (_,mne) <- charNames,
							   ([],t) <- [match mne s]]
	  lexEsc _		       = []

	  -- digits, of a character there is
	  code b isDig s = [(ds,t) | (ds@(_:_),t) <- [span isDig s], inCode b 0 ds]
	  inCode :: Int -> Int -> String -> Bool
	  inCode b n (d:ds) = let n' = n * b + digitToInt d
			      in n' <= 1114111 && inCode b n' ds
	  inCode _ _ []	    = True
	  prefix c (t,s) = (c:t, s)


lexLitChar (c:s)    =  [([c],s)]
lexLitChar ""	    =  []

charNames		:: [(Char, String)]
charNames		=  ('\DEL', "DEL") : assocs asciiTab

match			:: (Eq a) => [a] -> [a] -> ([a],[a])
match (x:xs) (y:ys) | x == y  =  match xs ys
match xs     ys		      =  (xs,ys)

asciiTab = listArray ('\NUL', ' ')
	   ["NUL", "SOH", "STX", "ETX", "EOT", "ENQ", "ACK", "BEL",
	    "BS",  "HT",  "LF",  "VT",  "FF",  "CR",  "SO",  "SI", 
	    "DLE", "DC1", "DC2", "DC3", "DC4", "NAK", "SYN", "ETB",
	    "CAN", "EM",  "SUB", "ESC", "FS",  "GS",  "RS",  "US", 
	    "SP"] 



readLitChar 		:: ReadS Char
readLitChar ('\\':s)	=  readEsc s
	where
	readEsc ('a':s)	 = [('\a',s)]
	readEsc ('b':s)	 = [('\b',s)]
	readEsc ('f':s)	 = [('\f',s)]
	readEsc ('n':s)	 = [('\n',s)]
	readEsc ('r':s)	 = [('\r',s)]
	readEsc ('t':s)	 = [('\t',s)]
	readEsc ('v':s)	 = [('\v',s)]
	readEsc ('\\':s) = [('\\',s)]
	readEsc ('"':s)	 = [('"',s)]
	readEsc ('\'':s) = [('\'',s)]
	readEsc ('^':c:s) | c >= '@' && c <= '_'
			 = [(chr (ord c - ord '@'), s)]
	readEsc s@(d:_) | isDigit d
			 = [(chr (fromInteger n), t) | (n,t) <- readDec s, n <= 1114111]
	readEsc ('o':s)  = [(chr (fromInteger n), t) | (n,t) <- readOct s, n <= 1114111]
	readEsc ('x':s)	 = [(chr (fromInteger n), t) | (n,t) <- readHex s, n <= 1114111]
	readEsc s@(c:_) | isUpper c
			 = case [(c,s') | (c, mne) <- charNames,
					     ([],s') <- [match mne s]]
			      of (pr:_) -> [pr]
				 []	-> []
	readEsc _	 = []
readLitChar (c:s)	=  [(c,s)]
readLitChar []		=  []

showLitChar 		   :: Char -> ShowS
showLitChar c | c > '\DEL' =  showChar '\\' . protectEsc isDigit (shows (ord c))
showLitChar '\DEL'	   =  showString "\\DEL"
showLitChar '\\'	   =  showString "\\\\"
showLitChar c | c >= ' '   =  showChar c
showLitChar '\a'	   =  showString "\\a"
showLitChar '\b'	   =  showString "\\b"
showLitChar '\f'	   =  showString "\\f"
showLitChar '\n'	   =  showString "\\n"
showLitChar '\r'	   =  showString "\\r"
showLitChar '\t'	   =  showString "\\t"
showLitChar '\v'	   =  showString "\\v"
showLitChar '\SO'	   =  protectEsc (== 'H') (showString "\\SO")
showLitChar c		   =  showString ('\\' : asciiTab!c)

protectEsc p f		   = f . cont
			     where cont s@(c:_) | p c = "\\&" ++ s
				   cont s	      = s

