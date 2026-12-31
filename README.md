# Web of Destiny

**Original 3D open-world web-swinging superhero action adventure** built for **Godot 4.8 Stable** (GDScript, Mobile renderer, Android target).

## Highlights
- **Real physics-based web swinging** (`scripts/physics/swing_physics.gd`, `scripts/web/web_attachment.gd`): spatial elevated ray scoring, gravity, radial tension constraint, tangential momentum preservation, directional swing pumping, continuous airborne reattachment, release momentum jump boost, dive-to-swing conversion, web zip, and toggleable 3D debug force vectors.
- **Wall crawling & wall running** (`scripts/physics/wall_movement.gd`): horizontal, vertical, and underground ceiling crawling with smooth surface-normal orientation alignment.
- **Seamless 5-area Helios Bay city** (`scripts/city/city_generator.gd`): Downtown & Helios Spire landmark, Harborview Residential, Foundry Industrial, Verdant Park, and Underground Passages / Hidden Chrysalis Lab / Rooftop Hideout.
- **Dynamic world systems**: Procedural PBR window/facade/road/grass textures, day/night cycle, fog/rain weather, pooled ambient vehicles & pedestrians, procedural Web/SFX/wind/city/music synthesizer (`AudioManager`).
- **5-Chapter original story campaign (15 playable missions)**: Featuring Vesper, Maya Lin, Capt. Hale, Dr. Henrik Vance, and 4 original multi-phase bosses (**Strider-09**, **Bastion**, **Vexra**, **Monarch Prime**), plus city emergencies, time-trial courses, 12 Data Shards, and 4 secret areas.
- **Progression & 3D suit customization**: 12 upgrades across Web / Physical / Special branches with real gameplay multipliers, and 6 original unlockable suits applied live to the articulated 3D character and rotating preview viewport.
- **Android touch HUD**: Multi-touch virtual joystick, non-overlapping action buttons (`SWING`, `JUMP`, `ZIP`, `HIT`, `DODGE`, `PULSE`, `DIVE`), camera drag orbit, customizable scale/opacity/offset, and minimal HUD mode.
- **Persistent safe saving**: Atomic temp-file write + verification + `.bak` backup rotation (`SaveManager`), auto-saving on Android background pause.

See [BUILD_AND_INSTALL.md](BUILD_AND_INSTALL.md) and [TESTING_REPORT.md](TESTING_REPORT.md).
