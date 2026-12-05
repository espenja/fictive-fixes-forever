local _, addonTable = ...

addonTable.BiSGuides = {}

local DETAIL_COLOR = {quest = "ffffcb78", item = "ff8ee4ac", key = "ff90c7ff"}
function addonTable.BiSHighlight(kind, text)
  return "|c" .. DETAIL_COLOR[kind] .. text .. "|r"
end
