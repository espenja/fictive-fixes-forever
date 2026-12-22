-- Show snapshots without unpacking their geometry until the user picks one.
local _, addonTable = ...
local H = addonTable.Harvest
local R, UI = H.Routes, H.UI
local window

local function Refresh(frame, message)
  local route = frame.route
  frame.title:SetText("Route history  ·  " .. route.name)
  frame.current:SetText("Current version " .. (route.revision or 1) .. "  ·  " .. R.ProfessionName(route.profession)
    .. (route.updated and date("  ·  %d %b %Y, %H:%M", route.updated) or ""))
  for i, row in ipairs(frame.rows) do
    local version = route.versions and route.versions[i]
    row.version = version
    row:SetShown(version ~= nil)
    if version then
      row.title:SetText("Version " .. version.revision .. date("  ·  %d %b %Y, %H:%M", version.at))
      row.detail:SetText(R.ProfessionName(version.profession) .. "  ·  Before: " .. version.reason)
    end
  end
  frame.status:SetText(message or (frame.rows[1].version and "Restoring saves the current version first."
    or "No earlier versions yet. Save a change to start the history."))
end

local function CreateRow(frame, i)
  local row = CreateFrame("Frame", nil, frame)
  row:SetPoint("TOPLEFT", 10, -76 - (i - 1) * 52)
  row:SetSize(510, 50)
  UI.Section(row, 0, 50)
  row.title = H.Label(row, "GameFontNormal", "TOPLEFT", 18, -9)
  row.detail = H.Label(row, "GameFontHighlightSmall", "TOPLEFT", 18, -28)
  row.detail:SetWidth(290)
  row.detail:SetJustifyH("LEFT")
  row.detail:SetWordWrap(false)
  row.preview = UI.Button(row, "Preview", -108, 82, function()
    local draft, err = R.ReadRevision(row.version)
    if not draft then frame.status:SetText(err); return end
    draft.name = "Version " .. row.version.revision .. "  ·  " .. draft.name
    R.Preview(draft, false, nil, true)
  end, -13)
  row.restore = UI.Button(row, "Restore", -18, 82, function()
    local version = row.version
    local ok, err = R.RestoreRevision(frame.route, version)
    Refresh(frame, ok and ("Restored version " .. version.revision .. " as version " .. frame.route.revision .. ".") or err)
  end, -13, "primary")
  return row
end

function R.CloseRevisions()
  if window then window:Hide() end
end

function R.ShowRevisions(route)
  if not window then
    window = UI.Dialog(530, 382)
    window.title = H.Label(window, "GameFontNormalLarge", "TOPLEFT", 18, -16)
    window.title:SetWidth(414)
    window.title:SetWordWrap(false)
    window.title:SetJustifyH("LEFT")
    UI.Window(window)
    UI.Button(window, "Close", -18, 64, function() window:Hide() end, -12)
    window.current = H.Label(window, "GameFontNormal", "TOPLEFT", 18, -49)
    window.status = H.Label(window, "GameFontHighlightSmall", "TOPLEFT", 18, -350)
    window.rows = {}
    for i = 1, 5 do window.rows[i] = CreateRow(window, i) end
    window:SetScript("OnHide", function(frame)
      frame.route = nil
      for _, row in ipairs(frame.rows) do row.version = nil end
    end)
  end
  window.route = route
  Refresh(window)
  window:Show()
  return window
end
