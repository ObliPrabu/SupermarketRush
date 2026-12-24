local C = {}
C.ITEM_PAY = 2        -- coins for stocking one item on a shelf
C.CUSTOMER_PAY = 10   -- coins for ringing up one customer
C.Upgrades = {
	Carry = { attr = "CarryLevel", max = 8,  name = "Carry more boxes", cost = function(l) return 100 * l end },
	Earn  = { attr = "EarnLevel",  max = 10, name = "Earn more coins",  cost = function(l) return 150 * l end },
	Speed = { attr = "SpeedLevel", max = 8,  name = "Run faster",       cost = function(l) return 120 * l end },
}
C.Order = { "Carry", "Earn", "Speed" }
function C.carryMax(level) return 2 + level end
function C.mult(level) return 1 + 0.25 * (level - 1) end
function C.speed(level) return 16 + 2 * (level - 1) end
return C
