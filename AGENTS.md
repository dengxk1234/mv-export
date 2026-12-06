# Project Rules: NOIP 2025/2026 Narrative MV (Godot 4)

## 1. Core Architecture & Determinism (Strict)
- **Target Engine**: Godot 4 (Forward+, 1920x1080, MSAA 4x, Glow enabled).
- **Pure-Function Timeline Law**: Every visual state—camera transform/DOF, directional/lamp light color & energy, `Mat_KeyHeat` emission, `Pencil_Obj` motion, `SukaSuka_Book` glow, SubViewport UI states, Chtholly pierced/shattered states, `Blade_Shards` scatter transforms, and lyric highlights—MUST be a deterministic pure function of global time `t` (float, seconds) via `apply_state(t: float)`.
- **No Frame Accumulation**: Never accumulate animation state via `_process(delta)` increments (e.g., `pos += vel * delta`). Scrubbing the timeline bar backward/forward or rendering via `--write-movie --fixed-fps 60` must yield pixel-identical frames for the same `t`.
- **Preview vs. Movie Export**:
  - Normal run: Play `assets/song.mp3` with a minimal bottom HUD (play/pause + scrubbable seek bar).
  - Movie Maker run (detect `--write-movie` in `OS.get_cmdline_args()` or `OS.get_cmdline_user_args()`): Hide debug/seek HUD automatically, advance `t` strictly by `1.0 / 60.0` per frame, and call `get_tree().quit()` once `t` exceeds song duration + 1.0s.

## 2. Modularity (Keep `.tscn` Decoupled)
Do not cram all UI nodes into `MainMV.tscn`. Split into clean sub-scenes so each module can be edited independently:
- `scenes/MainMV.tscn` + `scripts/mv_director.gd`: Master 3D stage, dual-world switching, camera & light timeline, global `t` driver.
- `scenes/ScreenUI.tscn` + `scripts/screen_ui.gd`: 1920x1080 SubViewport UI for `Monitor_Screen`.
- `scenes/PaperUI.tscn` + `scripts/paper_ui.gd`: 1024x1448 SubViewport UI for `Draft_Paper`.
- `scenes/BlackboardUI.tscn` + `scripts/blackboard_ui.gd`: 1280x720 SubViewport UI for `Blackboard_Screen`.
- `scenes/FlashbackScenes.tscn` + `scripts/flashback_scenes.gd`: Pre-Chorus 3-stage warm 3D isolated SubViewport memories (strictly `UPDATE_DISABLED` outside `47.59..52.19`).
- `scenes/FilmstripMontage.tscn` + `scripts/filmstrip_montage.gd`: Verse 2 2.35:1 scrolling 35mm filmstrip with 4 isolated 640x360 real-time 3D SubViewports (`UPDATE_DISABLED` outside `120.41..133.80`).
- `scenes/HeartScene.tscn` + `scripts/heart_scene.gd`: Chorus 1 & Chorus 2 isolated 1920x1080 3D crystal-heart SubViewport (`UPDATE_DISABLED` outside `56.25..62.38` and `176.25..182.38`).
- `scenes/ClimaxOverlay.tscn`: ODT text panels, hex shield shader, and Chtholly red-black `Label3D` setup.
- `scenes/LyricHUD.tscn` + `scripts/lyric_hud.gd`: Bottom char-level synced subtitles reading `assets/mv_lyrics_aligned_chars.json`.

## 3. Verified Asset & Node Registry (Do Not Rename or Hallucinate)
- **Audio & Data**:
  - `assets/song.mp3`
  - `assets/mv_lyrics_aligned_chars.json`
  - `assets/web_refs/noi_2025_cutoff.json`
  - `assets/web_refs/luogu_P14635.md`
  - `assets/textures/sukasuka_cover.jpg` (enable mipmaps & anisotropic filtering)
- **`assets/models/lab_scene.glb` Nodes**:
  - `Lab_Room`, `Lab_Window` (truly hollow blinds for sunlight projection), `Lab_Desk`
  - `Monitor_Body`, `Monitor_Screen` (`Mat_Screen`)
  - `Keyboard_Base`, `Key_Glow_Layer` (`Mat_KeyHeat`)
  - `Mouse_Pad`, `Mouse_Obj`
  - `Draft_Paper` (`Mat_DraftPaper`), `Pencil_Obj` (default upright in glb; lay flat in code except during Verse 2 stabbing)
  - `Desk_Lamp` (`Mat_LampGlow`), `SukaSuka_Book` (`Mat_BookCover`)
  - `Blackboard_Screen` (`Mat_Blackboard`, on the back wall behind the seat)
- **`assets/models/chtholly_climax.glb` Nodes**:
  - Silhouette body mesh, `Blade_Intact`, and `Blade_Shards` containing `Blade_Shard_01`..`N`.
  - Note: `Blade_Intact` passes through the silhouette torso; mount slightly offset parallel white-background 3D text panels in front of the blade for the ODT problem constraints so the torso never clips the text.

## 4. Fonts & Verification Loop
- **4-Role Font Pool (`assets/fonts/`)**: Standalone `.otf`/`.ttf` files only (never use Thin/Light weights or `.ttc` collections), never rely on Godot's built-in font for Chinese text:
  - `ui_regular` / `ui_bold`: `SourceHanSansCN-Regular.otf` / `SourceHanSansCN-Bold.otf` (Project default Theme, `ScreenUI` web/OS interfaces, HUD, ODT panels).
  - `serif_bold`: `SourceHanSerifCN-SemiBold.otf` / `SourceHanSerifCN-Bold.otf` (`LyricHUD` cinema subtitles, Chtholly red-black `Label3D`, inner monologue captions).
  - `code_mono`: `JetBrainsMono-Medium.ttf` via `code_font.tres` (`main.cpp` editor, judge/compile logs, 3D complexity code matrices).
  - `handwriting`: `LXGWWenKai-Regular.ttf` / `LXGWWenKai-Medium.ttf` (`PaperUI` draft derivations & `107` mark, `BlackboardUI` chalk writing).
- **Mandatory CLI Check**: After editing `.tscn` or `.gd` files, always run `godot --headless --import --quit` (and `--check-only` on modified scripts if needed) to confirm zero parse errors, zero missing resource paths, and clean scene loading before reporting done.