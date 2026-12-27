EKSPRES RAJANG LOGISTICS - DELIVERY SIGNBOARD PACK

CONTENTS
- DeliverySignboard.tscn
- DeliverySignboard.gd
- sign_medicine.png
- sign_food.png
- sign_supplies.png

INSTALL
1. Copy the whole folder "DeliverySignboard_Pack" into your Godot project's res:// root.
2. Open DeliverySignboard.tscn once in Godot.
3. For each destination building, instance DeliverySignboard.tscn as a child.
4. Select the DeliverySignboard instance and set Cargo Type in the Inspector.
5. Adjust its local Position so it appears above the roof. Default position is (0, -100).
6. Keep the existing DeliveryPoint Marker2D in place. Do not move or rename it.

CARGO ASSIGNMENTS

LEVEL 1 - LOW WATER
- Buildings/BLevel1/Longhouse 1（Level 1） -> Medicine (Sarikei)
- Buildings/BLevel1/Longhouse 2（Level 1） -> Food (Bintangor)
- Buildings/BLevel1/StiltHouse/Longhouse 3（Level 1） -> Supplies (Sibu)

LEVEL 2 - HIGH WATER
- Buildings/BLevel2/Longhouse 1（Level 2） -> Medicine (Kannowit)
- Buildings/BLevel2/Longhouse 2（Level 2） -> Food (Song 1)
- Buildings/BLevel2/Longhouse 3 (Level 2) -> Supplies (Song 2)

LEVEL 3 - STORM
- Buildings/BLevel3/Longhouse 1（Level 3） -> Medicine (Kapit)
- Buildings/BLevel3/Longhouse 2（Level 3） -> Food (Jeram Pelagus)
- Buildings/BLevel3/Longhouse 3（Level 3） -> Supplies (Belaga)

NOTES
- The sign artwork includes the cargo icon. The Label writes the cargo name on the blank panel.
- The same three sprites are reused across all 9 buildings.
- The sign remains visible; it does not affect delivery detection or collision.
- If the label does not sit in the blank panel perfectly, adjust CargoLabel offsets in DeliverySignboard.tscn.
- If the sign is too large/small, change sign_scale in the Inspector (default 0.15).
