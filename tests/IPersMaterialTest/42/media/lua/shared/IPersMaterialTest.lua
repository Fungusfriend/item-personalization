-- Copyright (C) 2026 Fungusfriend
-- SPDX-License-Identifier: GPL-3.0-or-later

Events.OnGameBoot.Add(function()
    if not (ItemPersonalization and ItemPersonalization.setMaterials) then
        print("[IPersMaterialTest] Item Personalization 0.22.0 or later isn't loaded, so this test mod does nothing")
        return
    end
    ItemPersonalization.setMaterialsByTag("iperstest:plastic", "plastic")
    ItemPersonalization.setMaterials("IPersTest.Plate", "metal", "cloth")
    ItemPersonalization.blockByTag("iperstest:noweld", "weld")
    ItemPersonalization.block("IPersTest.Sticker", "all")
    -- Mistakes: each prints one line and changes nothing.
    ItemPersonalization.setMaterialsByTag("iperstest:missing", "plastic")
    ItemPersonalization.setMaterialsByTag("base:hasmetal", "plastic")
    ItemPersonalization.setMaterials("IPersTest.Radar", "wood")
end)
