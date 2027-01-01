### <img align="left" width="104" height="104" hspace="14" src="materials/speditor/icon128.png" alt="GM:FM"> GM:FM — Garry's Mod Filmmaker

Сцены, анимация и кино внутри Garry's Mod — почти полный порт Source Filmmaker.
До b0.1 назывался SPeditor.

[![Steam Workshop](https://img.shields.io/endpoint.svg?url=https%3A%2F%2Fshieldsio-steam-workshop.jross.me%2F3817852435%2Fsubscriptions-text)](https://steamcommunity.com/sharedfiles/filedetails/?id=3817852435)

<br clear="left">

## Новое в форке — 1 января 2027

- **Риг для модели** — правый щелчок по объекту → Утилиты → Создать риг. У модели без костей (предмет, статуя)
  открывается окно с её видом: редактор сам расставляет кости по форме, как у человека или цепочкой, их
  можно двигать мышью, добавлять, удалять, переименовывать и править обе стороны зеркально. «Создать риг»
  ставит на место объекта такую же модель с костями: она гнётся, позируется, тянется за концы конечностей (IK)
  и анимируется. Файлы лежат в data/speditor/rigmodels; в сетевой игре такую модель видит только тот, кто её
  сделал. У модели со своим скелетом (зверь, робот, персонаж с необычными именами костей) редактор сам
  находит руки, ноги, таз, спину и голову и ставит на них ручки рига; всё можно поправить в списке.
- **Свои кости в готовом скелете** — Утилиты → Добавить свои кости: к скелету персонажа или зверя добавляются
  кости для хвоста, волос, плаща или ушей. Свои кости, физика, анимации, поза и ключи модели остаются. Часть
  модели, которая пойдёт за новыми костями, показана оранжевым, её размер меняет ползунок «Охват».
- **Составная модель** — один персонаж из многих моделей, как в Composite Bonemerge Tool: Окна → Составная
  модель, или правый щелчок по объекту → Утилиты → Составная модель. В окне — дерево частей (вложенность
  любая); модели добавляются из браузера, из сцены списком или щелчком. Часть либо сливает кости с той, на
  которой надета, либо крепится к её кости с местом, поворотом и масштабом. Цвет, скины, бодигруппы,
  материалы, лицо и глаза всех частей — в одном месте. Готовую сборку можно сохранить, создать снова или
  надеть на другого персонажа (data/speditor/composites).
- **Начало и конец анимации мышью** — ручки по краям линейки таймлайна: тяните конец, чтобы сделать
  анимацию длиннее или короче (ключи за концом сохраняются), начало — чтобы обрезать её спереди или
  добавить пустые кадры. Двойной или правый щелчок по ручке — ввести число; длина в кадрах есть и на панели.

**Исправлено:**

- у объединённых рэгдолов двигаются глаза надетого персонажа, а его лицо показывается в полную силу;
- кость без физики больше не остаётся повёрнутой на ключе, где поворота нет.

## Этот форк: инструменты самого Garry's Mod и новые эффекты

Форк [DikiyChuvak/GMFM](https://github.com/DikiyChuvak/GMFM). В колонке настроек редактора набора
анимаций (ASE) вместо ползунков GM:FM для глаз и лица — панели родных инструментов Garry's Mod, и к
ним добавлены новые инструменты для сцен.

### Инструменты Garry's Mod в ASE

- **Face Poser** — пресеты инструмента (те же файлы `settings/presets/face`, что в Sandbox), быстрые
  лица, Flex Scale (−5…5), Randomize, быстрый фильтр и группы мимики со своими Randomize / Clear;
- **Eye Poser** — 2D-площадка, косоглазие, размер глаз (`r_eyesize`), «смотреть в точку» (щелчок во
  вьюпорте), «смотреть на вас» и сброс взгляда;
- **Finger Poser** — при выделенной модели целиком рука выбирается кнопками «Правая / Левая» (у
  выделенной кости руки — её рука): пресеты инструмента (`settings/presets/finger`), картинка руки с
  суставами и ограничение осей (ползунок сгиба GM:FM остаётся);
- **Inflator** — щелчок (или удержание) по части тела во вьюпорте увеличивает её, Shift + щелчок —
  уменьшает, как левая / правая кнопка тулгана; и сброс всех размеров.

Тексты панелей — самого GMod (`#tool.faceposer.*` …), поэтому они на языке игры. Панели рисуются в
теме редактора и меняются вместе с ней. Ползунки SFM возвращаются снятием галочки **⚙ (шестерёнка
ASE) → Инструменты GMod вместо ползунков** или переменной `gmfm_gmod_posers 0` (1 — инструменты
GMod, по умолчанию). Код — `lua/speditor/cl_gmodposers.lua`.

### Добавлено раньше

- **Точки эффекта мышкой** — у эффекта с длиной (трассер, луч) во вьюпорте видны две точки: 1 —
  откуда он идёт, 2 — куда. Тянешь одну — двигается только она, вторая остаётся на месте, поворот и
  длина подстраиваются (гизмо двигает обе). Или «Поставить точку 1 / 2 щелчком», как тулганом
  (`lua/speditor/cl_fxpoints.lua`).
- **Добавить сцену к текущей** — страница «Сцена» → **Добавить к текущей** (или правый щелчок по
  сцене). Объекты другой сцены добавляются туда, где были сохранены, с прикреплениями и анимацией:
  ключами, процедурным движением, звуками, закладками, дорожками. При разной частоте кадров ключи
  пересчитываются, таймлайн удлиняется, если добавленная сцена длиннее. Склейки, FX-клипы, частота
  кадров, рабочая камера и окружение остаются от текущей сцены. Добавленные объекты выделены, всё
  слияние — один шаг отмены (`lua/speditor/cl_scenemerge.lua`).
- **Маскировка шпиона** — Эффекты → **Невидимость шпиона**: маскировка из Team Fortress 2 на любом
  объекте, встроенным в движок шейдером модели (`$cloakfactor`, `$cloakcolortint`,
  `$refractamount`): объект становится цветным силуэтом, сквозь который преломляется сцена, и
  исчезает. Объект выбирается выделением или щелчком; надетая одежда исчезает вместе с ним, а с
  «Вместе с прикреплёнными» — и прикреплённые предметы. Стили: маскировка шпиона, с мерцанием, со
  свечением; цвет — из образцов (красный и синий шпиона) или любой. **Невидимость** (0…1) ставится
  ключами или кнопками «Исчезнуть / Появиться / Мигнуть с этого кадра»; **Преломление** — сила
  искажения. Модели TF2 исчезают целиком, вместе с глазами. Видна во вьюпортах и на рендере,
  сохраняется со сценой (`lua/speditor/cl_cloak.lua`).
- **Декали** — Создать → **Создать декали…** (или «+» в ASE) открывает окно **Декали**, устроенное как
  окно эффектов: «Основные» (кровь, дыры от пуль, копоть, краска…), все наборы декалей игры
  (`scripts/decals_subrect.txt`, каждый раз случайный вариант), все материалы декалей по папкам, а
  также отдельно — декали каждого аддона и каждой подключённой игры (Team Fortress 2, Portal 2, Left
  4 Dead, Black Mesa…); поиск и картинка выбранной. Двойной щелчок, затем каждый щелчок по
  поверхности во вьюпорте ставит декаль (Esc — готово). На карте декаль лежит на стене или полу и
  поворачивается гизмо; на теле или предмете держится за кость и изгибается вместе с ним (такую
  повернуть нельзя — игра этого не умеет). **Размер**, «Другой вариант» (меняет картинку той же
  декали), «Появиться / Исчезнуть с этого кадра»; в сцене с анимацией новая декаль появляется с
  текущего кадра. Видна во вьюпортах и на рендере, сохраняется со сценой
  (`lua/speditor/cl_decals.lua`, до 256 декалей отдельно от эффектов).
- **Частицы других игр** — в окне эффектов раздел «Частицы других игр», по папке на каждую
  подключённую игру.
- **Смена материала** — Эффекты → **Смена материала**: объект переходит со своего материала на другой
  — **снизу вверх**, **сверху вниз**, **по стрелке эффекта** или **растворением** — со светящейся
  кромкой. Новый материал — из окна с материалами игры, по пути или «Взять с объекта щелчком…».
  **Переход** (0…1) ставится ключами или кнопками «Сменить / Вернуть с этого кадра»; цвет и ширина
  кромки настраиваются. Непрозрачный материал (хром, металл, кирпич) рисуется поверх объекта, и тень
  остаётся; пропускающий свет (стекло, силовое поле, каркас) заменяет старый полностью. Видна во
  вьюпортах и на рендере, сохраняется со сценой (`lua/speditor/cl_matfx.lua`).
- **Кривые и массив по ним**, как в Blender — Создать → **Кривая**: круг, линия, дуга, квадрат, волна,
  спираль или **Нарисовать щелчками…** (каждый щелчок по поверхности добавляет точку, Esc — готово).
  Кривая — один объект в списке со своим значком, её точки — внутри неё. Точки Безье с ручками:
  точку двигает гизмо, ручку тянешь мышкой (вторая зеркальна), есть «Ручки», «Сгладить точку»,
  «Добавить точку после этой»; точки ставятся на ключи, поэтому кривая может двигаться. У кривой:
  **Замкнутая**, **Добавить точки щелчками…**, **Видна на рендере** с толщиной и цветом (тогда она
  рисуется линией). **Массив по кривой**: объект выбирается щелчком во вьюпорте или в списке
  объектов, либо **Выбрать из списка…** (модель, свет или эффект); число **копий**, **Поворачивать
  по кривой**, **Сдвиг по кривой** (на ключах копии едут вдоль кривой). **Одинаково** — копии
  повторяют объект (позу, лицо, материал), редактируется только он; **Каждую отдельно** — копии
  становятся объектами сцены и меняются по одной (обратное переключение их убирает). Копии стоят на
  кривой так же, как объект на полу. Копии света и эффектов всегда настоящие объекты (нарисованный
  свет не светит), в режиме «Одинаково» они повторяют исходный. Сохраняется со сценой
  (`lua/speditor/cl_curves.lua`).
- **Дорожка «Липсинк»** — если у персонажа есть липсинк, на таймлайне под его «Лицом» появляется
  отдельная дорожка с ключами рта: эмоции остаются на «Лице» и не мешают речи. Ключи рта двигаются и
  удаляются сами по себе, дорожка раскрывается по движениям губ, правый щелчок → «Убрать липсинк
  этого персонажа». В сценах, сохранённых раньше, рот записан в ключи лица: примените липсинк к звуку
  ещё раз, и он перейдёт на свою дорожку (`saeditor/cl_saeditor_lipsync.lua`, `sv_saeditor.lua`).
- **Объединить рэгдолы** — правый щелчок по персонажу → Утилиты → **Объединить рэгдолы**: другие тела
  надеваются на него и гнутся вместе с ним (голова, броня, волосы, целый персонаж с тем же
  скелетом). Сразу все выделенные, одно из списка или щелчком; «Разъединить» снимает их обратно.
  Один шаг отмены, сохраняется со сценой (`lua/speditor/cl_merge.lua`).
- **Глаз и фотоаппарат в списке объектов**, как в Blender: у каждой строки два значка — виден ли
  объект во вьюпорте и виден ли на рендере, по отдельности (или в меню правого щелчка). Работает для
  моделей, света, частиц, декалей на карте, маскировки, смены материала и кривых; у камеры — только
  глаз. Дополнительный вьюпорт показывает кадр камеры, поэтому слушается фотоаппарата, как рендер.
  Надетое и присоединённое тело слушается своих значков, а не значков носителя;
  Shift + щелчок переключает объект вместе со всем надетым. Скрытый объект массива не убирает свои копии. Не разделяются декали на телах и эффекты,
  которые проигрываются сами (инструментов и Lua): их рисует движок. Сохраняется со сценой
  (`C.HideForPass` в `lua/speditor/cl_scene.lua`).
- **Видимость на таймлайне** — глаз и фотоаппарат можно переключать по кадрам. Включите «Автоключ» и
  щёлкните по значку, или щёлкните и сразу нажмите K, или правый щелчок по строке объекта на таймлайне →
  «Ключ видимости здесь». Появится дорожка «Видимость»: синяя полоса — виден во вьюпорте, оранжевая — на
  рендере; дальше каждый щелчок по значку ставит ключ на текущем кадре. Без ключей значок действует на
  весь таймлайн. Скрытое на рендере не показывает и проигрыватель вне редактора.
- **Где и как создавать объекты** — меню Создать → «Где и как создавать…» (и кнопка в браузере моделей):
  место — перед камерой на нужном расстоянии, щелчком во вьюпорте, рядом с выделенным (слева, справа,
  сверху, снизу, спереди, сзади) или в заданной точке, со сдвигом влево-вправо и вверх-вниз, при желании
  сразу на пол; поворот — к камере, как камера, как у выделенного, случайный или свои
  углы. Действует на модели, свет, эффекты и кривые.
- **Готовые движения с просмотром** — наведите курсор на движение в меню или на строку в окне «Импорт
  анимации модели», и окошко с моделью покажет его; персонаж в сцене не меняется до щелчка.
- **Части тела** — там же можно выбрать, что возьмёт анимацию: голова, туловище, руки, таз и перемещение,
  ноги (или готовые наборы). Остальное тело продолжает своё движение: персонаж идёт и машет рукой.
- **Центр модели следует за скелетом** — для персонажа без физики: анимация уводила скелет в сторону, а
  центр модели (гизмо, линия пути, всё присоединённое) оставался на месте. Переключатель — в окне
  «Импорт анимации модели» и в меню правого щелчка по объекту → Анимация; действует и на готовые ключи,
  картинка не меняется, выключение возвращает центр обратно. Когда персонаж приседает или падает, центр
  остаётся на полу под ним. «Двигать персонажа» при импорте теперь работает и без физики, а персонаж с
  выключенной физикой сохраняется, копируется и восстанавливается без неё, а не рэгдоллом
  (`centerTrack` в `saeditor/sv_saeditor.lua`).
- **Значки** — у декали, смены материала, маскировки и кривой в списке объектов свои значки.

Каждое изменение проходит через редактор как обычно: один шаг отмены, а с автоключом — ключ на
таймлайне.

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
