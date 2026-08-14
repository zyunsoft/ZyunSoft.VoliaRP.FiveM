-- Effect, який застосовує спосіб взаємодії з NUI.
-- Значення визначає policy від canonical player state.

VoliaPlayerEffectRegistry.register(
    "interface.focus",
    "passive",
    function(mode)
        local focused = mode == "exclusive" or mode == "overlay"
        SetNuiFocus(focused, focused)
        SetNuiFocusKeepInput(mode == "overlay")
    end)
