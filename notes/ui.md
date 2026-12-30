# Bolt UI: visual reference

Measured from the source of Bolt (the branch `bolt-rust`, Zed 1.33.0 base), theme **Bolt Dark**, default settings plus
`~/.config/bolt/settings.json` (which changes nothing visual on this page). Behaviour and numbers only, no source copied
(Bolt is GPL-3, this project is MIT). Paths are relative to its `crates` unless they start with `assets/`.
**[inf]** = computed or inferred, not a literal in the code. Nothing here was checked against a running window.

## 1. Units: read this first
| Fact | Value | Source |
|---|---|---|
| Root size ("rem") | **15 pt** = `ui_font_size`, not 16 | `theme_settings/src/settings.rs:612`, `assets/settings/default.json` |
| Consequence | Sizes named "N px" in UI components are N/16 rem, so they render at **N x 0.9375** | `ui/src/styles/units.rs:13` |
| Spacing | Density "default"; also scales with rem | `ui/src/styles/spacing.rs`, `ui_macros/src/dynamic_spacing.rs` |
| True fixed points | Traffic lights, activity bar width, tab slots, explorer indent, dock widths, scrollbars, menu widths, all 1 pt borders | marked **fixed** below |

| Nominal | 1 | 2 | 4 | 6 | 8 | 10 | 12 | 14 | 16 | 18 | 22 | 24 | 28 | 32 | 36 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Real pt | 0.94 | 1.88 | 3.75 | 5.63 | 7.5 | 9.38 | 11.25 | 13.13 | 15 | 16.88 | 20.63 | 22.5 | 26.25 | 30 | 33.75 |

All values from here on are **real points**. The renderer snaps quads to device pixels, so fractions are fine at 2x.

### Shared parts
| Part | Value | Source |
|---|---|---|
| Label sizes | Large 15, **Default 13.13**, **Small 11.25**, XSmall 9.38; line height 1.618 x size | `ui/src/styles/typography.rs`, gpui `style.rs:494` |
| Icon sizes | Indicator 9.38, XSmall 11.25, **Small 13.13**, **Medium 15** (default) | `ui/src/components/icon.rs:76` |
| Button heights | Large 30, Medium 26.25, **Default 20.63**, Compact 16.88, None 15 | `ui/src/components/button/button_like.rs:466` |
| Button padding / gap | x 7.5 (Large, Medium), x 3.75 (Default, Compact); gap 3.75 | `button_like.rs:818` |
| Radii | xs 1.88, **sm 3.75** (buttons, inset rows), md 5.63 (search inputs), **lg 7.5** (popups) | gpui_macros `styles.rs:1231` |
| Icon button, normal shape | Small icon at Default size = 20.63 x 20.63 [inf] | `icon_button.rs:290` |
| Icon button, square shape | Small icon + 1.88 each side = 16.88 [inf] | `icon.rs:90` |
| Menu / popup surface (context menu: min width 200 fixed) | bg `elevated_surface.background`, 1 pt `border.variant`, radius 7.5 | `ui/src/traits/styled_ext.rs` |
| Menu shadow | black: y2 blur3 12% + y1 blur0 6% | `ui/src/styles/elevation.rs:42` |
| Modal shadow | black: y2 b3 12% + y3 b6 8% + y6 b12 4% + y1 b0 12% | same |
| Tooltip | menu surface, padding 7.5 x 3.75, Default label, offset 7.5/9.4 from pointer | `ui/src/components/tooltip.rs:208` |

Button states (ghost style, used nearly everywhere): normal transparent; hover `ghost_element.hover`; pressed or open
`ghost_element.active`; selected bg `ghost_element.selected` and **icon/label `text.accent`**; disabled `text.disabled`.

## 2. Window
| Item | Value | Source |
|---|---|---|
| Vertical stack | title bar, 1 pt `border`, body, 1 pt `border`, status bar | `workspace/src/workspace.rs:10402` |
| Body, left to right | activity bar, left dock, center (panes over terminal), right dock | `workspace.rs:9116` |
| Terminal dock | only as wide as the center ("contained"), not under the sidebar | `default.json` `bottom_dock_layout` |
| Title bar height | **34** (1.75 rem is 26.25, below the minimum 34) | `ui/src/utils/constants.rs:20` |
| Title bar bg | `title_bar.background` #282c34; same when the window is inactive (macOS) | `platform_title_bar.rs` `title_bar_color` |
| Traffic lights | native, close button origin at **(9, 9)** fixed, system spacing | `zed/src/zed.rs:402` |
| Content start | x = **78** fixed (SDK 26+; the installed app is linked to SDK 27.2), 71 on older SDKs; 7.5 in fullscreen | `constants.rs:11` |
| Left content | project name only (branch is in the footer): Default button, Small label, `text.muted`, max 40 chars; opens recent projects | `title_bar/src/title_bar.rs:831` |
| Right content | one chevron-down button (Small, user/settings menu), 3.75 from the edge | `title_bar.rs:1278` |

## 3. Activity bar (Bolt addition)
| Item | Value | Source |
|---|---|---|
| Size | width **40 fixed** (border included), full body height | `workspace.rs:1701`, `:9116` |
| Colors | bg `title_bar.background` #282c34, right border 1 pt `border` | `workspace.rs:9125` |
| Buttons | 30 high x 30 wide [inf], icon Medium 15, radius 3.75; top padding 3.75, gap 3.75, centered | `workspace/src/dock.rs:1557`, `:1595` |
| Order | Explorer (file tree), Search (magnifier), Source Control (git branch) | priorities 1, 2, 4: `bolt_scm.rs:2357`, `bolt_search_panel.rs:1384` |
| Active | bg #323842, icon `text.accent` #74ade8; **no VS Code side stripe** | `icon_button.rs:273` |
| Inactive | icon `text` #dce0e5 at full strength, not muted | `button_like.rs` ghost style |
| Click on active | closes the sidebar; tooltip then reads "Close Left Dock" | `dock.rs:1442` |
| Badge | Source Control only, hidden while that panel is active; top right, 13.13 high pill, 8.4 pt medium text, "99+" cap, bg = editor bg blended with 40% `error`, 1 pt `border` | `ui/src/components/count_badge.rs` |

## 4. Sidebar
| Item | Value | Source |
|---|---|---|
| Width, colors | bg `panel.background`, right border 1 pt `border`. Defaults: Explorer 240, Search 300, Source Control 300 (fixed); **one width shared** by all panels once set | `default.json`, `bolt_scm.rs:2336`, `dock.rs:938` |
| Explorer header | **none**: no title, no toolbar, no root folder row; first row at the very top | `default.json` `hide_root`, `project_panel.rs:7624` |
| Search / SCM header | height **30** with 1 pt bottom `border` (lines up with the tab bar), left 9.38, right 7.5; title "Search" / "Changes": Small, `text.muted`, no capitals | `bolt_scm.rs:1610`, `bolt_search_panel.rs:760` |
| Header buttons | Small icons, gap 1.88. Search: refresh, clear, collapse/expand all. SCM: refresh, undo last commit, merge, more menu | same |

### Explorer rows
| Item | Value | Source |
|---|---|---|
| Row height | **24.5** = 22.5 content + 1 pt border top and bottom [inf] | `project_panel/src/project_panel.rs:6338`, `:6855` |
| Row box | full width, square corners; border 1, **right border 2** | `project_panel.rs:6337` |
| Indent per level | **20 fixed** (does not scale) | `default.json` `indent_size`, `project_panel.rs:6700` |
| Horizontal layout, depth 0 [inf] | 1 border, 5.63 pad, chevron slot 15 (x 6.6), 1.88 gap, icon 15 (x 23.5), 5.63 gap, text at x 44.1 | `list_item.rs`, `project_panel.rs:6834` |
| Chevron | 15, `text.muted`, points right / down | `icon_theme.rs:429` |
| Files | keep an empty chevron slot, so all icons line up | `project_panel.rs:7284` |
| Empty folder | no chevron, slot kept | `project_panel.rs:7219` |
| File/folder icon | 15, Material icon in full color; folder icon differs open/closed | `ui/src/components/icon.rs:267` |
| Label | Default 13.13 UI font, regular | `project_panel.rs:6879` |
| Folder chains | single-child folders fold into one row `a/b/c` | `default.json` `auto_fold_dirs` |
| Nested files (Bolt) | parent file gets a chevron, children sit one level deeper; click on the parent opens it and toggles | `project_panel.rs:7214`, `:6678` |
| Sticky parents | ancestors pinned on top while scrolling, bg `panel.overlay_background`, hover `panel.overlay_hover` | `project_panel.rs:669` |
| Indent guides | 1 pt line at x = 15 + 20 x depth, inset 4 pt at both ends, always on; color, see 10 | `ui/src/components/indent_guides.rs:33`, `project_panel.rs:7920` |
| Rename / new file | inline editor in the 22.5 row; error box below with 1 pt border in the error color | `project_panel.rs:6855`, `:6912` |

| Row state | Background | Border | Text |
|---|---|---|---|
| Normal | `panel.background` | same as bg | `text.muted` #a9afbc |
| Hover | `element.hover` #2c313a | same as hover bg | unchanged |
| Marked (selected) | `element.selected` #323842 | same as bg | `text` #dce0e5 if no git color |
| Keyboard cursor, panel focused | unchanged | `panel.focused_border` #3e4452 | unchanged |
| Drop target | `drop_target.background` | transparent | unchanged |

Git color of the label, first match wins (`editor/src/items.rs:2288`): conflict `conflict` #dec184; deleted `deleted`
#d07277; modified `modified` **#dec184**; added or untracked `created` #a1c181; ignored `ignored` #878a98. Folders take the
summary of their content. No M/U letters on the right. Diagnostics: small X (error) or triangle (warning) stamped on the
icon at (-2, -2), a dot on folders; no counts.

### Source Control and Search panels
| Item | Value | Source |
|---|---|---|
| Row height | **26.25**, left 9.38, right 3.75, gap 5.63 | `bolt_scm.rs:99`, `:2126` |
| Row hover / selected / both | `ghost_element.hover` / `info` at 8% / `info` at 12% | `bolt_scm.rs:2134` |
| Section header | chevron 11.25, Small muted title ("Merge Changes", "Staged Changes", "Changes"), count at right | `bolt_scm.rs:1864` |
| File row | file icon 13.13, status icon 15 (`version_control.*`), name Default `text`, folder `text.muted` cut at its start; deleted = disabled + strikethrough | `bolt_scm.rs:1990`, `git_ui/src/git_ui.rs:1353` |
| Row actions | exist **only on the hovered row**, take no space otherwise | `bolt_scm.rs:1963` |
| Commit area | padding 7.5, gap 5.63; box min height 26 fixed, padding 5.63 x 3.75, radius 3.75, bg `editor.background`, border `border` or `border.focused`; grows 1 to 10 lines; buffer font 12 | `bolt_scm.rs:1663`, `PROGRESS.md` |
| Commit button | split, full width, 20.63 high, Small label, outline drawn as an inner 1 pt line of `border` at 80%; menu part 18.75 wide | `bolt_scm.rs:1758`, `split_button.rs` |
| Progress | 2 pt line under the header, `border.focused`, 2% wide, crosses in 4 s | `bolt_scm.rs:2217` |
| Search inputs | 26 fixed high, left 5.63, right 1.88, radius 3.75, same colors as the commit box; toggles inside | `bolt_search_panel.rs:712` |
| Match rows | text indented 22.5; hit bg `search.match_background`; replace preview = struck old text on 25% deleted, new on 25% added | `bolt_search_panel.rs:1159`, `:1193` |

## 5. Tabs
| Item | Value | Source |
|---|---|---|
| Bar height | **30** including 1 pt bottom line; bg `tab_bar.background` #21252b | `ui/src/components/tab.rs`, `tab_bar.rs` |
| Left group | back, forward (Small icons), padding x 5.63, gap 3.75, right and bottom border | `workspace/src/pane.rs:3482` |
| Right group | plus, split, zoom; **only while the pane has focus**; left and bottom border | `pane.rs:4318` |
| Tab layout | pad 3.75, start slot **12 fixed**, gap 3.75, title, gap 3.75, end slot **14 fixed**, pad 3.75; width follows content, bar scrolls | `tab.rs:8` |
| Title | Default 13.13, max 24 chars then "…"; same-named files add the folder in XSmall `text.muted` | `editor/src/items.rs:772`, `:75` |
| File icon | **none** (`tabs.file_icons` false) and no git color | `default.json` |
| Active | bg `tab.active_background` #282c34 (same as editor), text `text`, no bottom line, 1 pt `border` on the sides, no accent stripe | `tab.rs` |
| Inactive | bg `tab.inactive_background`, text `text.muted`, 1 pt bottom `border`; side borders only toward the outside of the active tab | `tab.rs` |
| Hover on tab | **no background change** (colors are computed but unused) | `tab.rs` |
| Dirty | dot 5.63 in the **start** slot, `text.accent`; on-disk conflict = `warning`. The close button is not replaced | `pane.rs:5074`, `indicator.rs:72` |
| Preview / pinned / deleted | italic title, double click keeps it / pin icon always in the end slot / strikethrough | `items.rs:835`, `pane.rs` |
| Close button | in the end slot, Small X muted, appears on tab hover (active tab too); middle click closes | `pane.rs` `render_tab` |
| Drag | target tab bg `drop_target.background`, 2 pt line on the insertion side | same |

## 6. Breadcrumb toolbar (on)
| Item | Value | Source |
|---|---|---|
| Height | **42.25** = 5.63 + 30 + 5.63 + 1 pt bottom `border.variant` [inf]; padding x 7.5; bg `toolbar.background` #282c34 | `workspace/src/toolbar.rs:108` |
| Left | path, then symbols, separated by "›" (`text.placeholder`), gap 3.75; **buffer font** at 13.13, base `text.muted`, symbols keep syntax colors; at most 12 segments, middle becomes "⋯" | `editor/src/element.rs:7257`, `items.rs:1092` |
| Click | the whole path is one ghost button: opens the outline; right click copies the path | `element.rs:7340` |
| Right | buffer search, selections menu, editor settings menu; Small icons, gap 0.94 | `zed/src/zed/quick_action_bar.rs:711` |
| Find in file | extra row in the same toolbar: inputs min height 30, radius 5.63, 1 pt `border`, buffer font 13.13 | `search/src/search_bar.rs:71` |

## 7. Editor
| Item | Value | Source |
|---|---|---|
| Font | Google Sans Mono **14**, weight 450 asked, **Regular 400 drawn** (matcher picks 400 for 450 to 500) | `default.json`, font-kit fork `matching.rs:106` |
| Line height | 14 x 1.618 = 22.65, rounded to **23** | `buffer_line_height.rs:17`, gpui `style.rs:554` |
| Character cell | advance 8.4; ascent 13.52, descent 4.0 (measured from the installed font) | [inf] |
| Text baseline | glyph box centered in the 23 pt row | [inf] |
| Tabs | hard tabs, width 4; `show_whitespaces: selection` draws • and → in `editor.invisible` | `default.json` |
| Wrap, overscroll | **off**, no wrap guide drawn (150 columns is only for formatting); one page of overscroll | `editor/src/config.rs:227` |

### Gutter (total 84.2, text starts at 88.2) [inf from `editor/src/editor.rs:12534`]
| Column | x | Content |
|---|---|---|
| Git strip | 0 to 6 | floor(0.275 x line height) = 6; `version_control.added` / `.modified`; drawn on bg |
| Runnable / bookmark area | 0 to 21.7 | 3 x width of the "0" **glyph box** (7.22), not the advance |
| Line numbers | 21.7 to 55.3 | right aligned; room for 4 digits (4 x 8.4), grows from 10 000 lines |
| Fold toggle | 55.3 to 88.2, centered | chevron, only while the gutter is hovered or on the cursor row; always on a folded line, then accent |
| Margin | 84.2 to 88.2 | the font descent (4.0) |

| Item | Value | Source |
|---|---|---|
| Deleted lines mark | pill on the left edge at the row boundary, visible width 8, one line high, fully round | `element.rs:5506`, `:5614` |
| Staged hunks | hollow strip: 30% fill + 1 pt outline; unstaged = solid | `element.rs:7100` |
| Line number color | `editor.line_number` #495162; on **every row with a cursor or selection** `editor.active_line_number` #abb2bf; in expanded diffs added/deleted colors | `element.rs:117` |
| Current line | full width **including gutter**, `editor.active_line.background` #2c313c at 75%; hidden while text is selected | `element.rs:5194` |
| Indent guides | 1 pt, one per indent level (33.6 with 4-wide tabs) from the text start; active block uses the stronger color; see 10 | `element.rs:2453`, `:5367` |
| Cursor | bar **2 x 23**, player 0 color #528bff; only when focused | `element.rs:11318` |
| Blink | toggles every **500 ms** with a **200 ms** smoothstep fade (3t² - 2t³) at the start of each phase; typing or moving shows it at once and pauses 500 ms; no fade with Reduce Motion | `editor/src/blink_manager.rs`, `editor.rs:305` |
| Selection | player 0 selection #135564 at 80%, radius 0.15 x 23 = 3.45, following the text outline; extends 6.9 past line ends | `element.rs:6077` |
| Other matches | background quads without rounding: same text and brackets `editor.document_highlight.bracket_background`; symbol read / write `...read_background` / `...write_background` | `editor.rs:3836`, `:4000` |
| Search hits | `search.match_background`, current one `search.active_match_background` | `items.rs:1762` |
| Diagnostics | wavy 1 pt underline in `error` / `warning` / `info` / `hint`; unused code faded by 30% | `display_map.rs:1600`, `default.json` |
| Inline blame | on, no delay: 7 x em width (about 51) after the line end, git icon 15 + "author, time ago", gap 7.5, `hint` color | `git_ui/src/blame_ui.rs:309` |
| Expanded diff | row fill = `version_control.*` at 12% (staged: 6% + 36% border); word changes `version_control.word_*` | `theme_settings/src/schema.rs:16` |
| Inlay hints, minimap, code lens, sticky scroll | off | `default.json` |

### Editor scrollbar
| Item | Value | Source |
|---|---|---|
| Track | **15 wide fixed**, space always reserved; transparent, 1 pt left line `scrollbar.track.border` | `ui/src/components/scrollbar.rs:427`, `element.rs:6257` |
| Thumb | full width, square, min 25; `scrollbar.thumb.background`, hover `...hover_background`, drag = idle color | `element.rs:10709` |
| Visibility | "auto": shown 1 s after scrolling, **and always while** there are git changes, diagnostics, search hits, same-word highlights or off-screen cursors; vanishes without a fade | `element.rs:1542`, `scroll.rs:28` |
| Marker columns | 3 columns of 4 pt from x 1: git, search/same word (`info`, symbols at 50%), diagnostics; min height 5, touching same-color marks merge | `element.rs:10860` |
| Full-width marks | cursors 2 pt high in cursor color; merge conflicts across the 3 columns in `version_control.conflict` | `element.rs:6525`, `:6623` |
| Panel lists | thinner: 6 wide thumb with 4 pt around it, min 25; shows in 50 ms, hides after 1 s with a 400 ms fade | `ui/src/components/scrollbar.rs:25` |

## 8. Status bar
Height **28.1** = 20.63 buttons + 3.75 padding on all sides [inf]; bg `status_bar.background` #21252b; items 3.75 apart; the
line above it is the body's bottom border (`workspace/src/status_bar.rs`). Labels Small, icons Small unless noted.

| Side | Order, left to right | Source |
|---|---|---|
| Left | 1. folder icon (muted) + project name (muted) 2. branch: XSmall git-branch icon + name, muted; spinner while switching 3. sync: XSmall rotate icon + `n↓ m↑`, or cloud icon when unpublished 4. repository host icon 5. project search 6. language servers (bolt icon with status dot) 7. blame / conflict / activity text when present | `title_bar/src/bolt_project_status.rs`, `zed/src/zed.rs:649` |
| Right | pending keys, image info, cursor `line:column` plus selection info, toolchain, language name, encoding (only if not UTF-8), 1 pt x 15 divider, terminal toggle | `zed.rs:658`, `workspace.rs:2125`, right items are drawn in reverse order |

Right-side labels use `text`; only the project and branch group is muted. The order of items 1 to 4 against 5 and later is
**[inf]** from the registration order (`zed/src/main.rs:801` before `:902`). The project name is thus shown twice (also in the title bar).

## 9. Popups, terminal, splitters
| Popup | Value | Source |
|---|---|---|
| Position | centered horizontally, top **75** from the window top; no dimming behind; click outside closes | `workspace/src/modal_layer.rs:279` |
| Command palette | width **570**; file finder **510**; max height 360, shrinks to content | `command_palette.rs:148`, `picker/src/picker.rs:45` |
| Input row | 33.75 high, padding x 9.38, 13.13 **UI font** [inf], no own box; 1 pt line below (`border.variant`) | `picker/src/render.rs` `render_editor` |
| List | 3.75 above and below; rows inset 3.75 with radius 3.75, inner padding 5.63 x 3.75 | `picker.rs:1512`, `list_item.rs` |
| Row height | about 28.7 file finder, about 30.6 palette [inf]; text Default | `file_finder.rs:2466`, `command_palette.rs:761` |
| Row colors | hover `ghost_element.hover`, selected `ghost_element.selected`; matched letters `text.accent`, not bold | `highlighted_label.rs:219` |
| Palette row | command name; keybinding at right; footer with "Change/Add Keybinding…" | `command_palette.rs:810` |
| File finder row | icon 15, name, path (cut at its start), history icon 13.13 at right for recent files; footer: preview toggles, actions menu; preview closed by default, but the last choice is remembered | `file_finder.rs:2466`, `picker/src/footer.rs`, `picker/src/preview.rs:27` |
| Completion menu | width **280 to 540 fixed**, max 12 rows (min 3), padding y 4, inset rows about 23 high [inf]; buffer font 14 with syntax colors, matches bold, detail right after the label in `text.muted`, doc text Small muted at right; no kind icons, no scrollbar | `editor/src/code_context_menus.rs:48`, `:933`, `element.rs:4006` |
| Completion docs | separate box 4 pt away, 260 to 500 wide, padding x 8 | `code_context_menus.rs:49` |
| Hover | after 300 ms, hides 300 ms after leaving; menu surface, padding 7.5; max 120 em x 16 lines, at most half the editor; sits on the line, 10 pt between stacked popovers; prose in UI font, code in buffer font; TypeScript types expanded one level (Bolt) | `hover_popover.rs:39`, `:1544`, `element.rs:4502` |
| Diagnostic popover | above the hover; bg `error.background` etc. over the popup surface, 1 pt `error.border`, radius 7.5, padding 3.75 / 7.5, 30 right for the copy button | `hover_popover.rs:1708` |

| Splitter | Visible | Grab area | Source |
|---|---|---|---|
| Sidebar, terminal | 1 pt `border` | 6 fixed centered on the edge; double click resets the size | `dock.rs:25`, `:1281` |
| Editor panes | 1 pt `pane_group.border` (falls back to `border`) | 4 fixed; min pane 80 wide, 100 high; focused pane is not marked | `pane_group.rs:22`, `:1249` |

| Terminal | Value | Source |
|---|---|---|
| Panel | default height 320, top border 1 pt; toggled from the status bar | `default.json` |
| Header | the same 30 pt tab bar, always visible, without back/forward; right: plus (new terminal at once), split, zoom, gap 1.88, **shown also without focus** | `terminal_view/src/terminal_panel.rs:122` |
| Tab | terminal icon 15 muted + title; tasks show play / check / X | `terminal_view.rs:1665` |
| Text | Google Sans Mono 13, weight 400, line height 1.3 = 17 at 2x; no ligatures; left margin one cell (7.8) | `terminal_element.rs:1270` |
| Cursor | bar, blinks at 500 ms | `terminal_view.rs:78`, `default.json` |

Empty editor area: welcome page, content max 480 wide, logo 42, "Welcome to Bolt"; with a project open only "Get Started" (`workspace/src/welcome.rs`).

## 10. Theme (`assets/themes/bolt_dark/bolt_dark.json`)
Two themes in the file: **Bolt Dark** (opaque, the default) and **Bolt Dark Glass** (same colors, translucent, blurred window).

| Key | Value | Colors |
|---|---|---|
| `background`, `surface.background`, `panel.background`, `elevated_surface.background`, `tab_bar.background`, `tab.inactive_background`, `status_bar.background` | #21252b | sidebar, popups, inactive tabs, footer |
| `editor.background`, `editor.gutter.background`, `toolbar.background`, `tab.active_background`, `title_bar.background`, `terminal.background` | #282c34 | editor, breadcrumbs, title bar, activity bar |
| `border`, `border.variant`, `border.disabled`, `scrollbar.track.border` | #181a1f | every separator |
| `border.focused`, `border.selected`, `panel.focused_border`, `pane.focused_border` | #3e4452 | focus |
| `element.background`, `element.hover`, `ghost_element.hover`, `panel.overlay_hover` | #2c313a | hover |
| `element.active`, `element.selected`, `ghost_element.active`, `ghost_element.selected` | #323842 | pressed, selected |
| `text`, `icon` | #dce0e5 | primary |
| `text.muted`, `icon.muted`, `icon.placeholder` | #a9afbc | secondary |
| `text.placeholder`, `text.disabled`, `icon.disabled`, `editor.invisible` | #878a98 | tertiary |
| `text.accent`, `icon.accent`, `link_text.hover` | #74ade8 | accent |
| `editor.foreground` | #acb2be | plain code |
| `editor.active_line.background` / `editor.highlighted_line.background` | #2c313cbf / #2c313c | current line |
| `editor.line_number` / `editor.active_line_number` / `editor.hover_line_number` | #495162 / #abb2bf / #7f848e | gutter |
| `editor.document_highlight.read_` / `write_` / `bracket_background` | #74ade81a / #555a6366 / #abb2bf30 | occurrences |
| `search.match_background` / `search.active_match_background` | #74ade866 / #e8af7466 | search |
| `scrollbar.thumb.background` / `hover_background` | #4e566660 / #4e5666a0 | thumb |
| `version_control.added` / `modified` / `deleted` / `renamed` / `conflict` | #27a657 / #d3b020 / #e06c76 / #74ade8 / #dec184 | gutter strip, scrollbar, SCM icons |
| `created` / `modified` / `deleted` / `conflict` / `ignored` | #a1c181 / #dec184 / #d07277 / #dec184 / #878a98 | explorer labels (different from `version_control.*`) |
| `error` / `warning` / `info` / `hint` / `success` | #d07277 / #dec184 / #74ade8 / #788ca6 / #a1c181 | statuses; each has `.background` (10%) and `.border` |
| `players[0]` cursor / selection | #528bff / #135564cc | caret, selection |

**Keys the theme leaves out**, filled by the app (`theme/src/default_colors.rs:205`, `theme_settings/src/schema.rs`):
| Key | Effective value |
|---|---|
| `editor.indent_guide`, `panel.indent_guide` | #fefef31b (off-white at 11%) |
| `editor.indent_guide_active`, `panel.indent_guide_active`, `panel.indent_guide_hover` | #fffaed2d (off-white at 18%) |
| `pane_group.border` / `scrollbar.thumb.active_background` | = `border` / = `scrollbar.thumb.background` |
| `editor.diff_hunk.*` | from `version_control.added` / `deleted` at 12%, 6%, 36% |

Terminal ANSI (normal / bright): black #282c34/#636d83, red #e06c75/#ea858b, green #98c379/#aad581, yellow #e5c07b/#ffd885,
blue #61afef/#85c1ff, magenta #c678dd/#d398eb, cyan #56b6c2/#6ed5de, white #abb2bf/#fafafa; text #abb2bf; a dim set also exists.

### Syntax styles (80 names; color groups)
An unknown suffixed name falls back to its parent. Only `emphasis.strong` is bold (700) and only `predictive` is italic: **comments are not italic**.
| Color | Names |
|---|---|
| #7f848e | comment, comment.doc |
| #c678dd | keyword, keyword.operator, .control, .import, .jsdoc; constructor, emphasis, link_uri, operator.arrow, punctuation.special.template |
| #61afef | function, function.method, function.decorator, link_text, selector.id |
| #56b6c2 | operator, function.builtin, function.css, string.escape, string.special.symbol, selector.pseudo, variant, type.enum.member, punctuation.delimiter.jsx |
| #98c379 | string, text.literal |
| #e06c75 | variable, variable.parameter, .jsdoc; property, property.json_key, .readonly; tag, tag.jsx, .doctype; label, title, string.regex, string.special, punctuation.markup, type.unit |
| #e5c07b | type, type.builtin, .class, .jsdoc, .parameter; enum, namespace, constant, variable.special, variable.builtin, tag.component.jsx, punctuation.list_marker |
| #d19a66 | number, boolean, attribute, attribute.jsx, constant.builtin, variable.constant, function.macro, keyword.directive, selector, selector.class, emphasis.strong |
| #abb2bf | punctuation, .bracket, .bracket.html, .bracket.jsx, .delimiter, .delimiter.html, .special; embedded, preproc, property.css, text.jsx |
| #acb2be / #788ca6 / #5a6a87 | primary / hint / predictive |

Language-server semantic tokens are combined with these (`semantic_tokens: combined`), so an editor with only a parser will differ on variables, constants and types.

## 11. Fonts and icons: where they are, can we ship them?
| Asset | Location | License | Ship in an MIT app? |
|---|---|---|---|
| Google Sans Mono (code) | **not in Bolt**: only in `~/Library/Fonts/Google-Sans-Mono-*.ttf` (v1.000, 2020) | Google copyright, no license text in the files | **No**: treat as proprietary; use the installed copy by name, bundle a fallback |
| System UI font (San Francisco) | macOS, asked as `.SystemUIFont` | Apple | Use through the system, never bundle |
| Lilex | `assets/fonts/lilex` | SIL OFL 1.1 (`OFL.txt`) | Yes, with its license; good bundled code fallback |
| IBM Plex Sans | `assets/fonts/ibm-plex-sans` | SIL OFL 1.1, reserved name "Plex" | Yes, with its license |
| Material file icons | `assets/icons/bundled_icon_themes/material_icon_theme` (about 1250 SVG, JSON map: 672 icons, 1381 suffixes, 9416 names, 4659 folders) | Apache-2.0 (`LICENSE` there) | Yes, keep the license file; needs color SVG |
| UI icons | `assets/icons/*.svg`, 16 x 16, single color, stroke about 1.2 | `assets/icons/LICENSES` covers Lucide (ISC) only | Origin of each file is not recorded: **take them from Lucide directly** |
| Theme | `assets/themes/bolt_dark` | the user's own work per `PROGRESS.md`; syntax colors generated from One Dark Pro | The user decides; if the One Dark Pro origin counts, keep its notice |

If Google Sans Mono is missing, the font list falls back to Hasklig, then a system monospace: cell width and gutter change with it.
Not covered: settings window, onboarding, markdown preview, image viewer, git graph and notifications.
