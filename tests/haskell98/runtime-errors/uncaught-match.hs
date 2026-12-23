-- A function without an equation for its argument (YHS-3.7).
data Shape = Circle Double | Square Double | Point

area :: Shape -> Double
area (Circle r) = 3 * r * r
area (Square s) = s * s

main :: IO ()
main = do
  print (area (Square 2))
  print (area Point)
