-- What reads, lex and Numeric's readers take from a text.
import Text.Read
import Numeric
import Data.Ratio
import Data.Int
import Data.Word
import Data.Char
ss = ["1.5e","15e","1.5e+","1.5e-3x","1e3","1E3","1e","1.","1.x",".5","1..2","0x","0xg","0x1F.","0o8","0o17","1_000","12abc","-3","- 3","-  3.5","(-3)","((3))","( - 3 )","-(3)","(3","3)","+3"," 3 ","\n3\t","1e400","1e-400","NaN","Infinity","-Infinity","1.0e+2","00012","0.10","3 % 4","(3 % 4)","(-3) % 4","-3 % 4","1e2.5","1 e2","1.5.2","0e5","1e+","12e5f","", "--3","{-c-}3","3--","3{","'a'","1'","٣","3٣","0X1f","0O7","1e0x","-","-x","-.5","-0","-0.0","256","-129","1.0","2.50"]
rs :: (Read a, Show a) => String -> (String -> [(a, String)]) -> IO ()
rs n f = mapM_ (\s -> putStrLn (n ++ " " ++ show s ++ " " ++ show (f s))) ss
main = do
  rs "Int" (reads :: ReadS Int); rs "Integer" (reads :: ReadS Integer); rs "Double" (reads :: ReadS Double); rs "Rational" (reads :: ReadS Rational); rs "Word8" (reads :: ReadS Word8); rs "Int8" (reads :: ReadS Int8)
  rs "Float" (reads :: ReadS Float)
  rs "lex" lex; rs "readDec" (readDec :: ReadS Int); rs "readHex" (readHex :: ReadS Int); rs "readFloat" (readFloat :: ReadS Double); rs "readSigned" (readSigned readDec :: ReadS Int); rs "readSignedF" (readSigned readFloat :: ReadS Double)
  mapM_ (\s -> print (s, readMaybe s :: Maybe Int, readMaybe s :: Maybe Double)) ss
  mapM_ (\s -> print (s, lex s, reads s :: [(String, String)], reads s :: [(Char, String)])) ["\"a\\nb\" c", "'x'y", "'\\n'", "\"\\SOH\\&1\"", "\"a\\   \\b\"", "\"\\1234\\x41\\o101\"", "\"open", "'ab'", "''", "'\\''", "\"\\\"\"", "a'b c", "_x y", "+++ 1", "a.b", "[1]", ",", ";x", "`f`", "\"\\^A\\DEL\"", "'\\^A'", "\"\\q\"", "≤ 3", "é1 x", "=>x", "\"\\1114112\""]
  print (reads "[1, 2 ,3 ] x" :: [([Int], String)]); print (reads "(1,'a',\"s\")z" :: [((Int, Char, String), String)]); print (reads "[]" :: [([Int], String)], reads "[1,]" :: [([Int], String)], reads "[ ]" :: [([Int],String)], reads "[(1,True),(2,False)]" :: [([(Int, Bool)], String)])
  print (reads "Just 3" :: [(Maybe Int, String)], reads "Just -3" :: [(Maybe Int, String)], reads "Just (-3)" :: [(Maybe Int, String)], reads "(Just (3))x" :: [(Maybe Int, String)], reads "Just3" :: [(Maybe Int, String)], reads "Left 1 " :: [(Either Int Bool, String)], reads "()" :: [((), String)], reads "( ) " :: [((), String)], reads "LT" :: [(Ordering, String)], reads "True'" :: [(Bool, String)])
