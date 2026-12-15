local Progress = {}

-- Stable item keys also represent completed adventures.
function Progress.merge(old, earned)
    local result = {}
    for _, source in {old or {}, earned} do
        for key, value in source do
            if type(key) == "string" and value == true then result[key] = true end
        end
    end
    return result
end

function Progress.open(levels, bag, index)
    return levels[index] ~= nil and (index == 1 or bag[levels[index-1].id] == true)
end

return Progress

