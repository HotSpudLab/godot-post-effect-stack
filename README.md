# Post Effect Stack

Formerly "Post Effect Resource".

**Upgrading from 0.2.x? Do not install over the old files.** Bundled effects, scenes and demos have moved. [Prepare a copy of your project](#migrating-from-an-older-version) while the old version still works, especially if you edited bundled presets or use binary resources.

For Godot 4.7 and 4.8. Stack multiple post-processing effects by arranging them in a `.tres` array — applied in order, with no manual intermediate buffer management. Uses `CompositorEffect` on Forward+, and a `CanvasLayer` path on Mobile/Compatibility, from the same effect definitions. See [What it can't do](#what-it-cant-do) for the Mobile and MSAA constraints before choosing a path.

This addon is a post-processing foundation for shaping the rendered image. Its runtime safely stacks effects in order (`EffectStackResource` / `EffectStackRunner`). The bundled effects include the `BasicAdjust` Core Utility and general/example effects for building looks. It is not a PBR, physical-camera, or advanced colour-grading tool.

- Supported versions: Godot 4.7 through 4.7.2 and Godot 4.8. The 0.3.0 migration checks cover 4.7.2 and 4.8. Earlier 4.7.x support carries over from 0.2.x.
- License: MIT
- `CompositorEffect` is documented as Experimental. Its introduction predates this release; future API compatibility is not guaranteed

---

## What it can't do

- Automatic switching between the compute and canvas paths is **not implemented**. You must choose the path manually
- The compute path targets **Forward+**. On the Mobile renderer it does not apply (see below); on `Compatibility`, `CompositorEffect` does not exist at all. Use the canvas path for both
- `Outline` requires a depth buffer, so there's no canvas (Mobile/Compatibility) fallback
- `Bloom`'s canvas version is a single-pass approximation and won't exactly match the compute version
- With **MSAA 3D enabled**, only the `POST_TRANSPARENT` callback stage applies. That is this addon's default, so the out-of-the-box setup is unaffected — but a custom `effect_callback_type` will silently do nothing
- With MSAA 3D enabled, `Outline`'s edges thin out and break into dashes as the MSAA level rises

### Measured behaviour behind those last three points

These are engine-side behaviours, not something this addon can work around. Both are open
upstream issues that have persisted across several releases, so they are unlikely to
disappear in a patch version:

| What | Measured on Godot 4.7 | Upstream |
|---|---|---|
| Mobile renderer, compute path | No effect applies. The engine reports the colour buffer lacks `TEXTURE_USAGE_STORAGE_BIT`, so the compute shader cannot write to it | [godot#96737](https://github.com/godotengine/godot/issues/96737) (open, filed against 4.3) |
| MSAA 3D on Forward+ | The callback still fires at every stage, but writes made anywhere other than `POST_TRANSPARENT` are discarded | [godot#106743](https://github.com/godotengine/godot/issues/106743) (open, filed against 4.4) |
| MSAA 3D + `Outline` | Outlined pixels drop to roughly 59% / 37% / 26% of the MSAA-off amount at 2x / 4x / 8x | same as above (depth side) |

Measured on Windows / D3D12 / NVIDIA, Godot 4.7.stable. **The Mobile result is for the
Mobile *rendering method*; it was not re-checked on Android hardware.** The canvas path,
which is the recommended path there, has been verified on real Mobile hardware for 9 effects.

---

## Folder structure

Paths are relative to your Godot project, next to `project.godot`. Use the release ZIP for installation.

| Folder | When to copy it |
|---|---|
| `addons/post_effect_stack/` | Always. Includes the engine, plugin, README and MIT license. |
| `effects/post_effect_stack/` | For the bundled effects, including BasicAdjust. |
| `demo/post_effect_stack/` and `scenes/post_effect_stack/` | Optional. Copy both with the effects to run all demos. |

Keep your own presets and scenes outside these four folders. When redistributing the add-on, include the MIT license and copyright notice.

---

## What's new in 0.3.0

The release ZIP keeps its README and license inside the add-on. Each collection now has a `post_effect_stack/` subfolder so it can be installed and removed separately from other assets. The add-on path, class names, saved properties and effect order are unchanged. References to bundled files can require migration.

## What's new in 0.2.4

- Fix depth-dependent Forward+ effects with MSAA in Godot 4.8 by requesting resolved depth before the callback. The existing callback-stage and MSAA edge limitations still apply. Requesting resolved depth can add GPU work when MSAA is enabled.
- Support Godot 4.8 standard Web exports through the existing Compatibility/Canvas path (see below).

## What's new in 0.2.3

This revision adds direct Inspector navigation from WorldEnvironment and Camera3D
to the original stack and effects, and shared numeric controls with thicker tracks
and larger handles. Stack navigation follows the editor's Japanese/English language;
numeric controls retain native Undo/Redo, read-only state, range hints and the
configured default float precision. BasicAdjust's compute path preserves the input
bytes at neutral settings, including HDR and alpha. Resource paths, saved property
names, callback stages and binding order are unchanged.

## Godot 4.8 Web export

For standard Godot 4.8 Web templates, enable **Post Effect Stack** when
exporting a project that uses stack Resources. Compute shaders are unavailable
in this Web environment. The export plugin substitutes data-only scripts at
their original resource paths and removes compute shader references from
exported copies of Resources. Use the Compatibility/Canvas rendering path.
The editor plugin is required at export time; the exported game does not
require it at runtime. Godot 4.7.x and desktop exports keep their existing
scripts and Resource references.

Existing source project Resources remain unchanged. Recipes saved in the
exported 4.8 Web game can be reloaded there; they do not retain compute shader
references for use in a desktop project. Moving such a newly saved Recipe to
a desktop compute project is outside the supported workflow. Custom effects
with their own static RenderingDevice dependencies require corresponding Web
replacements.

Kit editor plugins can register their own Web replacements using
`addons/post_effect_stack/web_export/exporter.gd`. Instantiate it with a
dictionary from original `res://...` script paths to data-only script files,
`false` (Core owns Resource customization), and a unique exporter ID.
Add the registered exporter in the Kit plugin's `_enter_tree()` and remove it
and call `unregister()` in `_exit_tree()`. For Web exports, those Kit plugins
must also be enabled.

## Quick start

1. For a new installation, copy both `addons/post_effect_stack/` (the engine) and `effects/post_effect_stack/` (the bundled effect collection) into your project, and enable **Post Effect Stack** under Project Settings → Plugins. For an existing project, check the [migration steps](#migrating-from-an-older-version) first.
2. Create an `EffectStackResource` and add presets such as `effects/post_effect_stack/vignette/vignette.tres` to its `effects` array. **Before editing a bundled preset**, choose **Make Unique** on that effect in its array slot. To share your settings across stacks, save the unique effect outside the installation folders and assign that file to each stack.
3. Add an `EffectStackRunner` (`CompositorEffect`) to `WorldEnvironment`'s `Compositor`, and assign the resource above to `stack_resource`
4. Previewed live in the editor's 3D viewport (`@tool` supported)

With the plugin enabled, select the **WorldEnvironment** (or a **Camera3D**
with its own Compositor). A **Post Effect Stack** section at the top of the
Inspector lists the connected stack's effects in order. Click an effect to
open its normal Inspector directly. **Edit Stack / スタックを編集** opens the array for
adding, removing and reordering effects; **Settings / 実行設定** opens the Runner settings.
These shortcuts edit the original Resources and retain normal editor Undo
and saving. They do not require expanding the Compositor hierarchy.

Numeric effect controls use the shared Post Effect Stack / Kit appearance:
thicker slider tracks and larger handles, paired with normal number entry.
Ranges come from each effect's property definitions; unbounded numbers retain
number entry, and enums, colours and Resource pickers retain their standard
editors. Undo/Redo, default-value revert and saving use the normal Inspector.
Kits can reuse `addons/post_effect_stack/editor/control_style.gd` for their
custom layouts without replacing their own parameter meanings or controls.

On the compute path, BasicAdjust skips processing when all four adjustments
are zero, preserving the input bytes including HDR values and alpha.

---

## Questions and bug reports

For questions or bug reports, [open an issue](https://github.com/HotSpudLab/godot-post-effect-stack/issues).

Please include your Godot and addon versions, renderer (Forward+, Mobile, or Compatibility), steps to reproduce, and what you expected versus what happened. For errors, include the relevant error message.

---

## Stacking two or more effects

`EffectStackResource.effects` is an array, and it's **executed in-place, in order from the first element**. Effects later in the array have a stronger influence on the final look.

```text
screen_color → effects[0] → effects[1] → effects[2] → screen_color
```

Drag elements in the Inspector to reorder them; the order is preserved on save. Add/remove is also done through the Inspector's array editing UI.

### Example: order changes the result

Stacking `Grayscale` (desaturates) and `ColorGrading` (applies a LUT) in different orders visibly changes the final image.

| `[Grayscale, ColorGrading]` | `[ColorGrading, Grayscale]` |
|---|---|
| ![Grayscale→ColorGrading](demo/post_effect_stack/screenshots/03_order_grayscale_then_colorgrading.png) | ![ColorGrading→Grayscale](demo/post_effect_stack/screenshots/04_order_colorgrading_then_grayscale.png) |
| ColorGrading applies last, so its LUT tints the already-desaturated image a single hue | Grayscale applies last, so ColorGrading's color is discarded too and the image turns neutral gray |

Order also changes which effect "wins" when one depends on geometry and the other on pixels. `Outline` reads the depth buffer, `Pixelate` reads only color, so stacking them either preserves or destroys the outline depending on order:

| `[Pixelate, Outline]` | `[Outline, Pixelate]` |
|---|---|
| ![Pixelate→Outline](demo/post_effect_stack/screenshots/05_order_pixelate_then_outline.png) | ![Outline→Pixelate](demo/post_effect_stack/screenshots/06_order_outline_then_pixelate.png) |
| Outline draws last on top of the already-blocky image, so the line stays crisp and continuous | Outline draws first and Pixelate then blockifies it too, breaking the line into disconnected chunks |

Example 5-effect stack (`Pixelate + ColorGrading + Scanline + Vignette + Grain`):

![5-effect stack](demo/post_effect_stack/screenshots/02_pattern_retro_crt.webp)

### About `callback_type`

Godot's `CompositorEffect.EffectCallbackType` is a single enum value, not a bit flag. As a result:

- **One `EffectStackRunner` handles exactly one `effect_callback_type`** (chosen in the Inspector)
- Each effect only runs if its `effect_callback_type` matches the Runner's setting
- To run effects at multiple stages (e.g. both `POST_SKY` and `POST_TRANSPARENT`), **register multiple `EffectStackRunner`s on the Compositor**

### Enabling/disabling

Turning off an effect's `enabled` flag immediately excludes just that effect from the stack (no extra signal wiring needed).

---

## Effect authoring guide

A new effect is made up of the following 3 files (see `effects/post_effect_stack/vignette/` etc. for real examples).

1. `<name>.gd` — extends `PostEffect` and builds the parameters passed to the shader in `_build_push_constant()`
2. `<name>.glsl` — a compute shader written using the `#COMPUTE_CODE` substitution in `addons/post_effect_stack/shaders/template_post_effect.glsl`
3. `<name>.tres` — a preset Resource holding the default parameters

Set `needs_depth = true` if a depth buffer is required. For multi-pass effects (see `Bloom`), set `_is_multi_pass = true` and implement `_render_multi_pass()`. Single-pass effects don't need this.

> **If your effect reads any pixel other than the one it writes, it must not read `color_image` directly.** Effects run in place on the colour buffer, so within a single dispatch a neighbouring workgroup may already have overwritten the pixel you want to sample — the output then depends on execution order and changes from frame to frame. Set `needs_source_snapshot = true` instead and sample the snapshot the runner binds for you (see below). Effects that only touch their own pixel — `Grayscale`, `Vignette`, `Dither`, … — are unaffected.

### Source snapshots

Set `needs_source_snapshot = true` and the runner copies the colour buffer into a separate texture before your effect runs, then binds it as a `sampler2D`:

```glsl
layout(set = 0, binding = 0, rgba8) uniform image2D color_image;
layout(set = 0, binding = 1) uniform sampler2D source_image;
```

Nothing writes to that texture while your dispatch reads it, so displaced reads are safe. It is a sampled texture rather than a storage image, so `texture()` gives you filtered reads at fractional offsets — `imageLoad()` cannot do that. `effects/post_effect_stack/chromatic_aberration/` is the shipped example.

The snapshot costs one full-screen compute dispatch per effect that asks for it (measured at about 60 µs for 960×540 on an RTX 2060-class GPU), so only set the flag when you actually sample outside your own pixel.

### Binding order

The colour buffer is always `binding = 0`. What follows depends on which flags the effect sets:

| Flags set | 0 | 1 | 2 | 3 and up |
|---|---|---|---|---|
| (none) | `color_image` | your uniforms | your uniforms | your uniforms |
| `needs_depth` | `color_image` | `depth_image` | your uniforms | your uniforms |
| `needs_source_snapshot` | `color_image` | `source_image` | your uniforms | your uniforms |
| both | `color_image` | `source_image` | `depth_image` | your uniforms |

Uniforms you return from `_get_additional_uniforms()` must use the first free binding in that table and count up from there.

To provide a canvas path for Mobile/Compatibility, add a `<name>_canvas.gdshader` (based on `hint_screen_texture`) and assign it to `effect_material` on `addons/post_effect_stack/canvas_post_effect.tscn`. Depth-dependent effects can't provide a canvas path.

---

## Porting an existing standalone shader to this format

To port a standalone post-processing shader (e.g. one distributed on godotshaders.com) into this format:

1. Move the shader's fragment/compute body into the `#COMPUTE_CODE` section of `<name>.glsl`
2. Map the shader's uniform parameters to `@export` properties on `<name>.gd`, and pass them as a push constant in `_build_push_constant()`
3. Set the default values in `<name>.tres`
4. Add it to `EffectStackResource.effects`, and it can now be combined with other effects in order

This removes the need for the manual `BackBufferCopy` + `Viewport` setup normally required to stack two or more standalone shaders.

### What those four steps don't cover

The steps above are enough for a shader that reads only its own pixel and does no colour-space-sensitive maths. Porting sessions on real godotshaders.com shaders hit three things that the steps do not mention. All three are listed here because **none of them produce an error or a warning** — you get a plausible-looking but wrong image, so there is nothing to search for.

**1. Colour space differs from the canvas path.** A `canvas_item` shader reading `hint_screen_texture` sees post-tonemap sRGB values. This addon's compute path writes into the pre-tonemap linear HDR buffer (`RGBA16F`), so it sees linear values, and values above 1.0 exist. On top of that, the `source_color` hint on a canvas uniform silently converts that uniform from sRGB to linear for you; a push constant does not. If the original shader does anything that assumes sRGB — hue/saturation maths, palette matching, threshold comparisons — convert to sRGB first, do the maths, and convert back before writing. Symptom when you skip this: the effect works, but the colours are off (e.g. a deep blue comes out cyan).

**2. Sampling any pixel other than your own needs a snapshot.** Effects run in place on the colour buffer, so reading a neighbour is not safe — see the note in the effect authoring guide above. `needs_source_snapshot = true` covers this: shaders that rely on smooth UV sampling (distortion, blur, shockwave, chromatic aberration) get a snapshot bound as a `sampler2D`, which is filtered, so their `texture()` calls port across as they are. `imageLoad()` on `color_image` remains unfiltered and integer-only.

**3. Extra textures are not just an `@export`.** To bind a texture (LUT, palette, noise) alongside the colour buffer, return a `UNIFORM_TYPE_SAMPLER_WITH_TEXTURE` uniform from `_get_additional_uniforms()`, built from `RenderingServer.texture_get_rd_texture(tex.get_rid())`, and create the sampler yourself with an `RDSamplerState` passed to `RenderingDevice.sampler_create()`. **You own that sampler and must free it** on `NOTIFICATION_PREDELETE`. For the binding number, see the rule in the authoring guide above. `effects/post_effect_stack/color_grading/color_grading.gd` is the shipped example — it binds three LUT textures at bindings 1–3 with one shared linear sampler.

### Shaders that need more than a port

- **Anything using `TIME`.** There is no automatic time uniform. Add a `time` field to your push constant and advance it from outside the effect — `effects/post_effect_stack/grain/` and `demo/post_effect_stack/grain_demo.gd` show the smallest version of this.
- **Anything using screen-space derivatives (`dFdx`/`dFdy`)** or built-ins that only exist in `canvas_item`/`spatial` shaders. These have no direct equivalent in the compute path and need rewriting, not porting.
- **Depth-dependent effects on Mobile/Compatibility.** See the renderer support matrix below.

---

## Renderer support matrix

| Feature | Forward+ | Mobile | Compatibility |
|---|---:|---:|---:|
| `CompositorEffect` API | Supported | Supported | Not supported |
| This addon's compute path | Supported | **Does not apply** — measured on 4.7 ([godot#96737](https://github.com/godotengine/godot/issues/96737)) | Not supported |
| depth / normal-roughness access | Supported (degrades with MSAA) | Not supported for the compute path | Not supported |
| canvas path (fallback) | Supported | Supported | Supported |
| Editor preview | Supported via `@tool` | Verified case-by-case | canvas path only |

The canvas path has been verified working on real Mobile hardware for 9 effects (Grayscale / Vignette / ChromaticAberration / Scanline / Grain / Pixelate / Dither / Bloom / ColorGrading — see the demo scenes under `scenes/post_effect_stack/mobile_test/`).

---

## Included effects

| Effect | Buffers needed | compute | canvas |
|---|---|:---:|:---:|
| BasicAdjust | Color | ○ | ○ |
| Grayscale | Color | ○ | ○ |
| Vignette | Color | ○ | ○ |
| ColorGrading (LUT) | Color | ○ | △ (LUT is an inline GradientTexture2D) |
| ChromaticAberration | Color | ○ | ○ |
| Scanline | Color | ○ | ○ |
| Grain/Noise | Color | ○ | ○ |
| Pixelate | Color | ○ | ○ |
| Bloom | Color (multi-pass) | ○ | △ (single-pass approximation) |
| Dither | Color | ○ | ○ |
| Outline | Color + Depth | ○ | Not possible (depth buffer not supported) |

---

## API reference (overview)

### `PostEffect` (`addons/post_effect_stack/post_effect.gd`)

Defines a single effect. Extends `Resource`.

| Member | Purpose |
|---|---|
| `shader_file: RDShaderFile` | Reference to the compute shader |
| `effect_callback_type` | Execution stage, e.g. `POST_TRANSPARENT` |
| `needs_depth: bool` | Whether the depth buffer needs to be bound |
| `needs_source_snapshot: bool` | Bind a pre-effect copy of the colour buffer as a filtered `sampler2D`. Required to sample any pixel other than your own |
| `enabled: bool` | Enable/disable |
| `_build_push_constant(screen_size, view)` | Override in a subclass to build the values passed to the shader |
| `_get_additional_uniforms()` | Override when additional uniforms (e.g. textures) are needed |
| `_is_multi_pass` / `_render_multi_pass(...)` | For multi-pass effects (see `Bloom`) |

### `PostEffectRunner` (`addons/post_effect_stack/post_effect_runner.gd`)

A `CompositorEffect` that runs a single `PostEffect`. Lower overhead than `EffectStackRunner` for single-effect use.

### `EffectStackResource` (`addons/post_effect_stack/effect_stack_resource.gd`)

A Resource holding `effects: Array[PostEffect]`. Supports reordering, adding, and removing in the Inspector.

### `EffectStackRunner` (`addons/post_effect_stack/effect_stack_runner.gd`)

A `CompositorEffect` that takes an `EffectStackResource` and runs the effects, in array order, that are `enabled` and whose `effect_callback_type` matches. Shaders/pipelines are cached keyed by resource path.

---

## Migrating from an older version

### From 0.2.x

**Do not extract 0.3.0 over an existing installation.** Work in a full copy of the project. Keep the original and the ZIP you installed. If you already installed over the old files, restore a clean backup before saving affected resources. You can keep using 0.2.x until you're ready.

**Only installed the add-on itself?** If you have no bundled effects, scenes, demos or Kits, the add-on path is unchanged. Back up any edits, replace only `addons/post_effect_stack/` with Godot closed, then verify the project as described below.

#### Before removing 0.2.x

Compare your installation with the original ZIP. If needed, look for your exact version in [GitHub Releases](https://github.com/HotSpudLab/godot-post-effect-stack/releases) or your Kit downloads. Open the project copy in Godot with the old version installed. Follow the steps that apply to you.

- **Edited a bundled preset in place?** In the stack's `effects` array, choose **Make Unique** on the edited effect. Save that effect as a new file outside the installation folders, for example `res://my_looks/tuned_vignette.tres`. Assign the saved file to every slot that should share those settings. Update any other users of the preset, including scripts. Save your stacks in place, reopen the project and check the file paths and values. A file copy can duplicate the preset's UID. Changing just the path in a stack can silently load the stock values instead.
- **Using binary resources or scenes (`.res` or `.scn`)?** Check their dependencies in the old project. If a binary stack links directly to `effects/basic_adjust/basic_adjust.tres`, choose **Make Unique** on that effect in its slot. Save the stack at its original path, reopen it and check the values. That preset has no UID. Other path-only references can also break, for example a link to `scenes/mobile_test/grain_canvas_demo.tscn`. For those, save editable `.tres` or `.tscn` copies in Godot and reconnect their users first. Never edit binary files as text.
- **Using Visual Style Kits?** Get versions of all your Kits that bundle Core 0.3.0 before starting. If you use only the Core bundled with Kits and want to keep that setup, follow the update instructions in the Kit README.

#### With Godot closed

1. **Move the old package files outside the project.** Use the old ZIP as a checklist, including `.uid` and `.import` files. Move edited originals out only after you have saved and verified your independent copies. Stop if you cannot account for edits to samples or scripts, name conflicts or unknown files. Leave your own files and other assets in place. Never move the whole `addons/`, `effects/`, `scenes/` or `demo/` folder. Check ownership before moving a root README or license.
2. **Install 0.3.0** using the [folder list](#folder-structure). If you also use Kits, install Core and BasicAdjust once, then replace each Kit's own add-on with its matching version **before reopening Godot**. If you already have Core 0.3.0 without BasicAdjust, add `effects/post_effect_stack/basic_adjust/` once from the Kit ZIP.
3. **Update references in your own files.** Search your `.tres`, `.tscn`, scripts, project settings and export presets for `res://effects/`, `res://scenes/` and `res://demo/`. Check the script and shader paths inside your new presets too. For references to files shipped in the old ZIP, insert `post_effect_stack/` after the top-level folder as shown below. Leave unrelated paths and UID fields alone. Avoid a project-wide replace.

| Old path | New path |
|---|---|
| `res://effects/basic_adjust/basic_adjust.tres` | `res://effects/post_effect_stack/basic_adjust/basic_adjust.tres` |
| `res://effects/vignette/vignette.gd` | `res://effects/post_effect_stack/vignette/vignette.gd` |
| `res://effects/vignette/vignette.glsl` | `res://effects/post_effect_stack/vignette/vignette.glsl` |
| `res://demo/stack_demo.tscn` | `res://demo/post_effect_stack/stack_demo.tscn` |
| `res://scenes/grain_demo.tscn` | `res://scenes/post_effect_stack/grain_demo.tscn` |

#### Verify before saving

Let Godot finish importing and enable the plugins you use. Open your own scenes and stacks. Check for missing dependencies and duplicate UIDs, then compare the assigned files, values, effect order and appearance with the original project. If anything is wrong, stop without saving and return to the backup.

Keep your unique BasicAdjust for custom values. To follow the stock preset again, assign the new `basic_adjust.tres` to the same slot. Save, reopen in a fresh session and test your export.

### From versions before 0.2.0

Back up your project and migrate the older add-on to 0.2.x first. Version 0.2.0 renamed "Post Effect Resource" to "Post Effect Stack". Then follow the 0.2.x steps above.

1. Move the old `addons/post_effect_resource/` directory outside the project after preserving any edits.
2. From the 0.2.x release ZIP, copy the `addons/post_effect_stack/` directory (and update `effects/` if you use the bundled effects).
3. If you wrote a custom effect that extended `PostEffectResource`, change it to extend `PostEffect` instead. The base class was renamed; its members and behavior are unchanged.
4. Re-enable the plugin in Project Settings > Plugins if it was disabled after the directory swap (Godot may deactivate a plugin whose folder disappeared).
5. Any `.tres` / `.tscn` files that reference `res://addons/post_effect_resource/...` paths need to be repointed to `res://addons/post_effect_stack/...` (Godot's path remap on file move usually handles this automatically if you move files within the same project; a manual copy-in does not).

No other classes were renamed: `PostEffectRunner`, `EffectStackResource`, and `EffectStackRunner` keep their names.

---

## Finished looks (sold separately)

Visual Style Kits are complete, adjustable looks built on Post Effect Stack.
Each Kit includes its own effects, an editable sample scene, ready-to-use
Recipes and a tested copy of Core.

- **[Folk Print](https://hot-spud-lab.itch.io/folk-print)** — a folk-illustration look with a shared colour palette, paper grain and printed marks.
- **[Panel Pop](https://hot-spud-lab.itch.io/panel-pop)** — a printed-comic look with bold colour areas, outlines and halftone dots.
- **[Midnight Etching](https://hot-spud-lab.itch.io/midnight-etching)** — a monochrome night-scene look with etched lines and cross-hatching.

See each Kit's page for its supported configurations. Core works on its own; Kits are optional.

---

## License

MIT License. See `LICENSE` next to this README.

Some algorithms were referenced from existing implementations for research purposes, but no code was reused from implementations under different license terms (e.g. the Rokojori Public Indie License).
