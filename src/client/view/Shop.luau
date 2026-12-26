--!nonstrict
-- 창고 안의 움직이는 것: 뽑기 간판, 레버
local Shop = {}
Shop.__index = Shop
function Shop.new(S, parent) return setmetatable({}, Shop) end
function Shop:event(e, S) end
function Shop:render(dt, g) end
function Shop:destroy() end
return Shop
