-- Data.Char's tests follow the general category (characters that Unicode 14
-- has; expected output from GHC 9.4.7), and Text's idea of a space is Char's.
module Main where

import Data.Char
import qualified Data.Text as T

sample :: String
sample = "aZ5 \t\n\160\170\171\173\178\223\453\456\688\697\768\885\1488\1632\8195\8203\8232\8239"
         ++ "\8364\8482\8544\8560\9398\12288\12295\57344\65535\66560\119808\128512"

main :: IO ()
main = do
  mapM_ (\c -> print (ord c, generalCategory c,
                      [isUpper c, isLower c, isAlpha c, isAlphaNum c, isPrint c, isSpace c],
                      [isPunctuation c, isSymbol c, isSeparator c, isMark c, isNumber c, isControl c]))
        sample
  print (words "a\8195b\160c\8203d", filter isSpace ['\0' .. '\20000'])
  let t = T.pack "\8195 a\12288 b\5760"
  print (T.strip t, T.words t, T.stripStart t, T.stripEnd t)
