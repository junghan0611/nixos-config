# Herdr App — personal desktop defaults

`keys.json` and `settings.json` are writable-file baselines for `~/.config/herdr-app/`. To capture later UI edits, diff those two files against these copies and copy back only intentional changes. On a new host, back up existing files before copying these baselines there. Do not symlink the entire app home or replace it during a rebuild. Customized keys do not automatically receive new upstream defaults.

The captured appearance is dark, with GLG Nerd Font Mono for terminals and UI and zoom 1.2. The saved `terminals` layout theme override was light `graphite`, dark `ink` (independent of `main`). To restore the dark override, with the **terminals** layout selected, use `herdr-app do app.theme --name ink`; do not apply it to all layouts. Leave shipped layouts/themes/mods to the app. If personal layouts/themes/mods are added later, capture their authored files separately.

## Main desktop: GLG Dracula

`themes/glg-dracula.json` adapts the [Dracula palette](https://draculatheme.com/contribute) to Herdr App's terminal ANSI colors, panel surfaces and agent status colors. From this directory, copy it to the app home with `install -Dm644 themes/glg-dracula.json ~/.config/herdr-app/themes/glg-dracula.json`. With the **main** layout selected, run `herdr-app do app.theme --name glg-dracula`; verify with `herdr-app status`. To restore the previous dark choice, select `graphite` instead. No change is needed on remote cores or in Ghostty.

Do not copy `layouts/.state/`, SSH/core machine records, sockets, terminal IDs, view/history, telemetry, generated APIs or mod data into Git. Space membership and remote terminals are runtime state, not preferences.
