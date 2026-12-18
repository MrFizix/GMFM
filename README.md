### <img align="left" width="104" height="104" hspace="14" src="materials/speditor/icon128.png" alt="GM:FM"> GM:FM — Garry's Mod Filmmaker

Scenes, animation and film inside Garry's Mod — close to a full port of Source Filmmaker.
Called SPeditor until b0.1.

[![Steam Workshop](https://img.shields.io/endpoint.svg?url=https%3A%2F%2Fshieldsio-steam-workshop.jross.me%2F3817852435%2Fsubscriptions-text)](https://steamcommunity.com/sharedfiles/filedetails/?id=3817852435)

<br clear="left">

## This fork: Garry's Mod's own Poser tools in the Animation Set Editor

In this fork the control column of the Animation Set Editor shows the panels of Garry's Mod's own
Poser tools instead of GM:FM's sliders for the eyes and the face:

- **Face Poser** — the tool's presets (the same `settings/presets/face` files as Sandbox), the quick
  faces, Flex Scale (−5…5), Randomize, the quick filter, and the flex groups with their own
  Randomize / Clear;
- **Eye Poser** — the 2D pad, Strabismus, eye size (`r_eyesize`), "Make eyes look at a specific
  point" (a click in the viewport), "Make eyes look at you" and "Reset eye position";
- **Finger Poser** — with the whole model selected, choose the hand with the Right / Left hand
  buttons (a selected hand bone shows its own hand): the tool's presets
  (`settings/presets/finger`), the hand picture with its joints and Restrict Axis (GM:FM's curl
  slider stays);
- **Inflator** — a click (or a held click) on a body part in the viewport makes it bigger,
  Shift + click smaller, as the tool gun's left / right click; and resetting every scale;
- **the points of an effect** — an effect with a Length (a tracer, a beam) shows its two points in
  the viewport: 1 where it starts, 2 where it goes. Drag one with the mouse and only it moves —
  the other stays, the turn and the Length follow (the gizmo still moves both). Or put a point
  where you click, as with the tool gun: "Put point 1 / point 2 with a click" in the effect's
  controls (`lua/speditor/cl_fxpoints.lua`);
- **adding a scene to the current one** — Scene page → **Add to current** (or a right click on a
  scene in the list). Loading replaces the scene; this keeps it and adds the objects of the other
  one where they were saved, with their attachments and their animation: keys, procedural motion,
  sounds, bookmarks, tracks and map movers. When the two scenes have different frame rates, the
  added keys are moved to the current one, and the timeline grows if the added scene is longer.
  The camera cuts, the FX clips of the timeline, the frame rate, the work camera and the
  environment stay the current scene's (cuts and FX clips come from the added scene only when the
  current one has none). The added objects come selected, to be moved together; the whole merge is
  one undo step (`lua/speditor/cl_scenemerge.lua`; the server part is in `sv_persistence.lua` and
  `saeditor/sv_saeditor.lua`);
- **a spy's invisibility** — Effects → **Spy invisibility**: the spy cloak of Team Fortress 2 on
  any object. It is the cloak built into the engine's model shader (VertexLitGeneric:
  `$cloakfactor`, `$cloakcolortint`, `$refractamount`), put on copies of the object's materials:
  the object turns into a tinted silhouette through which the scene behind is seen, bent, and
  then it is gone. Select the object first (or choose it later with "Choose the object with a
  click…"); its worn clothes vanish with it, and with "With the objects attached to it" also the
  props attached to it. Three styles: Spy cloak, Cloak with flicker, Cloak with a glow; the tint
  from the swatches (the spy's red and blue first) or "Another colour…".
  **Invisibility** (0…1) is how far it is gone — key it as any slider, or with the buttons
  "Vanish / Appear / Flicker from this frame", which put the keys from the playhead for the
  **Transition** time. **Refraction** sets how strongly the scene behind is bent (1 — as the
  spy's). Team Fortress 2 models vanish whole, their eyes included: the proxies their materials
  drive the cloak with (`spy_invis`, built into the game) are left off the copies. Parts the
  shader cannot cloak (the eyes and teeth of other models) are left out past the middle. It shows in the
  viewports and on the render; in the editor a selected invisible object stays faintly visible, so
  it can be found. Saved with the scene (`lua/speditor/cl_cloak.lua`);
- **decals** — Create → **Create decals…** (or + in the Animation Set Editor) opens the window
  **Decals**, built like the Effects window: "Common" (blood, bullet holes, scorch, paint…), every
  decal set of the game (`scripts/decals_subrect.txt`, a random variant each time) and every decal
  material, folder by folder (`materials/decals`), and apart: the decals of each addon and of each
  other mounted game (Team Fortress 2, Portal 2, Left 4 Dead, Black Mesa…), with a search and a
  picture of the chosen one. (The Effects window likewise lists **Particles of other games**, a
  folder per mounted game.) A double click (or "Put with clicks"), then each click on a surface in the viewport puts one (Esc — done).
  On the map it lies on the wall or floor; on a body or a prop it holds to the bone it lies on and
  bends with it. Each decal is an effect of the scene: it lies where the arrow of its effect meets
  a surface (drag the effect to move it, or "Put it again with a click…"; turning it with the
  gizmo turns a decal on the map; one on a body keeps its turn — the game cannot turn those), **Size** scales it,
  "Another variant" takes another picture of the same kind, and "Appear / Vanish from this frame"
  key when it is there. In a scene with animation a new decal appears at the playhead. The game's
  decals are drawn by the engine, so they show in the viewports and on the render, lit by the map;
  saved with the scene (`lua/speditor/cl_decals.lua`; up to 256 decals, apart from the effects);
- **change of material** — Effects → **Change of material**: an object goes over from its own
  material to another one — **From the feet up**, **From the head down**, **Along the arrow of the
  effect** or **Dissolve** — with a glowing edge where the new material comes. Select the object
  first (or choose it with a click); its worn clothes change with it, and with "With the objects
  attached to it" the props attached to it. The new material comes from a window of the game's
  materials (those of the sandbox's Material tool and more), any material by its path, or "Take it
  from an object with a click…". **Change** (0…1) is how far it has gone — key it, or use
  "Change / Change back from this frame" for the **Transition** time; the colour and width of the
  edge are set apart. An opaque new material (chrome, metal, brick) is drawn over the object, which
  keeps its shadow; one that lets light through (glass, a force field, the wireframe) replaces it.
  It shows in the viewports and on the render; saved with the scene (`lua/speditor/cl_matfx.lua`).

Every change goes through the editor as before: one undo step, and with auto key on, a key on the
timeline. The texts are GMod's own (`#tool.faceposer.*`, …), so they are in the game's language.
The panels are drawn in the editor's theme (its skin, colours and fonts, as GM:FM's own sections),
and follow a change of the theme.
The SFM sliders come back by unticking **⚙ (the ASE gear) → GMod tools instead of sliders**, or
with the console variable `gmfm_gmod_posers 0` (1 — the GMod tools, the default). The code is in
`lua/speditor/cl_gmodposers.lua`.

## About GM:FM

*The whole source code of GM:FM is open under the MIT license. Fork it, or dig into it if you
are an enthusiast. Changes from other developers may get into the Workshop version (always
credited) — message me on Steam first so I can look at what you have changed. The Simplified
Chinese translation is by [fugui9527121](https://github.com/fugui9527121) — thank you!*

This repository is the **full source code** of GM:FM — the addon, its gamemode, shaders and
tools. Release **r1.2.3** is the current version; **r1.2.2** is the previous one, and both are
described below. How to use the editor is explained inside the game: **Help → How to use**
(illustrated guides with live demonstrations).

## Changes and fixes (r1.2.3)

Release r1.2.3 collects the fixes made after r1.2.2.

**Attached objects and undo**

- A child attached to an object that is then deleted comes back attached at the same place on its
  parent when the deletion is undone with Ctrl+Z, even if the child was deleted too.

**Ghosts**

- Ghosts have an opacity setting: right-click the ghost button on the timeline for the slider
  (`gmfm_ghost_alpha`, 5–100%). The chosen opacity is kept between sessions.

**BVH**

- BVH on a ragdoll no longer turns the whole pose 90° to the side: the character faces where the
  take faces, and the head and eyes look forward. BVH import is still experimental.
- The BVH importer accepts RGB MoCap exports (generic/Blender SMPL-52 and 3ds Max Biped) and
  checks them strictly; on a foreign skeleton it keeps the existing manual bone map.

**Timeline and shots**

- The timeline toolbar wraps its buttons into a second row on narrow windows, so the shot, key
  and render buttons stay visible on smaller monitors and unusual aspect ratios.
- Split the shot at the playhead now cuts at the playhead instead of at the old first cut, and
  the first camera cut is anchored at frame 0 so shots, trimming and deleting match playback.

**Move gizmo**

- Move mode has the orange outer ring again: drag it to slide the object freely in the screen
  plane, as in SFM (the white centre ball still works the same way).

**Materials**

- Replacing a material in Object properties accepts a raw `.vtf` path (with or without the
  `materials/` prefix): it uses the material (`.vmt`) with the same name next to it, as SFM's
  Replacement Materials do. A texture without a `.vmt` there is refused with a message.

**Video**

- A rendered AVI is named `<name>.avi.dat` because the game does not let the editor write
  `.avi` directly. VLC plays it as it is; remove `.dat` from the name for other players.

## Changes and fixes (r1.2.2)

Release r1.2.2 collects the fixes and features made after r1.2.1.

**BVH and the ragdoll**

- BVH import is more stable: a character switched between a ragdoll and a model posed by bones
  stays on the floor, the new ragdoll receives the pose even before its bone names arrive on the
  client, and an imported BVH keeps the feet at the height the model was placed at. BVH import
  remains experimental.
- Physics off / on no longer lifts the character by the height of the pelvis and keeps the
  whole-model scale.

**Render**

- The AlphaShot cut-out can be filled with one colour or a palette of two to four colours,
  blended vertically, horizontally or diagonally; the preview shows the result.
- A picture can be saved as PNG, JPEG or a Steam screenshot. The Steam screenshot waits for the
  freshly written picture to load, so it is no longer tiled or noisy.
- A Defaults button in the Render window resets every picture and animation render setting; the
  camera, its effects and the scene are not changed.
- The background controls appear on the first choice of Colour or Palette, and palette swatches
  update when their values change.

**Interface**

- Notifications during a render are forced to the bottom-right corner; Interface settings →
  Notifications has a 2×2 grid for choosing any of the four corners.
- The model and effect pickers stay floating; viewports no longer rise above tool windows,
  double-click does not maximize dock windows, and the BVH windows resize like normal windows.

**Model browser**

- Spawn lists follow the Q menu hierarchy and icons: Half-Life 2, Team Fortress 2,
  Counter-Strike: Source, Builder, Garry's Mod, Comic Props and Construction Props with their
  subfolders. Mounted games use their real game icons, while the Games category keeps the
  joystick.

**Effects and faces**

- Effect properties have a direct Play in the animation link and note that .pcf particle systems
  cannot be resized in GMod.
- The face controls note the engine's 96 flex-controller limit; SFM's 128 flex controllers are
  not available in GMod.

## Changes and fixes (r1.2.1)

Release r1.2.1 fixes what was reported after r1.2.

**Attached objects keep their motion when detached**

- A key of an object held in a hand or at a bone takes the place the parent's last move gave it,
  not the place from the tick before: a weapon keyed right after the hand was posed no longer
  lags behind it.
- "Detach, keeping the motion" writes the sampled path as free keys even when older keys still say
  the object is attached: the object stays detached and follows the path the hand gave it.

**Materials do not leak backwards**

- A submaterial or a whole material keyed at a later frame no longer shows before its key on the
  first pass or in the first poster: a key clears the slots of its track that it does not set,
  while slots no key touches keep what another tool put there.
- A direct Material / SubMaterial tool change is taken by the next key and no longer keeps the
  next key from clearing its slots.

**BVH mocap moves the model**

- A ragdoll gets keys of its physics bodies from a BVH file, not bone offsets: the model no
  longer stays in its T-pose and its eyes keep their shape. The units and the up axis of the
  file are converted on import.
- A bone key of a hand or foot in the move mode holds its IK chain too: the first position key
  keeps its pose, and the limb plays as it does in the Graph editor.

**One picture render**

- The Picture tab of the Render window is the progressive render now (experimental): the passes refine the
  smoothing, the depth of field and the soft shadows, the same button stops the render, and Save
  writes the picture at any pass. Autosave, render elements and blur are in the same tab. The
  separate Poster window and its File menu item are gone; the render queue uses the same tab.
- Transparent background (PNG) now makes a real transparent picture: the AlphaShot method draws
  the map black in one picture and white in the other and turns the difference into the alpha
  channel, so the object keeps its edges with no background around it. It is a one-shot PNG;
  progressive passes, depth of field, render elements and the engine frame are not applied.
- The transparent background has edge cutoff, edge softness and clean edge colour, and the
  Render window preview shows the result over a checkerboard. It is still-picture only: an
  animation always has an opaque background. With the Steam screenshot format the transparent
  PNG is saved and the Steam screenshot is taken over black.
- The two viewports have separate Render look switches and, in each gear menu, a Buttons list that
  chooses which helper buttons that viewport shows.

**The built-in player shows the render look without smearing**

- The player's render-look frame is drawn into a texture of its own: while an animation plays it
  no longer floats or doubles. With the render look off nothing changes.

**Scene faces keep the expression that was set**

- A scene saves every face slider that differs from the model's own rest, including the middle
  of a two-sided TF2 slider (0). Before, those sliders were left out and the crooked
  bottom-of-range face came back after loading. Older scenes open with the rest face, and
  pending face edits are sent before the scene is written.

**Undo of Break into pieces restores the object**

- Undo after Break into pieces brings the original prop back visible, with its colour, material
  and look, not only its keys; redo hides it again and brings the pieces back.

**Scenes open on the frame they were saved at**

- A scene saves its playhead and restores it with the pose, attached objects included; older
  scenes open on frame 0. The influence of a look-at is saved too, so a camera no longer turns all
  the way to its target after loading.

## Changes and fixes (r1.2)

Release r1.2 is a hotfix for the problems reported after r1.1 and the Garry's Mod update.

**The engine frame renders again**

- After the update the game draws `PostRender` after VGUI, and the "engine frame" (`gmfm_render_engine 1`,
  for Workshop shaders) was taken there: the preview and the poster showed the editor windows
  inside the picture. The frame is now taken in `PostDrawEffects`, after the scene and the engine's
  effects and before the HUD and the interface; a frame that could not be taken is dropped instead
  of showing the windows.

**Faces keep the model's own rest**

- A spawn, a key and Reset face no longer put every flex slider at the middle. A TF2 mercenary's
  two-sided sliders rest at the bottom of their range, and the middle bent the face; faces work
  again, not only blink. The rest is remembered per model (`S.StoreFlexHome`), face keys leave the
  sliders they do not hold there, and the old "unset face" clean-up no longer drops them.

**Objects can be moved through everything**

- While an object is dragged (a gizmo, a key, playback) it no longer collides with the world,
  other props or the player: it passes through and gets its own collision group back a quarter of
  a second after the last move.

**Ghosts show the key's pose**

- A ghost now draws the bones of its key as well: a `prop_dynamic`'s pose and a ragdoll's fingers,
  not only where the object stood. The Bone keys and ghosts guide states when ghosts appear: the
  selected object, keys before and after the playhead, paused, in the Motion Editor.

### Run it from the source

1. Unsubscribe from GM:FM on the Workshop (two copies of the addon would clash).
2. Clone or unpack this repository into `garrysmod/addons/speditor` — the folder **must** be
   called `speditor` (the shader folder and the theme folder are looked for there).
3. Start Garry's Mod. Sandbox: C menu → GM:FM, or `gmfm_toggle`. The gamemode: Start New Game
   → gamemode **GM:FM**.

Lua autorefresh works for the files in `lua/`; a new file is picked up after
`lua/autorun/speditor_init.lua` is touched.

### What is where

| Path | What |
|---|---|
| `lua/autorun/speditor_init.lua` | loads everything: the lists `SHARED`, `SERVER_FILES`, `CLIENT_FILES` |
| `lua/speditor/sh_*.lua` | shared: settings (`sh_config`), languages (`sh_lang`), errors and reports, components |
| `lua/speditor/sv_*.lua` | server: objects, scenes, adopting map objects, PAC3, the Environment, the gamemode |
| `lua/speditor/cl_*.lua` | client: camera, gizmo, IK, rig, render (`cl_render`, `cl_export`, `cl_ssao`, `cl_postfx`), lights, effects, the whole interface (`cl_ui_*`), guides |
| `lua/speditor/saeditor/` | SAeditor — the animation component: tracks and keys, timeline, graph editor, sounds and lip sync, recorder, video |
| `lua/speditor/skins/` | Derma skins of the themes (GM:FM UI is `sfm.lua`) |
| `lua/entities/` | the editor's lights, cameras and effects |
| `gamemodes/gmfm/` | the GM:FM gamemode |
| `materials/`, `sound/`, `data_static/` | pictures, interface sounds, example scenes |
| `shaders_src/` → `shaders/fxc/` | HLSL sources of the SSAO, grain and colour correction shaders and their compiled `.vcs` (`shaders_src/build_vcs.py`; compile with `fxc /T ps_2_b`) |
| `tools/` | `build_gma.py` (the Workshop package), picture generators |

### Build the Workshop package

`python3 tools/build_gma.py out.gma` — writes the GMA itself (the game's Linux `gmad` refuses
`shaders/fxc/*.vcs`), skipping what `addon.json` → `ignore` lists.

### Bug reports and ideas

Changes
that get into the Workshop version are credited by name. Bugs and ideas: the
[issues](https://github.com/DikiyChuvak/GMFM/issues) or the
[Workshop discussions](https://steamcommunity.com/workshop/filedetails/discussion/3817852435/567048683131023614/).

## License

GM:FM's own code and content: [MIT](LICENSE). The bundled skins, sounds and Source Filmmaker
pictures of other authors keep their own terms: [THIRD_PARTY.md](THIRD_PARTY.md).
