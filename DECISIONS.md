# Decisions

Why RP Item Manipulation is the way it is: the reason, what was rejected, and who decided. What the mod does is in the
README. Decisions that apply to every Fungusfriend mod (licensing, layout, testing) are in
[pz-tools `DECISIONS.md`](https://github.com/Fungusfriend/pz-tools/blob/main/DECISIONS.md).

One entry per decision. Add new entries at the end. When a decision changes, add a new entry and mark the old one
superseded rather than editing it. "By" is "Fungusfriend" for Fungusfriend's own instructions. Entries up to
2026-12-08 were backfilled from a review of the work sessions; where the review gave no date, the range of possible
dates is shown.

A superseded entry gets a strikethrough on its heading and, as its first line, a **Status:** line saying when and by
what it was superseded, with a link. Don't otherwise change the heading: GitHub builds the anchor from the heading
text, so an emoji or added word would break links to the entry.

```markdown
### ~~Old decision~~

- **Status:** ❌ Superseded 2026-12-08 by [New decision](#new-decision).
- **Date:** ...
```

---

### Rename and carve

- **Date:** 2026-12-07
- **Decision:** Players can rename any item, and carve onto items either as an image description ("Engraved with …") or
  as text ("Engraving: …").
- **Reason:** This enables creative use of items and personalization of items.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Only hard goods can be carved

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Carving is limited to hard goods.
- **Reason:** Realism.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Carving tools

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Sharp knives, awls and screwdrivers, chisels, and dull knives can carve.
- **Reason:** RP features should be highly accessible, and all of these make at least some sense.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Three carvings per item

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** An item holds up to 3 carvings. A carving can be scratched out, but it keeps its slot.
- **Reason:** Many carvings would make an item's tooltip too long, and it may be unrealistic for small items to have
  many carvings.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Carving is a timed action with XP

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Carving is a timed action and gives Carving XP.
- **Reason:** Realistic, fun, and rewarding. Carving sometimes uses resources, so it should carry rewards.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Carving can cost condition

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Carving can lower the item's condition. Carving and Maintenance skill lower the chance. A dull knife is
  slower and riskier.
- **Reason:** Realistic, and it rewards skilled carvers.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Sandbox options control the details

- **Date:** Not recorded (2026-12-07 to 2026-12-08)
- **Decision:** Sandbox options control the details of carving.
- **Reason:** Server owners and single player players may wish to tweak things.
- **Rejected:** None recorded.
- **By:** Fungusfriend, answering Claude's question

### Embroidery with needle and thread

- **Date:** 2026-12-10
- **Decision:** Alongside carving, players can embroider text or images onto an item with a needle and thread.
- **Reason:** Another realistic way to customize items.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### Embroidery on all clothing, fabric and soft goods

- **Date:** 2026-12-10
- **Decision:** Every clothing item, fabric items and soft goods can be embroidered.
- **Reason:** Most clothing items, including hard hats, have at least some soft parts (such as the strap), so they can
  realistically be embroidered.
- **Rejected:** Only items with a vanilla FabricType (excludes shoes and hard hats); FabricType items plus a list of
  soft goods without all clothing; all clothing and bags only.
- **By:** Fungusfriend, answering Claude's question

### One thread per embroidery

- **Date:** 2026-12-10
- **Decision:** Each embroidery uses one use of thread.
- **Reason:** This keeps things simple and avoids situations where a long embroidery is rejected because the player
  doesn't have enough thread.
- **Rejected:** Thread use scaling with text length; no thread used.
- **By:** Fungusfriend, answering Claude's question

### Unpicking removes embroidery and frees its slot

- **Date:** 2026-12-10
- **Decision:** Embroidery can be unpicked; the line is removed and its slot freed. Embroideries share the 3-per-item
  limit.
- **Reason:** Realistic and convenient mod behavior.
- **Rejected:** Unpicking that leaves a mark and keeps the slot (like Scratch Out); no removal.
- **By:** Fungusfriend, answering Claude's question

### Embroidery wording, Tailoring XP, no condition loss

- **Date:** 2026-12-10
- **Decision:** Tooltip lines read "Embroidered with …" and "Embroidery: …". Embroidery gives Tailoring XP, and
  Tailoring speeds it up. It never costs the item condition.
- **Reason:** Consistent with Carving. Patching never wears the needle anyway, and many soft goods don't have a
  meaningful condition. The only way condition could apply to clothing is via holes, and embroideries don't apply
  to specific clothing parts, so there's no realistic way to choose where a hole would be.
- **Rejected:** The same with a small chance of condition loss, lowered by Tailoring.
- **By:** Fungusfriend, answering Claude's question

### Unpicking with knives, scissors and the like

- **Date:** 2026-12-10
- **Decision:** Besides a sewing needle, scissors, razors, sharp knives and awls can unpick embroidery. Embroidering
  still needs a needle.
- **Reason:** Makes the actions accessible and realistic.
- **Rejected:** None recorded.
- **By:** Fungusfriend

### No Clothing/Armor Workshop tag

- **Date:** 2026-12-10
- **Decision:** The Workshop page doesn't use the `Clothing/Armor` tag.
- **Reason:** That tag implies the mod adds or changes the way clothing or armor works, which this mod doesn't. The
  focus is on personalization of items.
- **Rejected:** Tagging `Clothing/Armor` because embroidery applies to clothing.
- **By:** Fungusfriend

### Personalization slots and length

- **Date:** 2026-12-10
- **Decision:** The shared per-item limit is the sandbox option "Personalization slots", and the text limit is
  "Personalization length", covering carving and embroidery. Their internal names follow
  (`PersonalizationSlots`, `PersonalizationLength`).
- **Reason:** More personalization types may be added. The internal names could change without migrating settings
  because the mod isn't published yet, so no server has them customized.
- **Rejected:** "Carvings or embroideries per item" and "Carving and embroidery length"; keeping the old internal
  names `MaxCarvings` and `MaxEngravingLength`.
- **By:** Fungusfriend
