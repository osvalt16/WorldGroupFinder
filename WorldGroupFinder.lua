-- World Group Finder 1.4: group finder built on the World channel (1.12 client / Lua 5.0)
-- No dependencies. Command: /wgf  (help: /wgf help)

WorldGroupFinder = {}
local GM = WorldGroupFinder
local VERSION = "1.4"

local DEFAULTS = { channel = "world", ttl = 600, angle = 45, minimap = true, mine = false, alert = false, role = "all", net = true, showall = false, autojoin = true }
local DB = nil
local list = {}          -- messages recus, le plus recent en premier
local tab = "LFM"        -- onglet affiche : LFM (groupes qui cherchent) ou LFG (joueurs dispo)
local offset = 0         -- decalage de defilement
local selected = nil     -- nom du joueur selectionne
local ROWS = 7
local DROWS = 12         -- visible rows in the dungeon list
local dunFilter = nil    -- nil = tous, "?" = donjon non precise, sinon nom du donjon
local adMode = "LFM"      -- "create your ad" section: LFM or LFG
local adDun = nil        -- dungeon chosen for the ad (display name)
local adRoles = { tank = 0, heal = 0, dps = 0 }   -- how many of each role (0 = not wanted)
local d2Offset = 0       -- scroll offset of the ad dungeon list
local dOffset = 0        -- scroll offset of the dungeon list
local MAXLIST = 100
local adTime = 0         -- time of the last ad sent
local AD_DELAY = 60
local AUTO_DELAY = 120   -- automatic repeat of the ad (seconds)
local adRepeat = false   -- "repeat every 2 minutes" checkbox (not saved)

local netCount = 0       -- users of the addon seen on the hidden channel
local ui = {}            -- elements d'interface

-- ---------------------------------------------------------------------------
-- Data: dungeons (display name, min level, max level, keywords separated by |)
-- Keywords are lowercase, without accents. Most specific first.
-- ---------------------------------------------------------------------------
local DUN = {
  { "Ragefire Chasm (RFC)", 13, 18, "rfc|ragefire|rage fire|ragefeu" },
  { "Frostmane Hollow", 13, 20, "frostmane hollow|frostmane retreat|frostmane|fmh" },
  { "Wailing Caverns (WC)", 15, 25, "wc|wailing|lamentations" },
  { "The Deadmines (DM/VC)", 18, 23, "vc|deadmines|deadmine|dead mines|mortemines|van cleef|vancleef" },
  { "Shadowfang Keep (SFK)", 22, 30, "sfk|shadowfang|shadow fang|ombrecroc" },
  { "Blackfathom Deeps (BFD)", 24, 32, "bfd|blackfathom|black fathom|fathom|brassenoire" },
  { "The Stockade (Stocks)", 24, 32, "stocks|stock|stockade|stockades|prison" },
  { "Dragonmaw Retreat", 25, 34, "dragonmaw retreat|dragonmaw|dragaonmaw|dragon maw|dmr" },
  { "Gnomeregan (Gnomer)", 29, 38, "gnomer|gnomeregan|gnomeragan|gnomeregon" },
  { "Razorfen Kraul (RFK)", 30, 40, "rfk|rk|kraul|krall|kraal|razorfen kraul|razorfen krall" },
  { "Crescent Grove", 32, 38, "crescent grove|crescent|cresent grove|cresent|cg" },
  { "Scarlet Monastery - Graveyard", 26, 36, "gy|smgy|graveyard|cimetiere" },
  { "Scarlet Monastery - Library", 29, 39, "lib|smlib|library|bibliotheque" },
  { "Scarlet Monastery - Armory", 32, 42, "arm|smarm|armory|armurerie" },
  { "Scarlet Monastery - Cathedral", 35, 45, "cath|smcath|cathedral|cathedrale" },
  { "Stormwrought Ruins", 35, 41, "stormwrought ruins|stormwrought castle|stormwrought|storm wrought|swr|swc" },
  { "Scarlet Monastery (SM)", 28, 45, "sm|scarlet|scarlet monastery|scarlet monestary|scarlet monastry|monastere ecarlate|monastere" },
  { "Razorfen Downs (RFD)", 37, 46, "rfd|razorfen downs|razorfen down|souilles" },
  { "Uldaman (Uld)", 41, 51, "uld|ulda|uldaman" },
  { "Gilneas City", 43, 49, "gilneas city|gilneas|gc" },
  { "Zul'Farrak (ZF)", 44, 54, "zf|zul farrak|zulfarrak|zul farak|zulfarak" },
  { "Maraudon (Mara)", 46, 55, "mara|maraudon|maradon|mauradon|mara princess|princess run" },
  { "Sunken Temple (ST)", 50, 60, "st|sunken|sunken temple|atal hakkar|atalhakkar|temple englouti" },
  { "Hateforge Quarry", 50, 60, "hateforge quarry|hateforge|hfq" },
  { "Blackrock Depths (BRD)", 52, 60, "brd|blackrock depths|blackrock depth|profondeurs de blackrock" },
  { "Lower Blackrock Spire (LBRS)", 55, 60, "lbrs|lrbs|lower blackrock|lower brs|lower spire|bas du pic" },
  { "Upper Blackrock Spire (UBRS)", 58, 60, "ubrs|urbs|upper blackrock|upper brs|upper spire|haut du pic|rend|jed" },
  { "Stratholme (Strat)", 58, 60, "strat|strats|stratholme|stratholm|strath|ud|baron" },
  { "Scholomance (Scholo)", 58, 60, "scholo|scholomance|scholomence|schol|sholo|scolo" },
  { "Dire Maul (DME/DMW/DMN)", 58, 60, "dme|dmw|dmn|dmt|dm e|dm w|dm n|dm east|dm west|dm north|dire maul|diremaul|dire|hache tripes|hachetripes|tribut|tribute|trib|gordok" },
  { "Onyxia's Lair (Ony)", 60, 60, "ony|onyxia|onyxie" },
  { "Molten Core (MC)", 60, 60, "mc|molten core|molten|coeur du magma|ragnaros" },
  { "Blackwing Lair (BWL)", 60, 60, "bwl|blackwing|blackwing lair|aile noire|nefarian" },
  { "Zul'Gurub (ZG)", 60, 60, "zg|zul gurub|zulgurub|gurub|hakkar" },
  { "Ruins of Ahn'Qiraj (AQ20)", 60, 60, "aq20|aq 20|ruins of ahn qiraj|ruins ahn qiraj|ruins of aq|ruines ahn qiraj|ruines d ahn qiraj|ruines aq|rajaxx|ossirian" },
  { "Temple of Ahn'Qiraj (AQ40)", 60, 60, "aq40|aq 40|temple ahn qiraj|temple of ahn qiraj|temple d ahn qiraj|temple of aq|ahn qiraj|anh qiraj|ahnqiraj|cthun|c thun" },
  { "Naxxramas (Naxx)", 60, 60, "naxx|naxxramas|naxramas" },
  { "Karazhan Crypt (Kara Crypt)", 58, 60, "karazhan crypt|karazhan crypts|kara crypt|kara crypts|karacrypt|crypt" },
  { "Black Morass", 60, 60, "black morass|the black morass|blackmorass|morass|bm morass|bm" },
  { "Stormwind Vault", 60, 60, "stormwind vault|stormwind vaults|sw vault|swv|vault" },
  { "Lower Karazhan Halls (Kara10)", 60, 60, "lower karazhan halls|lower karazhan|lower kara|lkh|kara10|kara 10|k10|k 10|lower halls" },
  { "Tower of Karazhan (Kara40)", 60, 60, "tower of karazhan|upper karazhan|upper kara|kara40|kara 40|k40|k 40|ukh" },
  { "Emerald Sanctum (ES)", 60, 60, "emerald sanctum|emerald|es40" },
  { "Timbermaw Hold (TMH)", 60, 60, "timbermaw hold|timbermaw|tmh" },
  { "Karazhan (Kara)", 60, 60, "karazhan|kara" },
  { "The Terrible Krampus (event boss)", nil, nil, "terrible krampus|krampus" },
  { "DM (Deadmines or Dire Maul)", nil, nil, "dm" },
}

-- dungeon list sorted by ascending level (for the dropdowns); entries without level go last
local DUNS = {}
do
  local idx = {}
  for i = 1, table.getn(DUN) do
    table.insert(DUNS, DUN[i])
    idx[DUN[i]] = i
  end
  table.sort(DUNS, function(a, b)
    local am, bm = a[2] or 999, b[2] or 999
    if am ~= bm then return am < bm end
    local ax, bx = a[3] or 999, b[3] or 999
    if ax ~= bx then return ax < bx end
    return idx[a] < idx[b]
  end)
end

local R_TANK = "tank|tanks|tanky|mt|off tank|offtank|tanque"
local R_HEAL = "heal|heals|healer|healers|soigneur|soigneurs|soin|soins"
local R_DPS = "dps|dd|dmg|degats|damage"

local K_LFM = "lfm|lf1m|lf2m|lf3m|lf4m|lf5m|lfxm|need|needs|needed|besoin|recrute|recrutons|hosting|hosts"
local K_LFG = "lfg|lfgroup|lf group|lf party|lf run|lf dungeon|lf instance|cherche groupe|recherche groupe|cherche un groupe|cherche une party|cherche party|cherche donjon|cherche instance|recherche party"
local K_WEAK = "lf|cherche|recherche|rech"
local K_HINT = "go|run|inv|pm|msg|w|whisper|fast|speed|up|now"
local K_SELL = "wts|wtb|sell|selling|buy|buying|boost|price|gold|vente|vends|achete"
local K_GUILD = "guild|guilde|gdr|guildes"

local ACC = {
  { "\195\169", "e" }, { "\195\168", "e" }, { "\195\170", "e" }, { "\195\171", "e" },
  { "\195\160", "a" }, { "\195\162", "a" }, { "\195\174", "i" }, { "\195\175", "i" },
  { "\195\180", "o" }, { "\195\187", "u" }, { "\195\185", "u" }, { "\195\167", "c" },
  { "\195\137", "e" }, { "\195\136", "e" }, { "\195\128", "a" }, { "\195\142", "i" },
  { "\195\148", "o" }, { "\195\135", "c" },
}

-- ---------------------------------------------------------------------------
-- Message parsing
-- ---------------------------------------------------------------------------
local function Norm(msg)
  local l = string.lower(msg)
  for i = 1, table.getn(ACC) do
    l = string.gsub(l, ACC[i][1], ACC[i][2])
  end
  l = string.gsub(l, "[^%w]", " ")
  l = string.gsub(l, " +", " ")
  return " " .. l .. " "
end

local function Has(t, keys)
  for k in string.gfind(keys, "[^|]+") do
    if string.find(t, " " .. k .. " ", 1, true) then
      return k
    end
  end
  return nil
end


-- Class / spec shorthand used by players looking for a group (LFG). { label, role, keywords }
-- role = "tank" | "heal" | "dps" | nil (ambiguous class name alone). Most specific first.
local CLS = {
  { "Prot Warrior", "tank", "prot warrior|prot warr|prot war|protwar|warrior tank|warr tank|war tank|fury prot" },
  { "Prot Paladin", "tank", "prot paladin|prot pala|prot pally|prot pal|protadin|paladin tank|pala tank|pally tank|pal tank" },
  { "Holy Paladin", "heal", "holy paladin|holy pala|holy pally|holy pal|holypala|paladin heal|paladin healer|pala heal|pala healer|pally heal|pally healer|pal heal" },
  { "Ret Paladin", "dps", "ret paladin|ret pala|ret pally|ret pal|retadin|retri|retribution|paladin dps|pala dps|pally dps|ret" },
  { "Shaman Tank", "tank", "shaman tank|sham tank|shammy tank|enh tank" },
  { "Resto Shaman", "heal", "resto shaman|resto sham|resto shammy|rsham|shaman heal|shaman healer|sham heal|sham healer|shammy heal" },
  { "Ele Shaman", "dps", "ele shaman|ele sham|elemental shaman|elemental|ele|enhancement|enhance|enh shaman|enh sham|enh|shaman dps|sham dps" },
  { "Disc Priest", "heal", "disc priest|discipline priest|discipline|disc|holy priest|holy pri|hpriest|priest heal|priest healer|pri heal" },
  { "Shadow Priest", "dps", "shadow priest|shadow|spriest|sp priest|priest dps|pri dps" },
  { "Resto Druid", "heal", "resto druid|restoration druid|restoration|resto|rdruid|druid heal|druid healer" },
  { "Bear Druid", "tank", "bear druid|feral tank|bear tank|druid tank|bear" },
  { "Balance Druid", "dps", "balance druid|balance|boomkin|boomy|boomie|moonkin|feral dps|cat dps|druid dps" },
  { "Feral Druid", nil, "feral druid|feral" },
  { "Holy", "heal", "holy" },
  { "Arms/Fury Warrior", "dps", "arms warrior|fury warrior|arms|fury|warrior dps|warr dps|war dps|dps warrior|dps warr" },
  { "BM/MM/SV Hunter", "dps", "beast mastery|marksmanship|marksman|survival hunter|bm hunter|mm hunter|sv hunter|bm|mm|hunter|hunt" },
  { "Rogue", "dps", "rogue|assassination|subtlety|combat rogue|sub rogue|rogues" },
  { "Mage", "dps", "mage|arcane mage|fire mage|frost mage|arcane|aoe mage" },
  { "Warlock", "dps", "warlock|affliction|aff lock|destruction|destro|demo lock|demonology|lock" },
  { "Warrior", nil, "warrior|warr" },
  { "Paladin", nil, "paladin|pally|pala" },
  { "Priest", nil, "priest" },
  { "Druid", nil, "druid" },
  { "Shaman", nil, "shaman|shammy" },
}

local function DetectClass(t)
  for i = 1, table.getn(CLS) do
    if Has(t, CLS[i][3]) then return CLS[i] end
  end
  return nil
end

-- true when a class/spec name appears before "lf": "resto shaman lf ubrs" (a player advertising himself)
local function ClassBeforeLF(t)
  local h = " " .. t .. " "
  local q = string.find(h, " lf ", 1, true)
  if not q then return false end
  for i = 1, table.getn(CLS) do
    for k in string.gfind(CLS[i][3], "[^|]+") do
      local p = string.find(h, " " .. k .. " ", 1, true)
      if p and p < q then return true end
    end
  end
  return false
end

function GM.Parse(msg)
  if not msg or msg == "" then return nil end
  local t = Norm(msg)
  -- same text with letters and digits separated: "1tank/2healer" -> "1 tank 2 healer", "bwl25" -> "bwl 25"
  local t2 = string.gsub(string.gsub(t, "(%a)(%d)", "%1 %2"), "(%d)(%a)", "%1 %2")

  local dun = nil
  for pass = 1, 2 do
    local tt = (pass == 1) and t or t2
    for i = 1, table.getn(DUN) do
      if Has(tt, DUN[i][4]) then
        dun = DUN[i]
        break
      end
    end
    if dun then break end
  end

  local roles = {}
  local any = false
  if Has(t, R_TANK) or Has(t2, R_TANK) then roles.tank = true; any = true end
  if Has(t, R_HEAL) or Has(t2, R_HEAL) then roles.heal = true; any = true end
  if Has(t, R_DPS) or Has(t2, R_DPS) then roles.dps = true; any = true end

  if Has(t, K_GUILD) and not dun then return nil end

  local kind = nil
  local both = false
  if Has(t, K_LFM) then
    kind = "LFM"
  elseif Has(t, K_LFG) then
    kind = "LFG"
  elseif Has(t, K_WEAK) then
    if any then
      kind = "LFM"
    elseif dun then
      if ClassBeforeLF(t) then
        kind = "LFG"
      else
        kind = "LFM"
        both = true
      end
    end
  end
  if not kind and dun and not any and not Has(t, K_SELL) then
    if Has(t, K_HINT) or string.find(msg, "%d%s*/%s*5") then
      kind = "LFM"
      both = true
    end
  end
  if not kind then return nil end

  local cls = nil
  if kind == "LFG" then
    -- a player advertising himself: class (+ spec) tells us the role
    local c = DetectClass(t)
    if c then
      cls = c[1]
      if c[2] then roles[c[2]] = true; any = true end
    end
  end

  if not any then
    if kind == "LFG" and cls then
      -- class only (ambiguous): shown, role unknown
    elseif kind == "LFG" and dun then
      -- "LFG <dungeon>" with no class: shown, role unknown
    elseif kind == "LFM" and both and dun and string.find(t, "^%s*lf%s") then
      -- "LF <dungeon> ..." at the start of the message, no role: a group search for every role
    elseif kind == "LFM" and not both and dun and (Has(t, "lfm|lf1m|lf2m|lf3m|lf4m|lf5m|lfxm|hosting|hosts") or DetectClass(t)) then
      -- "LFM <dungeon>" with no role = looking for every role (or only classes named: "need priests")
    else
      return nil
    end
  end

  return {
    kind = kind,
    dungeon = dun and dun[1] or nil,
    min = dun and dun[2] or nil,
    max = dun and dun[3] or nil,
    roles = roles,
    anyRole = any,
    cls = cls,
    both = both,
  }
end

-- ---------------------------------------------------------------------------
-- Utilities
-- ---------------------------------------------------------------------------
local function Print(text)
  if DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage("|cfff0c24aWorld Group Finder|r " .. text)
  end
end

local function Age(sec)
  if sec < 60 then
    return math.floor(sec) .. " s"
  end
  return math.floor(sec / 60) .. " min"
end

local function Cut(msg, n)
  if string.len(msg) <= n then return msg end
  local c = string.sub(msg, 1, n)
  c = string.gsub(c, "[\194-\244][\128-\191]*$", "")
  return c .. "..."
end

local function MatchesLevel(e)
  local lvl = UnitLevel("player") or 1
  if e.dungeon == nil then return false end   -- dungeon not specified: cannot judge
  if e.min == nil then return true end        -- donjon sans niveau connu : on le garde
  return lvl >= e.min - 1 and lvl <= e.max
end

local ROLE_LABEL = { tank = "Tank", heal = "Heal", dps = "DPS" }
local ROLE_COLOR = { tank = "|cff6fb1ff", heal = "|cff62dc7a", dps = "|cffff8a73" }

local function RolesText(e)
  local s = ""
  local order = { "tank", "heal", "dps" }
  for i = 1, 3 do
    local r = order[i]
    if e.roles[r] then
      if s ~= "" then s = s .. " " end
      s = s .. ROLE_COLOR[r] .. ROLE_LABEL[r] .. "|r"
    end
  end
  if s == "" then
    if e.kind == "LFM" then s = ROLE_COLOR.tank .. "Tank|r " .. ROLE_COLOR.heal .. "Heal|r " .. ROLE_COLOR.dps .. "DPS|r" else s = "|cff888888-|r" end
  end
  return s
end

local function InTab(e, k)
  return e.kind == k or e.both
end

local function PassBase(e)
  local okRole = (DB.role == "all") or e.roles[DB.role] or (not e.anyRole)
  local okLvl = (not DB.mine) or MatchesLevel(e)
  return okRole and okLvl and (e.dungeon ~= nil or DB.showall)   -- ads without a recognised dungeon are hidden unless /wgf all on
end

local function DunOk(e)
  if dunFilter == nil then return true end
  if dunFilter == "?" then return e.dungeon == nil end
  return e.dungeon == dunFilter
end

local function Visible()
  local out = {}
  for i = 1, table.getn(list) do
    local e = list[i]
    if InTab(e, tab) and PassBase(e) and DunOk(e) then
      table.insert(out, e)
    end
  end
  -- order: dungeon level ascending (unknown level last), then dungeon, then newest first
  table.sort(out, function(a, b)
    local am, bm = a.min or 999, b.min or 999
    if am ~= bm then return am < bm end
    local ax, bx = a.max or 999, b.max or 999
    if ax ~= bx then return ax < bx end
    local ad, bd = a.dungeon or "", b.dungeon or ""
    if ad ~= bd then return ad < bd end
    if a.t ~= b.t then return a.t > b.t end
    return (a.name or "") < (b.name or "")
  end)
  return out
end

-- Dropdown list: dungeons with ads first (most requested on top), then the others
local function DunItems()
  local counts = {}
  local total, none = 0, 0
  for i = 1, table.getn(list) do
    local e = list[i]
    if InTab(e, tab) and PassBase(e) then
      total = total + 1
      if e.dungeon then
        counts[e.dungeon] = (counts[e.dungeon] or 0) + 1
      else
        none = none + 1
      end
    end
  end
  local items = {}
  table.insert(items, { label = "All dungeons", count = total, value = nil })
  local with, without = {}, {}
  for i = 1, table.getn(DUNS) do
    local c = counts[DUNS[i][1]] or 0
    local it = { label = DUNS[i][1], count = c, value = DUNS[i][1], min = DUNS[i][2], max = DUNS[i][3], ord = i }
    if c > 0 then table.insert(with, it) else table.insert(without, it) end
  end
  table.sort(with, function(a, b)
    if a.count ~= b.count then return a.count > b.count end
    return a.ord < b.ord
  end)
  for i = 1, table.getn(with) do table.insert(items, with[i]) end
  for i = 1, table.getn(without) do table.insert(items, without[i]) end
  return items, total
end

local function FilterLabel()
  if dunFilter == nil then return "All dungeons" end
  if dunFilter == "?" then return "Dungeon not specified" end
  return dunFilter
end

-- short name for ads : "The Deadmines (DM/VC)" -> "DM"
local function ShortName(name)
  if string.find(name, "^Dire Maul") then return "DM" end
  local s, e, inner = string.find(name, "%(([^%)]+)%)")
  if inner then
    local ab = nil
    for tok in string.gfind(inner, "[^/]+") do ab = ab or tok end   -- first alternative: "DM/VC" -> "DM"
    if ab and string.find(ab, "^%u[%w']*$") then return ab end
  end
  local base = string.gsub(name, " %(.*$", "")
  return base
end

local function Count(kind)
  local n = 0
  for i = 1, table.getn(list) do
    if InTab(list[i], kind) then n = n + 1 end
  end
  return n
end

local function Purge()
  local now = GetTime()
  local i = table.getn(list)
  while i >= 1 do
    if now - list[i].t > DB.ttl then
      table.remove(list, i)
    end
    i = i - 1
  end
end

-- ---------------------------------------------------------------------------
-- Interface: refresh
-- ---------------------------------------------------------------------------
local GOLD = { 0.95, 0.76, 0.29 }

local function Fill(f, layer, r, g, b, a)
  local t = f:CreateTexture(nil, layer)
  t:SetAllPoints(f)
  t:SetTexture(r, g, b, a)
  return t
end

local function Line(f, layer, r, g, b, a, p1, p2, w, h)
  local t = f:CreateTexture(nil, layer)
  t:SetPoint(p1, f, p1, 0, 0)
  t:SetPoint(p2, f, p2, 0, 0)
  if w then t:SetWidth(w) end
  if h then t:SetHeight(h) end
  t:SetTexture(r, g, b, a)
  return t
end

local function Border(f, r, g, b, a)
  local e = {}
  e[1] = Line(f, "BORDER", r, g, b, a, "TOPLEFT", "TOPRIGHT", nil, 1)
  e[2] = Line(f, "BORDER", r, g, b, a, "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
  e[3] = Line(f, "BORDER", r, g, b, a, "TOPLEFT", "BOTTOMLEFT", 1, nil)
  e[4] = Line(f, "BORDER", r, g, b, a, "TOPRIGHT", "BOTTOMRIGHT", 1, nil)
  return e
end

local function SetBorder(e, r, g, b, a)
  for i = 1, 4 do e[i]:SetTexture(r, g, b, a) end
end

local function Restyle(b)
  local bg, bd, tx
  if b.dis then
    bg = { 0.08, 0.08, 0.09 }; bd = { 0.15, 0.15, 0.17 }; tx = { 0.4, 0.4, 0.42 }
  elseif b.on then
    bg = { 0.22, 0.17, 0.07 }; bd = GOLD; tx = { 1, 0.85, 0.4 }
  elseif b.gold then
    if b.hover then bg = { 0.15, 0.34, 0.21 } else bg = { 0.1, 0.24, 0.15 } end
    bd = { 0.3, 0.72, 0.42 }; tx = { 0.78, 1, 0.82 }
  else
    if b.hover then
      bg = { 0.2, 0.2, 0.23 }; bd = { 0.5, 0.43, 0.26 }
    else
      bg = { 0.12, 0.12, 0.14 }; bd = { 0.27, 0.27, 0.31 }
    end
    tx = { 0.9, 0.9, 0.9 }
  end
  if b.tint and not b.dis then tx = b.tint end   -- role buttons keep their role colour
  b.bg:SetTexture(bg[1], bg[2], bg[3], 1)
  SetBorder(b.edges, bd[1], bd[2], bd[3], 1)
  b.label:SetTextColor(tx[1], tx[2], tx[3])
end

local function Btn(parent, w, h, text, x, y, gold)
  local b = CreateFrame("Button", nil, parent)
  b:SetWidth(w)
  b:SetHeight(h)
  b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  b.bg = Fill(b, "BACKGROUND", 0.12, 0.12, 0.14, 1)
  b.edges = Border(b, 0.27, 0.27, 0.31, 1)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  b.label:SetText(text)
  b.caption = text
  b.gold = gold
  b:SetScript("OnEnter", function() this.hover = true; Restyle(this) end)
  b:SetScript("OnLeave", function() this.hover = nil; Restyle(this) end)
  Restyle(b)
  return b
end

local function BtnText(b, t)
  b.caption = t
  b.label:SetText(t)
end

local function BtnEnable(b, on)
  b.dis = not on
  if on then b:Enable() else b:Disable() end
  Restyle(b)
end

local function SetActive(button, on)
  button.on = on
  Restyle(button)
end

local function UpdateBadge()
  if not ui.badge then return end
  local n = table.getn(list)
  if n > 0 then
    ui.badge:SetText(n)
  else
    ui.badge:SetText("")
  end
end

-- scrollbar thumb of a dropdown list: sb = { track = frame, thumb = texture }
local function SetThumb(sb, off, n)
  if not sb then return end
  local th = 22 * DROWS
  if n <= DROWS then
    sb.thumb:Hide()
    return
  end
  local h = math.floor(th * DROWS / n)
  if h < 16 then h = 16 end
  local y = math.floor((th - h) * off / (n - DROWS))
  sb.thumb:ClearAllPoints()
  sb.thumb:SetPoint("TOP", sb.track, "TOP", 0, -y)
  sb.thumb:SetHeight(h)
  sb.thumb:Show()
end

local function UpdateDropdown()
  if not ui.dd then return end
  local items = DunItems()
  local n = table.getn(items)
  local maxO = n - DROWS
  if maxO < 0 then maxO = 0 end
  if dOffset > maxO then dOffset = maxO end
  if dOffset < 0 then dOffset = 0 end
  for i = 1, DROWS do
    local row = ui.ddRows[i]
    local it = items[dOffset + i]
    if it then
      row.item = it
      row.name:SetText(it.label)
      if it.count == 0 then row.name:SetTextColor(0.5, 0.5, 0.5) else row.name:SetTextColor(1, 1, 1) end
      if it.min then
        if it.min == it.max then row.lvl:SetText("" .. it.min) else row.lvl:SetText(it.min .. "-" .. it.max) end
      else
        row.lvl:SetText("")
      end
      if it.count > 0 then row.cnt:SetText("x" .. it.count) else row.cnt:SetText("") end
      if dunFilter == it.value then row.sel:Show() else row.sel:Hide() end
      row:Show()
    else
      row.item = nil
      row:Hide()
    end
  end
  ui.ddN = n
  SetThumb(ui.ddSB, dOffset, n)
end

local function TopDungeons(n)
  local counts, names = {}, {}
  for i = 1, table.getn(list) do
    local e = list[i]
    if InTab(e, "LFM") and e.dungeon then
      if not counts[e.dungeon] then
        counts[e.dungeon] = 0
        table.insert(names, e.dungeon)
      end
      counts[e.dungeon] = counts[e.dungeon] + 1
    end
  end
  table.sort(names, function(a, b)
    if counts[a] ~= counts[b] then return counts[a] > counts[b] end
    return a < b
  end)
  local out = {}
  for i = 1, math.min(n, table.getn(names)) do
    table.insert(out, { names[i], counts[names[i]] })
  end
  return out
end

local function Update()
  if not ui.frame then return end
  UpdateBadge()
  if not ui.frame:IsShown() then return end

  local vis = Visible()
  local total = table.getn(vis)
  local maxOffset = total - ROWS
  if maxOffset < 0 then maxOffset = 0 end
  if offset > maxOffset then offset = maxOffset end
  if offset < 0 then offset = 0 end

  BtnText(ui.tabLfm, "Groups looking for players (" .. Count("LFM") .. ")")
  BtnText(ui.tabLfg, "Players looking for a group (" .. Count("LFG") .. ")")
  SetActive(ui.tabLfm, tab == "LFM")
  SetActive(ui.tabLfg, tab == "LFG")

  local rk = { "all", "tank", "heal", "dps" }
  for i = 1, 4 do
    SetActive(ui.roleBtn[i], DB.role == rk[i])
  end
  BtnText(ui.mine, "My level: " .. (UnitLevel("player") or 1) .. (DB.mine and "  (on)" or ""))
  SetActive(ui.mine, DB.mine)
  BtnText(ui.dunBtn, "Dungeon: " .. FilterLabel())
  if ui.dd:IsShown() then UpdateDropdown() end
  if ui.users then
    if DB.net and netCount > 0 then
      ui.users:SetText("" .. netCount)
      local w = ui.users:GetStringWidth()
      if type(w) ~= "number" then w = 8 end
      ui.dot:ClearAllPoints()
      ui.dot:SetPoint("RIGHT", ui.users, "RIGHT", -(w + 8), 0)
      ui.glow:ClearAllPoints()
      ui.glow:SetPoint("CENTER", ui.dot, "CENTER", 0, 0)
      ui.dot:Show()
      ui.glow:Show()
    else
      ui.users:SetText("")
      ui.dot:Hide()
      ui.glow:Hide()
    end
  end
  ui.sub:SetText("Channel: " .. (DB.channel == "" and "all" or DB.channel) .. "  -  messages from the last " .. math.floor(DB.ttl / 60) .. " minutes")

  local now = GetTime()
  local selEntry = nil
  for i = 1, ROWS do
    local row = ui.rows[i]
    local e = vis[offset + i]
    if e then
      row.entry = e
      row.tag:SetText(e.both and "LF" or e.kind)
      if e.both then
        row.tag:SetTextColor(0.8, 0.8, 0.8); row.strip:SetTexture(0.6, 0.6, 0.6, 1)
      elseif e.kind == "LFM" then
        row.tag:SetTextColor(0.55, 0.75, 1); row.strip:SetTexture(0.4, 0.62, 1, 1)
      else
        row.tag:SetTextColor(1, 0.84, 0.48); row.strip:SetTexture(0.95, 0.76, 0.29, 1)
      end
      row.title:SetText(e.cls and ((e.dungeon or "?") .. "  |cffaaaaaa(" .. e.cls .. ")|r") or (e.dungeon or "Dungeon not specified"))
      if e.min then
        if e.min == e.max then row.lvl:SetText("" .. e.min) else row.lvl:SetText(e.min .. "-" .. e.max) end
        local pl = UnitLevel("player") or 1
        if pl >= e.min - 1 and pl <= e.max then
          row.lvl:SetTextColor(0.45, 0.9, 0.5)
        else
          row.lvl:SetTextColor(0.75, 0.68, 0.45)
        end
      else
        row.lvl:SetText("?")
        row.lvl:SetTextColor(0.5, 0.5, 0.55)
      end
      row.msg:SetText(Cut(e.msg, 58))
      row.roles:SetText(RolesText(e))
      row.who:SetText(e.name)
      row.age:SetText(Age(now - e.t))
      if selected == e.name then
        row.sel:Show()
        selEntry = e
      else
        row.sel:Hide()
      end
      row:Show()
    else
      row.entry = nil
      row:Hide()
    end
  end

  if total == 0 then
    ui.empty:Show()
  else
    ui.empty:Hide()
  end
  if ui.sbMain then
    -- scrollbar thumb of the message list (always visible; dim when there is nothing to scroll)
    ui.listN = total
    local th = ui.sbMain.thumb
    local h, y = 250, 0
    if total > ROWS then
      h = math.floor(250 * ROWS / total)
      if h < 20 then h = 20 end
      y = math.floor((250 - h) * offset / (total - ROWS))
      th:SetTexture(0.9, 0.72, 0.25, 1)
    else
      th:SetTexture(0.28, 0.28, 0.32, 1)
    end
    th:ClearAllPoints()
    th:SetPoint("TOP", ui.sbMain.track, "TOP", 0, -y)
    th:SetHeight(h)
  end
  if total > ROWS then
    ui.page:SetText((offset + 1) .. "-" .. math.min(offset + ROWS, total) .. " of " .. total .. "   (mouse wheel or drag the bar on the right to scroll)")
  else
    ui.page:SetText(total .. " message(s)")
  end

  if selEntry then
    ui.info:SetText(selEntry.name .. " - " .. (selEntry.dungeon or "dungeon not specified"))
    BtnEnable(ui.btnWhisper, true)
    BtnEnable(ui.btnInvite, true)
  else
    ui.info:SetText("Click a row (right-click: invite)")
    BtnEnable(ui.btnWhisper, false)
    BtnEnable(ui.btnInvite, false)
  end

  local left = AD_DELAY - (now - adTime)
  if adRepeat then
    local nxt = AUTO_DELAY - (now - adTime)
    if nxt < 0 then nxt = 0 end
    ui.adInfo:SetText("Next auto-repost in " .. math.floor(nxt) .. " s")
  elseif left > 0 then
    ui.adInfo:SetText("Cooldown: " .. math.floor(left) .. " s")
  else
    ui.adInfo:SetText("")
  end
end

-- ---------------------------------------------------------------------------
-- Actions
-- ---------------------------------------------------------------------------
local function Whisper(name)
  if not name then return end
  if ChatFrame_OpenChat then
    ChatFrame_OpenChat("/w " .. name .. " ")
  end
end

local function Invite(name)
  if not name then return end
  InviteByName(name)
  Print("Invite sent to " .. name)
end

local function FindChannelId()
  if DB.channel == "" then return nil end
  for i = 1, 10 do
    local id, name = GetChannelName(i)
    if id and id > 0 and name and string.find(string.lower(name), DB.channel, 1, true) then
      return id
    end
  end
  return nil
end

local function StopRepeat(why)
  adRepeat = false
  if ui.chkTick then ui.chkTick:Hide() end
  if why then Print(why) end
end

local function PostAd(auto)
  local text = ui.edit:GetText()
  if not text or text == "" then
    if auto then
      StopRepeat("Auto-repost stopped: the ad is empty.")
    else
      Print("Pick a dungeon and roles in \"Create your ad\" first (or type your own message).")
    end
    return
  end
  if not auto then
    local left = AD_DELAY - (GetTime() - adTime)
    if left > 0 then
      Print("Please wait " .. math.floor(left) .. " s before posting again.")
      return
    end
  end
  local id = FindChannelId()
  if not id then
    if auto then StopRepeat() end
    Print("You are not in the \"" .. DB.channel .. "\" channel. Type /join " .. DB.channel .. " and try again.")
    return
  end
  if not auto and not GM.Parse(text) then
    Print("Tip: add a role (tank / heal / dps) and a dungeon so other players' finders can show your ad.")
  end
  SendChatMessage(text, "CHANNEL", nil, id)
  adTime = GetTime()
  Update()
end

-- called every second: repeats the ad while the checkbox is ticked
local function AutoTick()
  if not adRepeat or not ui.edit then return end
  if adMode == "LFM" and GetNumPartyMembers and GetNumPartyMembers() >= 4 then
    StopRepeat("Group is full - auto-repost stopped.")
    return
  end
  if AUTO_DELAY - (GetTime() - adTime) <= 0 then
    PostAd(true)
  end
end

local ROLE_RGB = { tank = { 0.43, 0.69, 1 }, heal = { 0.38, 0.86, 0.48 }, dps = { 1, 0.54, 0.45 } }

local function StyleBox(box, on)
  if on then
    box.bg:SetTexture(0.17, 0.13, 0.05, 1)
    SetBorder(box.edges, 0.95, 0.76, 0.29, 1)
  else
    box.bg:SetTexture(0.1, 0.1, 0.12, 1)
    SetBorder(box.edges, 0.27, 0.27, 0.31, 1)
  end
end

-- "Create your ad" section: writes the ad text from the choices (mode, dungeon, roles)
local function Recompose()
  if not ui.edit then return end
  SetActive(ui.btnModeLfm, adMode == "LFM")
  SetActive(ui.btnModeLfg, adMode == "LFG")
  local keys = { "tank", "heal", "dps" }
  local names = { "Tank", "Heal", "DPS" }
  for i = 1, 3 do
    local c = adRoles[keys[i]]
    StyleBox(ui.adRoleBtn[i], c > 0)
    if adMode == "LFM" then
      ui.adMinus[i]:Show()
      ui.adPlus[i]:Show()
      ui.adCnt[i]:SetText("" .. c)
      if c > 0 then ui.adCnt[i]:SetTextColor(1, 0.85, 0.4) else ui.adCnt[i]:SetTextColor(0.5, 0.5, 0.55) end
    else
      ui.adMinus[i]:Hide()
      ui.adPlus[i]:Hide()
      ui.adCnt[i]:SetText("")
    end
  end
  BtnText(ui.dunBtn2, "Dungeon: " .. (adDun or "click to choose"))
  if adMode == "LFM" then
    ui.adHint2:SetText("3. Roles needed")
  else
    ui.adHint2:SetText("3. Your role")
  end
  if not adDun then
    ui.edit:SetText("")
    return
  end
  local d = ShortName(adDun)
  local r = ""
  for i = 1, 3 do
    local c = adRoles[keys[i]]
    if c > 0 then
      r = r .. " " .. names[i]
      if adMode == "LFM" and c > 1 then r = r .. " x" .. c end
    end
  end
  local text
  if adMode == "LFM" then
    if r == "" then r = " Tank Heal DPS" end
    text = "LFM " .. d .. " need" .. r
  else
    text = "LFG " .. d .. r
  end
  ui.edit:SetText(text)
end

local function UpdateDropdown2()
  if not ui.dd2 then return end
  local n = table.getn(DUNS)
  local maxO = n - DROWS
  if maxO < 0 then maxO = 0 end
  if d2Offset > maxO then d2Offset = maxO end
  if d2Offset < 0 then d2Offset = 0 end
  for i = 1, DROWS do
    local row = ui.dd2Rows[i]
    local it = DUNS[d2Offset + i]
    if it then
      row.item = it
      row.name:SetText(it[1])
      if it[2] then
        if it[2] == it[3] then row.lvl:SetText("" .. it[2]) else row.lvl:SetText(it[2] .. "-" .. it[3]) end
      else
        row.lvl:SetText("")
      end
      if adDun == it[1] then row.sel:Show() else row.sel:Hide() end
      row:Show()
    else
      row.item = nil
      row:Hide()
    end
  end
  ui.dd2N = n
  SetThumb(ui.dd2SB, d2Offset, n)
end

function GM.Toggle()
  if not ui.frame then return end
  if ui.frame:IsShown() then
    ui.frame:Hide()
  else
    ui.frame:Show()
    Update()
  end
end

-- ---------------------------------------------------------------------------
-- Receiving messages
-- ---------------------------------------------------------------------------
local function CleanMsg(m)
  m = string.gsub(m, "|c%x%x%x%x%x%x%x%x", "")
  m = string.gsub(m, "|H[^|]*|h", "")
  m = string.gsub(m, "|h", "")
  m = string.gsub(m, "|r", "")
  return m
end

-- Messages that look like a group search but whose dungeon was not recognised are kept
-- (saved between sessions) so the keyword lists can be improved. /wgf missed to see them.
local MAXMISSED = 150
local function LogMissed(msg)
  if not DB or string.len(msg) > 255 then return end
  local t = Norm(msg)
  if not (Has(t, K_LFM) or Has(t, K_LFG) or Has(t, K_WEAK)) then return end
  if Has(t, K_SELL) then return end
  DB.missed = DB.missed or {}
  for i = 1, table.getn(DB.missed) do
    if DB.missed[i] == msg then return end
  end
  table.insert(DB.missed, msg)
  while table.getn(DB.missed) > MAXMISSED do table.remove(DB.missed, 1) end
end

function GM.Add(name, msg)
  msg = CleanMsg(msg)
  local p = GM.Parse(msg)
  if not p or not p.dungeon then LogMissed(msg) end
  if not p then return end
  local i = table.getn(list)
  while i >= 1 do
    if list[i].name == name then table.remove(list, i) end
    i = i - 1
  end
  p.name = name
  p.msg = msg
  p.t = GetTime()
  table.insert(list, 1, p)
  while table.getn(list) > MAXLIST do
    table.remove(list)
  end
  if DB.alert and p.kind == "LFM" and DunOk(p) and MatchesLevel(p) and (not p.anyRole or p.roles[DB.role] or DB.role == "all") then
    Print(name .. " is looking for: " .. (p.dungeon or "a group") .. " - " .. Cut(msg, 60))
    if PlaySound then PlaySound("TellMessage") end
  end
  Update()
end

local function ChannelOk(full, base)
  if DB.channel == "" then return true end
  local a = string.lower(full or "")
  local b = string.lower(base or "")
  if string.find(a, DB.channel, 1, true) or string.find(b, DB.channel, 1, true) then
    return true
  end
  return false
end

-- ---------------------------------------------------------------------------
-- Building the interface
-- ---------------------------------------------------------------------------
local function MakeText(parent, template, point, rel, x, y, w, h, just)
  local fs = parent:CreateFontString(nil, "OVERLAY", template)
  fs:SetPoint(point, rel, point, x, y)
  if w then fs:SetWidth(w) end
  if h then fs:SetHeight(h) end
  fs:SetJustifyH(just or "LEFT")
  return fs
end

local function Build()
  local f = CreateFrame("Frame", "GroupeMondeFrame", UIParent)
  ui.frame = f
  f:SetWidth(640)
  f:SetHeight(704)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  f:SetFrameStrata("DIALOG")
  Fill(f, "BACKGROUND", 0.045, 0.045, 0.055, 1)
  Border(f, 0.42, 0.35, 0.16, 1)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:EnableMouseWheel(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function() this:StartMoving() end)
  f:SetScript("OnDragStop", function() this:StopMovingOrSizing() end)
  f:SetScript("OnMouseWheel", function()
    if arg1 > 0 then offset = offset - 1 else offset = offset + 1 end
    Update()
  end)
  f:Hide()
  table.insert(UISpecialFrames, "GroupeMondeFrame")

  -- top banner
  local hd = f:CreateTexture(nil, "BORDER")
  hd:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
  hd:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
  hd:SetHeight(51)
  hd:SetTexture(0.085, 0.08, 0.09, 1)
  local acc = f:CreateTexture(nil, "ARTWORK")
  acc:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -52)
  acc:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -52)
  acc:SetHeight(1)
  acc:SetTexture(0.95, 0.76, 0.29, 0.85)

  local title = MakeText(f, "GameFontNormalLarge", "TOPLEFT", f, 16, -9, 400, 20, "LEFT")
  title:SetText("World Group Finder")
  ui.sub = MakeText(f, "GameFontHighlightSmall", "TOPLEFT", f, 16, -31, 560, 12, "LEFT")
  ui.sub:SetTextColor(0.6, 0.6, 0.64)
  ui.users = MakeText(f, "GameFontHighlightSmall", "TOPRIGHT", f, -46, -17, 120, 12, "RIGHT")
  ui.users:SetTextColor(0.55, 0.85, 0.6)
  ui.glow = f:CreateTexture(nil, "ARTWORK")
  ui.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  ui.glow:SetBlendMode("ADD")
  ui.glow:SetWidth(22)
  ui.glow:SetHeight(22)
  ui.glow:SetVertexColor(0.2, 1, 0.35, 0.55)
  ui.dot = f:CreateTexture(nil, "OVERLAY")
  ui.dot:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  ui.dot:SetWidth(7)
  ui.dot:SetHeight(7)
  ui.dot:SetVertexColor(0.25, 1, 0.4, 1)
  ui.dot:Hide()
  ui.glow:Hide()

  local close = Btn(f, 24, 24, "X", 600, -14)
  close:SetScript("OnClick", function() f:Hide() end)

  -- tabs
  ui.tabLfm = Btn(f, 304, 28, "Groups looking for players", 16, -64)
  ui.tabLfm:SetScript("OnClick", function() tab = "LFM"; offset = 0; selected = nil; Update() end)
  ui.tabLfg = Btn(f, 304, 28, "Players looking for a group", 320, -64)
  ui.tabLfg:SetScript("OnClick", function() tab = "LFG"; offset = 0; selected = nil; Update() end)

  -- filters: role + level
  local lab = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 16, -111, 40, 12)
  lab:SetText("Role")
  ui.roleBtn = {}
  local rk = { "all", "tank", "heal", "dps" }
  local rl = { "All", "Tank", "Heal", "DPS" }
  for i = 1, 4 do
    local b = Btn(f, 56, 22, rl[i], 56 + (i - 1) * 60, -106)
    b.role = rk[i]
    b.tint = ROLE_RGB[rk[i]]
    Restyle(b)
    b:SetScript("OnClick", function() DB.role = this.role; offset = 0; Update() end)
    ui.roleBtn[i] = b
  end
  ui.mine = Btn(f, 190, 22, "My level", 434, -106)
  ui.mine:SetScript("OnClick", function()
    DB.mine = not DB.mine
    offset = 0
    selected = nil
    Update()
  end)

  -- dungeon filter (the dropdown is built at the end of this function)
  ui.dunBtn = Btn(f, 340, 24, "Dungeon: All dungeons", 16, -138)
  -- arrow zone on the right: shows that the list opens on click
  local az = ui.dunBtn:CreateTexture(nil, "ARTWORK")
  az:SetWidth(30)
  az:SetPoint("TOPRIGHT", ui.dunBtn, "TOPRIGHT", -1, -1)
  az:SetPoint("BOTTOMRIGHT", ui.dunBtn, "BOTTOMRIGHT", -1, 1)
  az:SetTexture(0.3, 0.24, 0.1, 1)
  local sep = ui.dunBtn:CreateTexture(nil, "ARTWORK")
  sep:SetWidth(1)
  sep:SetPoint("TOPRIGHT", ui.dunBtn, "TOPRIGHT", -31, -1)
  sep:SetPoint("BOTTOMRIGHT", ui.dunBtn, "BOTTOMRIGHT", -31, 1)
  sep:SetTexture(0.95, 0.76, 0.29, 0.7)
  local arrow = ui.dunBtn:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  arrow:SetPoint("CENTER", ui.dunBtn, "TOPRIGHT", -16, -12)
  arrow:SetText("v")
  local hint = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 366, -144, 258, 12)
  hint:SetText("Click to pick a dungeon")
  hint:SetTextColor(0.55, 0.55, 0.6)

  -- column headers
  local hx = { 28, 70, 324, 382, 472 }
  local ht = { "TYPE", "DUNGEON - MESSAGE", "LVL", "ROLES", "PLAYER" }
  for i = 1, 5 do
    local h = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, hx[i], -177, 180, 10)
    h:SetText(ht[i])
    h:SetTextColor(0.62, 0.55, 0.38)
  end
  local h5 = MakeText(f, "GameFontNormalSmall", "TOPRIGHT", f, -24, -177, 50, 10, "RIGHT")
  h5:SetText("AGE")
  h5:SetTextColor(0.62, 0.55, 0.38)
  local hl = f:CreateTexture(nil, "ARTWORK")
  hl:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -191)
  hl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -191)
  hl:SetHeight(1)
  hl:SetTexture(0.22, 0.2, 0.15, 1)

  -- rows
  ui.rows = {}
  for i = 1, ROWS do
    local r = CreateFrame("Button", nil, f)
    r:SetWidth(608)
    r:SetHeight(34)
    r:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -196 - (i - 1) * 36)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    if math.mod(i, 2) == 1 then
      Fill(r, "BACKGROUND", 0.09, 0.09, 0.105, 1)
    else
      Fill(r, "BACKGROUND", 0.07, 0.07, 0.082, 1)
    end
    r.sel = Fill(r, "BORDER", 0.95, 0.76, 0.29, 0.17)
    r.sel:Hide()
    r.hl = Fill(r, "BORDER", 1, 1, 1, 0.06)
    r.hl:Hide()
    r.strip = Line(r, "ARTWORK", 0.4, 0.62, 1, 1, "TOPLEFT", "BOTTOMLEFT", 3, nil)
    r.tag = MakeText(r, "GameFontNormalSmall", "TOPLEFT", r, 12, -11, 36, 12)
    r.title = MakeText(r, "GameFontHighlight", "TOPLEFT", r, 54, -4, 250, 14)
    r.msg = MakeText(r, "GameFontHighlightSmall", "TOPLEFT", r, 54, -19, 250, 12)
    r.lvl = MakeText(r, "GameFontNormalSmall", "TOPLEFT", r, 308, -11, 54, 12)
    r.msg:SetTextColor(0.72, 0.72, 0.75)
    r.roles = MakeText(r, "GameFontNormalSmall", "TOPLEFT", r, 366, -11, 90, 12)
    r.who = MakeText(r, "GameFontHighlight", "TOPLEFT", r, 456, -10, 110, 14)
    r.age = MakeText(r, "GameFontHighlightSmall", "TOPRIGHT", r, -8, -11, 40, 12, "RIGHT")
    r.age:SetTextColor(0.6, 0.6, 0.64)
    r:SetScript("OnEnter", function() this.hl:Show() end)
    r:SetScript("OnLeave", function() this.hl:Hide() end)
    r:SetScript("OnClick", function()
      local e = this.entry
      if not e then return end
      selected = e.name
      if arg1 == "RightButton" then
        Invite(e.name)
      end
      Update()
    end)
    r:Hide()
    ui.rows[i] = r
  end

  -- scrollbar of the message list (right of the rows)
  do
    local tr = CreateFrame("Button", nil, f)
    tr:SetWidth(8)
    tr:SetHeight(250)
    tr:SetPoint("TOPLEFT", f, "TOPLEFT", 627, -196)
    local bg = tr:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(tr)
    bg:SetTexture(0.16, 0.16, 0.19, 1)
    local th = tr:CreateTexture(nil, "ARTWORK")
    th:SetWidth(8)
    th:SetHeight(250)
    th:SetPoint("TOP", tr, "TOP", 0, 0)
    th:SetTexture(0.28, 0.28, 0.32, 1)
    ui.sbMain = { track = tr, thumb = th }
    local function Seek()
      local n = ui.listN or 0
      if n <= ROWS then return end
      local x, y = GetCursorPosition()
      local frac = (tr:GetTop() - y / tr:GetEffectiveScale()) / 250
      if frac < 0 then frac = 0 end
      if frac > 1 then frac = 1 end
      offset = math.floor(frac * (n - ROWS) + 0.5)
      Update()
    end
    tr:SetScript("OnMouseDown", function() this.drag = true; Seek() end)
    tr:SetScript("OnMouseUp", function() this.drag = nil end)
    tr:SetScript("OnUpdate", function() if this.drag then Seek() end end)
  end

  ui.empty = MakeText(f, "GameFontHighlight", "TOP", f, 0, -310, 520, 30, "CENTER")
  ui.empty:SetText("No ads right now.")
  ui.empty:SetTextColor(0.5, 0.5, 0.55)

  -- action bar
  local fl = f:CreateTexture(nil, "ARTWORK")
  fl:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -455)
  fl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -455)
  fl:SetHeight(1)
  fl:SetTexture(0.22, 0.2, 0.15, 1)
  ui.info = MakeText(f, "GameFontHighlightSmall", "TOPLEFT", f, 16, -465, 380, 12)
  ui.page = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 16, -481, 300, 10)
  ui.page:SetTextColor(0.55, 0.55, 0.6)
  ui.btnWhisper = Btn(f, 100, 24, "Whisper", 414, -461)
  ui.btnWhisper:SetScript("OnClick", function() Whisper(selected) end)
  ui.btnInvite = Btn(f, 100, 24, "Invite", 524, -461, true)
  ui.btnInvite:SetScript("OnClick", function() Invite(selected) end)

  -- "Create your ad" section (bottom): 1 mode, 2 dungeon, 3 roles, 4 text + post
  local sepl = f:CreateTexture(nil, "ARTWORK")
  sepl:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -498)
  sepl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -498)
  sepl:SetHeight(2)
  sepl:SetTexture(0.95, 0.76, 0.29, 0.8)
  local sh = MakeText(f, "GameFontNormal", "TOPLEFT", f, 16, -507, 250, 14)
  sh:SetText("CREATE YOUR AD")
  local sh2 = MakeText(f, "GameFontNormalSmall", "TOPRIGHT", f, -16, -509, 340, 12, "RIGHT")
  sh2:SetText("Follow the steps - the message is written for you")
  sh2:SetTextColor(0.55, 0.55, 0.6)

  local l1 = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 16, -538, 100, 12)
  l1:SetText("1. I want to")
  ui.btnModeLfm = Btn(f, 250, 24, "Find players (LFM)", 120, -532)
  ui.btnModeLfm:SetScript("OnClick", function() adMode = "LFM"; Recompose() end)
  ui.btnModeLfg = Btn(f, 246, 24, "Find a group (LFG)", 378, -532)
  ui.btnModeLfg:SetScript("OnClick", function() adMode = "LFG"; Recompose() end)

  local l2 = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 16, -570, 100, 12)
  l2:SetText("2. Dungeon")
  ui.dunBtn2 = Btn(f, 340, 24, "Dungeon: click to choose", 120, -564)
  local az2 = ui.dunBtn2:CreateTexture(nil, "ARTWORK")
  az2:SetWidth(30)
  az2:SetPoint("TOPRIGHT", ui.dunBtn2, "TOPRIGHT", -1, -1)
  az2:SetPoint("BOTTOMRIGHT", ui.dunBtn2, "BOTTOMRIGHT", -1, 1)
  az2:SetTexture(0.3, 0.24, 0.1, 1)
  local sp2 = ui.dunBtn2:CreateTexture(nil, "ARTWORK")
  sp2:SetWidth(1)
  sp2:SetPoint("TOPRIGHT", ui.dunBtn2, "TOPRIGHT", -31, -1)
  sp2:SetPoint("BOTTOMRIGHT", ui.dunBtn2, "BOTTOMRIGHT", -31, 1)
  sp2:SetTexture(0.95, 0.76, 0.29, 0.7)
  local ar2 = ui.dunBtn2:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  ar2:SetPoint("CENTER", ui.dunBtn2, "TOPRIGHT", -16, -12)
  ar2:SetText("v")
  local h2 = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 470, -570, 154, 12)
  h2:SetText("Click to pick a dungeon")
  h2:SetTextColor(0.55, 0.55, 0.6)

  ui.adHint2 = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 16, -602, 100, 12)
  ui.adRoleBtn = {}
  ui.adMinus = {}
  ui.adPlus = {}
  ui.adCnt = {}
  local ak = { "tank", "heal", "dps" }
  local an = { "Tank", "Heal", "DPS" }
  for i = 1, 3 do
    -- one framed box per role: [ Tank   -  0  + ]
    local box = CreateFrame("Button", nil, f)
    box:SetWidth(160)
    box:SetHeight(28)
    box:SetPoint("TOPLEFT", f, "TOPLEFT", 120 + (i - 1) * 172, -594)
    box.bg = Fill(box, "BACKGROUND", 0.1, 0.1, 0.12, 1)
    box.edges = Border(box, 0.27, 0.27, 0.31, 1)
    box.role = ak[i]
    local nm = MakeText(box, "GameFontNormal", "LEFT", box, 10, 0, 54, 14)
    nm:SetText(an[i])
    nm:SetTextColor(ROLE_RGB[ak[i]][1], ROLE_RGB[ak[i]][2], ROLE_RGB[ak[i]][3])
    box:SetScript("OnClick", function()
      if adRoles[this.role] > 0 then adRoles[this.role] = 0 else adRoles[this.role] = 1 end
      Recompose()
    end)
    ui.adRoleBtn[i] = box
    local m = Btn(box, 24, 22, "-", 66, -3)
    m.role = ak[i]
    m:SetScript("OnClick", function()
      if adRoles[this.role] > 0 then adRoles[this.role] = adRoles[this.role] - 1 end
      Recompose()
    end)
    ui.adMinus[i] = m
    ui.adCnt[i] = MakeText(box, "GameFontNormal", "LEFT", box, 92, 0, 28, 14, "CENTER")
    local pl = Btn(box, 24, 22, "+", 126, -3)
    pl.role = ak[i]
    pl:SetScript("OnClick", function()
      if adRoles[this.role] < 9 then adRoles[this.role] = adRoles[this.role] + 1 end
      Recompose()
    end)
    ui.adPlus[i] = pl
  end

  local l4 = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 16, -634, 100, 12)
  l4:SetText("4. Your ad")
  ui.edit = CreateFrame("EditBox", "GroupeMondeEdit", f)
  ui.edit:SetWidth(380)
  ui.edit:SetHeight(24)
  ui.edit:SetPoint("TOPLEFT", f, "TOPLEFT", 120, -628)
  Fill(ui.edit, "BACKGROUND", 0.02, 0.02, 0.025, 1)
  Border(ui.edit, 0.27, 0.27, 0.31, 1)
  ui.edit:SetFontObject(ChatFontNormal)
  ui.edit:SetTextInsets(6, 6, 0, 0)
  ui.edit:SetAutoFocus(false)
  ui.edit:SetMaxLetters(200)
  ui.edit:SetScript("OnEnterPressed", function() PostAd(); this:ClearFocus() end)
  ui.edit:SetScript("OnEscapePressed", function() this:ClearFocus() end)
  ui.btnPost = Btn(f, 116, 24, "Post to World", 508, -628, true)
  ui.btnPost:SetScript("OnClick", function() PostAd() end)
  -- checkbox: repeat the ad automatically every 2 minutes
  local chk = CreateFrame("Button", "GroupeMondeRepeat", f)
  ui.chk = chk
  chk:SetWidth(330)
  chk:SetHeight(22)
  chk:SetPoint("TOPLEFT", f, "TOPLEFT", 120, -660)
  local cb = chk:CreateTexture(nil, "BACKGROUND")
  cb:SetWidth(18)
  cb:SetHeight(18)
  cb:SetPoint("LEFT", chk, "LEFT", 0, 0)
  cb:SetTexture(0.42, 0.35, 0.16, 1)
  local ci = chk:CreateTexture(nil, "BORDER")
  ci:SetWidth(16)
  ci:SetHeight(16)
  ci:SetPoint("LEFT", chk, "LEFT", 1, 0)
  ci:SetTexture(0.05, 0.05, 0.06, 1)
  ui.chkTick = chk:CreateTexture(nil, "ARTWORK")
  ui.chkTick:SetWidth(10)
  ui.chkTick:SetHeight(10)
  ui.chkTick:SetPoint("LEFT", chk, "LEFT", 4, 0)
  ui.chkTick:SetTexture(0.95, 0.76, 0.29, 1)
  ui.chkTick:Hide()
  ui.chkText = MakeText(chk, "GameFontHighlightSmall", "LEFT", chk, 26, 0, 300, 12)
  ui.chkText:SetText("Auto-repost my ad every 2 minutes")
  chk:SetScript("OnClick", function()
    if adRepeat then
      StopRepeat("Auto-repost off")
    else
      local t = ui.edit:GetText()
      if not t or t == "" then
        Print("Write or build your ad first, then tick the box.")
        return
      end
      adRepeat = true
      ui.chkTick:Show()
      Print("Auto-repost on: your ad is sent to " .. DB.channel .. " every 2 minutes. Untick to stop.")
      AutoTick()
    end
    Update()
  end)
  ui.adInfo = MakeText(f, "GameFontNormalSmall", "TOPLEFT", f, 460, -665, 170, 10, "RIGHT")
  ui.adInfo:SetTextColor(0.55, 0.55, 0.6)

  -- dungeon dropdown list (opaque black background)
  local dd = CreateFrame("Frame", "GroupeMondeDungeonList", f)
  ui.dd = dd
  dd:SetWidth(360)
  dd:SetHeight(DROWS * 22 + 12)
  dd:SetPoint("TOPLEFT", ui.dunBtn, "BOTTOMLEFT", 0, -2)
  dd:SetFrameStrata("FULLSCREEN_DIALOG")
  dd:SetFrameLevel(f:GetFrameLevel() + 20)
  Fill(dd, "BACKGROUND", 0.015, 0.015, 0.02, 1)
  Border(dd, 0.42, 0.35, 0.16, 1)
  dd:EnableMouse(true)
  dd:EnableMouseWheel(true)
  dd:SetScript("OnMouseWheel", function()
    if arg1 > 0 then dOffset = dOffset - 2 else dOffset = dOffset + 2 end
    UpdateDropdown()
  end)
  dd:Hide()
  local function MakeScrollBar(parent, key, getOff, setOff, getN, refresh)
    local tr = CreateFrame("Button", nil, parent)
    tr:SetWidth(6)
    tr:SetHeight(22 * DROWS)
    tr:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -2, -6)
    tr:SetFrameLevel(parent:GetFrameLevel() + 2)
    local bg = tr:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(tr)
    bg:SetTexture(0.12, 0.12, 0.14, 1)
    local th = tr:CreateTexture(nil, "ARTWORK")
    th:SetWidth(6)
    th:SetTexture(0.78, 0.62, 0.22, 1)
    local sb = { track = tr, thumb = th }
    local function Seek()
      local n = getN()
      local maxO = n - DROWS
      if maxO < 1 then return end
      local x, y = GetCursorPosition()
      local sc = tr:GetEffectiveScale()
      local frac = (tr:GetTop() - y / sc) / (22 * DROWS)
      if frac < 0 then frac = 0 end
      if frac > 1 then frac = 1 end
      setOff(math.floor(frac * maxO + 0.5))
      refresh()
    end
    tr:SetScript("OnMouseDown", function() this.drag = true; Seek() end)
    tr:SetScript("OnMouseUp", function() this.drag = nil end)
    tr:SetScript("OnUpdate", function() if this.drag then Seek() end end)
    ui[key] = sb
  end
  MakeScrollBar(dd, "ddSB", function() return dOffset end, function(v) dOffset = v end, function() return ui.ddN or 0 end, UpdateDropdown)
  ui.ddRows = {}
  for i = 1, DROWS do
    local r = CreateFrame("Button", nil, dd)
    r:SetWidth(348)
    r:SetHeight(22)
    r:SetPoint("TOPLEFT", dd, "TOPLEFT", 6, -6 - (i - 1) * 22)
    r:SetFrameLevel(dd:GetFrameLevel() + 1)
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", function()
      if arg1 > 0 then dOffset = dOffset - 2 else dOffset = dOffset + 2 end
      UpdateDropdown()
    end)
    r.sel = Fill(r, "BORDER", 0.95, 0.76, 0.29, 0.2)
    r.sel:Hide()
    r.hl = Fill(r, "ARTWORK", 1, 1, 1, 0.08)
    r.hl:Hide()
    r.name = MakeText(r, "GameFontHighlightSmall", "LEFT", r, 8, 0, 250, 12)
    r.lvl = MakeText(r, "GameFontNormalSmall", "LEFT", r, 262, 0, 46, 12, "RIGHT")
    r.cnt = MakeText(r, "GameFontNormal", "RIGHT", r, -8, 0, 32, 12, "RIGHT")
    r:SetScript("OnEnter", function() this.hl:Show() end)
    r:SetScript("OnLeave", function() this.hl:Hide() end)
    r:SetScript("OnClick", function()
      local it = this.item
      if not it then return end
      dunFilter = it.value
      offset = 0
      selected = nil
      ui.dd:Hide()
      Update()
    end)
    r:Hide()
    ui.ddRows[i] = r
  end
  -- second dropdown (ad dungeon): opens upwards, opaque black, all dungeons in level order
  local d2 = CreateFrame("Frame", "GroupeMondeAdDungeonList", f)
  ui.dd2 = d2
  d2:SetWidth(360)
  d2:SetHeight(DROWS * 22 + 12)
  d2:SetPoint("BOTTOMLEFT", ui.dunBtn2, "TOPLEFT", 0, 2)
  d2:SetFrameStrata("FULLSCREEN_DIALOG")
  d2:SetFrameLevel(f:GetFrameLevel() + 20)
  Fill(d2, "BACKGROUND", 0.015, 0.015, 0.02, 1)
  Border(d2, 0.42, 0.35, 0.16, 1)
  d2:EnableMouse(true)
  d2:EnableMouseWheel(true)
  d2:SetScript("OnMouseWheel", function()
    if arg1 > 0 then d2Offset = d2Offset - 2 else d2Offset = d2Offset + 2 end
    UpdateDropdown2()
  end)
  d2:Hide()
  MakeScrollBar(d2, "dd2SB", function() return d2Offset end, function(v) d2Offset = v end, function() return ui.dd2N or 0 end, UpdateDropdown2)
  ui.dd2Rows = {}
  for i = 1, DROWS do
    local r = CreateFrame("Button", nil, d2)
    r:SetWidth(348)
    r:SetHeight(22)
    r:SetPoint("TOPLEFT", d2, "TOPLEFT", 6, -6 - (i - 1) * 22)
    r:SetFrameLevel(d2:GetFrameLevel() + 1)
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", function()
      if arg1 > 0 then d2Offset = d2Offset - 2 else d2Offset = d2Offset + 2 end
      UpdateDropdown2()
    end)
    r.sel = Fill(r, "BORDER", 0.95, 0.76, 0.29, 0.2)
    r.sel:Hide()
    r.hl = Fill(r, "ARTWORK", 1, 1, 1, 0.08)
    r.hl:Hide()
    r.name = MakeText(r, "GameFontHighlightSmall", "LEFT", r, 8, 0, 280, 12)
    r.lvl = MakeText(r, "GameFontNormalSmall", "LEFT", r, 286, 0, 54, 12, "RIGHT")
    r:SetScript("OnEnter", function() this.hl:Show() end)
    r:SetScript("OnLeave", function() this.hl:Hide() end)
    r:SetScript("OnClick", function()
      local it = this.item
      if not it then return end
      adDun = it[1]
      ui.dd2:Hide()
      Recompose()
    end)
    r:Hide()
    ui.dd2Rows[i] = r
  end

  ui.dunBtn:SetScript("OnClick", function()
    ui.dd2:Hide()
    if ui.dd:IsShown() then
      ui.dd:Hide()
    else
      dOffset = 0
      ui.dd:Show()
      UpdateDropdown()
    end
  end)
  ui.dunBtn2:SetScript("OnClick", function()
    ui.dd:Hide()
    if ui.dd2:IsShown() then
      ui.dd2:Hide()
    else
      d2Offset = 0
      ui.dd2:Show()
      UpdateDropdown2()
    end
  end)
  f:SetScript("OnHide", function() ui.dd:Hide(); ui.dd2:Hide() end)
  Recompose()
end


local function PlaceMinimapButton()
  if not ui.mmb then return end
  local a = math.rad(DB.angle)
  ui.mmb:ClearAllPoints()
  ui.mmb:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(a), 80 * math.sin(a))
end

local function BuildMinimapButton()
  local b = CreateFrame("Button", "GroupeMondeMinimapButton", Minimap)
  ui.mmb = b
  b:SetWidth(31)
  b:SetHeight(31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local icon = b:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
  icon:SetWidth(20)
  icon:SetHeight(20)
  icon:SetPoint("CENTER", b, "CENTER", 0, 1)
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetWidth(52)
  border:SetHeight(52)
  border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  ui.badge = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  ui.badge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, 2)

  b:SetScript("OnClick", function()
    if arg1 == "RightButton" then
      DB.alert = not DB.alert
      Print("Alerts " .. (DB.alert and "on" or "off"))
    else
      GM.Toggle()
    end
  end)
  b:SetScript("OnDragStart", function() this.dragging = true end)
  b:SetScript("OnDragStop", function() this.dragging = nil end)
  b:SetScript("OnUpdate", function()
    if this.dragging then
      local cx, cy = Minimap:GetCenter()
      local mx, my = GetCursorPosition()
      local s = Minimap:GetEffectiveScale()
      mx = mx / s
      my = my / s
      DB.angle = math.deg(math.atan2(my - cy, mx - cx))
      PlaceMinimapButton()
    end
  end)
  b:SetScript("OnEnter", function()
    GameTooltip:SetOwner(this, "ANCHOR_LEFT")
    GameTooltip:SetText("World Group Finder")
    GameTooltip:AddLine(Count("LFM") .. " groups looking - " .. Count("LFG") .. " players available", 1, 1, 1)
    local top = TopDungeons(3)
    if table.getn(top) > 0 then
      GameTooltip:AddLine("Most requested:", 1, 0.82, 0.2)
      for i = 1, table.getn(top) do
        GameTooltip:AddLine(top[i][1] .. " : " .. top[i][2], 0.9, 0.85, 0.65)
      end
    end
    GameTooltip:AddLine("Click: open the window", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Drag: move the button", 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Right-click: alerts " .. (DB.alert and "(on)" or "(off)"), 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  PlaceMinimapButton()
  if DB.minimap then b:Show() else b:Hide() end
end

-- ---------------------------------------------------------------------------
-- Commands
-- ---------------------------------------------------------------------------
-- ---------------------------------------------------------------------------
-- Anonymous user counter: addons announce themselves on a hidden channel.
-- Only the character name and the addon version are sent; the channel is never
-- shown in the chat window. Turn it off with: /wgf users off
-- ---------------------------------------------------------------------------
local NETCH = "wgfnet"
local NET_EVERY = 300        -- seconds between two announcements
local NET_WINDOW = 660       -- a user counts while seen within this time
local netSeen = {}
local netNext = nil          -- time of the next announcement
local netJoinAt = nil        -- time at which to join the channel

local function NetId()
  for i = 1, 10 do
    local id, name = GetChannelName(i)
    if id and id > 0 and name and string.lower(name) == NETCH then return id end
  end
  return nil
end

local function NetCountUsers()
  local now = GetTime()
  local n = 0
  for k, t in pairs(netSeen) do
    if now - t > NET_WINDOW then netSeen[k] = nil else n = n + 1 end
  end
  netCount = n
  return n
end

function GM.NetMessage(sender, text)
  if not DB or not DB.net then return end
  if not sender or not text then return end
  if string.find(text, "^WGF1:") then netSeen[sender] = GetTime() end
end

local function NetTick()
  if not DB then return end
  local now = GetTime()
  if not DB.net then return end
  if netJoinAt and now >= netJoinAt then
    netJoinAt = nil
    JoinChannelByName(NETCH)
    netNext = now + 8 + math.random(0, 10)
  end
  if netNext and now >= netNext then
    local id = NetId()
    if id then
      SendChatMessage("WGF1:" .. VERSION, "CHANNEL", nil, id)
      netNext = now + NET_EVERY + math.random(0, 60)
    else
      netNext = now + 20          -- channel not ready yet, try again soon
    end
  end
  local myName = UnitName("player")
  if myName then netSeen[myName] = now end
  NetCountUsers()
end

local function NetStart()
  if DB and DB.net and not netJoinAt and not NetId() then
    netJoinAt = GetTime() + 25     -- let the server channels come up first
  end
end

local function NetStop()
  netJoinAt = nil
  netNext = nil
  netSeen = {}
  if NetId() then LeaveChannelByName(NETCH) end
end

-- Automatically join the World channel after login (so the list works out of the box)
local WORLD_NAME = "World"
local ajAt = nil             -- time of the next join check
local ajTries = 0           -- failed joins in a row
local ajNotified = false    -- the notice is shown once per session

local function AutoJoinStart()
  if DB and DB.autojoin and DB.channel == "world" and not ajAt then
    ajAt = GetTime() + 30    -- let the server channels come up first
  end
end

local function AutoJoinTick()
  if not ajAt or not DB or not DB.autojoin or DB.channel ~= "world" then return end
  local now = GetTime()
  if now < ajAt then return end
  if FindChannelId() then
    ajTries = 0
    ajAt = now + 60          -- keep checking: the player may leave the channel later
    return
  end
  JoinChannelByName(WORLD_NAME)
  ajTries = ajTries + 1
  if not ajNotified then
    ajNotified = true
    Print("Joined the World channel so the group finder works. Type /wgf autojoin off to stop this.")
  end
  if ajTries >= 5 then ajAt = now + 300 else ajAt = now + 60 end   -- slow down if it keeps failing
end

-- keep the hidden channel out of every chat window
local oldChatOnEvent = ChatFrame_OnEvent
if oldChatOnEvent then
  ChatFrame_OnEvent = function(ev)
    if ev == "CHAT_MSG_CHANNEL" or ev == "CHAT_MSG_CHANNEL_NOTICE" or ev == "CHAT_MSG_CHANNEL_NOTICE_USER"
       or ev == "CHAT_MSG_CHANNEL_JOIN" or ev == "CHAT_MSG_CHANNEL_LEAVE" then
      local ch = string.lower((arg9 and tostring(arg9)) or (arg4 and tostring(arg4)) or "")
      if string.find(ch, NETCH, 1, true) then return end
    end
    return oldChatOnEvent(ev)
  end
end

local function Help()
  Print("v" .. VERSION .. " - commands:")
  Print("/wgf : open or close the window (also /groupe, /rg)")
  Print("/wgf channel <word|all> : channel to read (current: " .. DB.channel .. ", \"all\" = every channel)")
  Print("/wgf dungeon <name or abbreviation|all> : filter on one dungeon (e.g. /wgf dungeon rfc)")
  Print("/wgf alert on|off : message and sound for a group that fits your level")
  Print("/wgf duration <minutes> : how long messages stay in the list")
  Print("/wgf button on|off : minimap button")
  Print("/wgf missed [clear] : ads that looked like a group search but were not recognised (saved for improving the addon)")
  Print("/wgf all on|off : also list ads whose dungeon is not recognised (off by default)")
  Print("/wgf autojoin on|off : join the World channel automatically after login (on by default)")
  Print("/wgf users on|off : small anonymous user counter (hidden channel, shows only addon users)")
  Print("/wgf clear : empty the list")
end

local ALIAS = { canal = "channel", donjon = "dungeon", alerte = "alert", duree = "duration", bouton = "button", vider = "clear", aide = "help", utilisateurs = "users" }

local function Slash(msg)
  if not DB then return end
  msg = string.lower(msg or "")
  local cmd, rest = "", ""
  local s, e, c, r = string.find(msg, "^(%S+)%s*(.-)%s*$")
  if s then cmd = c; rest = r end
  if ALIAS[cmd] then cmd = ALIAS[cmd] end
  if rest == "tout" then rest = "all" end

  if cmd == "" then
    GM.Toggle()
  elseif cmd == "channel" then
    if rest == "" then
      Print("Current channel: " .. DB.channel)
    elseif rest == "all" then
      DB.channel = ""
      Print("Reading all channels")
    else
      DB.channel = rest
      Print("Reading channel: " .. rest)
    end
    Update()
  elseif cmd == "dungeon" then
    if rest == "" or rest == "all" then
      dunFilter = nil
      Print("Dungeon filter: all")
    else
      local t = Norm(rest)
      local found = nil
      for i = 1, table.getn(DUN) do
        if Has(t, DUN[i][4]) then
          found = DUN[i][1]
          break
        end
      end
      if found then
        dunFilter = found
        Print("Dungeon filter: " .. found)
      else
        Print("Unknown dungeon: " .. rest)
      end
    end
    offset = 0
    Update()
  elseif cmd == "alert" then
    DB.alert = (rest == "on")
    Print("Alerts " .. (DB.alert and "on" or "off"))
  elseif cmd == "duration" then
    local n = tonumber(rest)
    if n and n >= 1 and n <= 60 then
      DB.ttl = n * 60
      Print("Messages are kept for " .. n .. " minute(s)")
    else
      Print("Give a number of minutes between 1 and 60")
    end
    Update()
  elseif cmd == "button" then
    DB.minimap = (rest ~= "off")
    if ui.mmb then
      if DB.minimap then ui.mmb:Show() else ui.mmb:Hide() end
    end
  elseif cmd == "missed" then
    if rest == "clear" then
      DB.missed = {}
      Print("Unrecognised ads list cleared")
    else
      local n = DB.missed and table.getn(DB.missed) or 0
      Print(n .. " unrecognised ad(s) saved. Show the last ones below; the full list is saved on disk (send it to the author).")
      for i = math.max(1, n - 4), n do Print("- " .. Cut(DB.missed[i], 100)) end
    end
  elseif cmd == "all" or cmd == "tout" then
    DB.showall = (rest == "on")
    Update()
    Print("Unrecognised-dungeon ads " .. (DB.showall and "shown" or "hidden"))
  elseif cmd == "autojoin" then
    DB.autojoin = (rest ~= "off")
    ajAt = nil
    ajTries = 0
    if DB.autojoin then AutoJoinStart() end
    Print("Auto-join of the World channel " .. (DB.autojoin and "on" or "off"))
  elseif cmd == "users" then
    DB.net = (rest ~= "off")
    if DB.net then NetStart() else NetStop() end
    Print("User counter " .. (DB.net and "on" or "off"))
    Update()
  elseif cmd == "clear" then
    list = {}
    selected = nil
    Update()
    Print("List cleared")
  else
    Help()
  end
end

-- ---------------------------------------------------------------------------
-- Startup
-- ---------------------------------------------------------------------------
local driver = CreateFrame("Frame", "GroupeMondeDriver", UIParent)
local lastTick = 0
driver:RegisterEvent("VARIABLES_LOADED")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("CHAT_MSG_CHANNEL")
driver:SetScript("OnEvent", function()
  if event == "VARIABLES_LOADED" then
    if type(WorldGroupFinderDB) ~= "table" then WorldGroupFinderDB = {} end
    DB = WorldGroupFinderDB
    for k, v in pairs(DEFAULTS) do
      if DB[k] == nil then DB[k] = v end
    end
  elseif event == "PLAYER_ENTERING_WORLD" then
    if DB and not ui.frame then
      Build()
      BuildMinimapButton()
      Update()
    end
    NetStart()
    AutoJoinStart()
  elseif event == "CHAT_MSG_CHANNEL" then
    local chn = string.lower((arg9 and tostring(arg9)) or "")
    if chn == NETCH then
      GM.NetMessage(arg2, arg1)
    elseif DB and arg1 and arg2 and ChannelOk(arg4, arg9) then
      GM.Add(arg2, arg1)
    end
  end
end)
driver:SetScript("OnUpdate", function()
  if not DB then return end
  local now = GetTime()
  if now - lastTick < 1 then return end
  lastTick = now
  Purge()
  AutoTick()
  NetTick()
  AutoJoinTick()
  Update()
end)

SLASH_GROUPEMONDE1 = "/wgf"
SLASH_GROUPEMONDE2 = "/groupe"
SLASH_GROUPEMONDE3 = "/rg"
SlashCmdList["GROUPEMONDE"] = Slash
