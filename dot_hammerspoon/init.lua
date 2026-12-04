local function moveWindowToSpace(spaceNumber)
  local win = hs.window.focusedWindow()
  if not win then
    hs.alert.show("No focused window")
    return
  end

  local frame = win:frame()
  local titleBarPoint = {
    x = frame.x + frame.w / 2,
    y = frame.y + 3
  }
  local originalPos = hs.mouse.absolutePosition()

  hs.mouse.absolutePosition(titleBarPoint)

  local steps = {
    { delay = 0.05, fn = function()
      hs.eventtap.event.newMouseEvent(
        hs.eventtap.event.types.leftMouseDown, titleBarPoint):post()
    end },
    { delay = 0.15, fn = function()
      hs.eventtap.event.newKeyEvent({"ctrl"}, tostring(spaceNumber), true):post()
      hs.eventtap.event.newKeyEvent({"ctrl"}, tostring(spaceNumber), false):post()
    end },
    { delay = 0.4, fn = function()
      hs.eventtap.event.newMouseEvent(
        hs.eventtap.event.types.leftMouseUp, hs.mouse.absolutePosition()):post()
    end },
    { delay = 0.01, fn = function()
      hs.mouse.absolutePosition(originalPos)
    end },
  }

  local function runStep(i)
    if i > #steps then return end
    hs.timer.doAfter(steps[i].delay, function()
      steps[i].fn()
      runStep(i + 1)
    end)
  end
  runStep(1)
end

local function noModifiersHeld()
  local mods = hs.eventtap.checkKeyboardModifiers()
  return not (mods.cmd or mods.alt or mods.ctrl or mods.shift or mods.fn)
end

local pendingMove = nil

for i = 0, 9 do
  local target = i == 0 and 10 or i
  -- nil pressedfn; releasedfn fires once the hotkey combo is broken
  hs.hotkey.bind({"cmd", "alt", "ctrl", "shift"}, tostring(i), nil, function()
    -- If you re-trigger with a different number, only the last one wins
    if pendingMove then
      pendingMove:stop()
    end
    pendingMove = hs.timer.waitUntil(noModifiersHeld, function()
      pendingMove = nil
      moveWindowToSpace(target)
    end, 0.05)
  end)
end
