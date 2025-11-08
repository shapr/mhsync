module Core where

import Data.FingerTree
import Data.Hash.SL2

-- optimal golom ruler of order 28
-- https://en.wikipedia.org/wiki/Golomb_ruler#Known_optimal_Golomb_rulers
ogr_28 :: [Int]
ogr_28 = [0, 3, 15, 41, 66, 95, 97, 106, 142, 152, 220, 221, 225, 242, 295, 330, 338, 354, 382, 388, 402, 415, 486, 504, 523, 546, 553, 585]

-- scale up the optimal golomb ruler to the requested size
scaleOGR :: Int -> [Int]
scaleOGR i = (* scale) <$> ogr_28
  where
    scale = i `div` 585
