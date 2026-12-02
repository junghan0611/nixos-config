# Herdr App — personal desktop defaults

`keys.json` and `settings.json` are writable-file baselines for `~/.config/herdr-app/`. To capture later UI edits, diff those two files against these copies and copy back only intentional changes. On a new host, back up existing files before copying these baselines there. Do not symlink the entire app home or replace it during a rebuild. Customized keys do not automatically receive new upstream defaults.

The captured appearance is dark, with GLG Nerd Font Mono for terminals and UI and zoom 1.2. The saved `terminals` layout theme override was light `graphite`, dark `ink` (no explicit theme override for `main`). To restore the dark override, with the **terminals** layout selected, use `herdr-app do app.theme --name ink`; do not apply it to all layouts. Leave shipped layouts/themes/mods to the app. If personal layouts/themes/mods are added later, capture their authored files separately.

Do not copy `layouts/.state/`, SSH/core machine records, sockets, terminal IDs, view/history, telemetry, generated APIs or mod data into Git. Space membership and remote terminals are runtime state, not preferences.
