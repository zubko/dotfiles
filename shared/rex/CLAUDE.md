# rex

## Cheat sheet

`cheatsheet.html` is a one-page A4 print of the Rex shortcuts. It is written by hand. `cheatsheet.pdf` is made from it and is gitignored.

After a change to a key binding in `init.lua`:

1. Update the row in `cheatsheet.html`. A key from `init.lua` gets the `mine` class and shows yellow. A built-in key has no class.
2. When a binding hides a built-in shortcut, show only what the key does now.
3. Run `shared/tmux/render-cheatsheet.sh 110 shared/rex/cheatsheet.html`. Look at the preview in `.tmp/`: rows must not wrap or overlap.

`rex keymap` lists only the keys from `init.lua`. The built-in ones are in the "Default Shortcut" tables of https://www.superlogical.com/rex/docs/reference/mac-actions.md. Check them after a Rex update. Compare them with the keys in the Rex app menus too, because the docs can be wrong: they list `ctrl+cmd+f` for full screen, but on this macOS the key is `fn+f`.

The style is the same as the tmux sheet, see `shared/tmux/CLAUDE.md`. Only the header is different. It is a flat geometric poster on a cream background, with no speed lines and no speech bubble: the red Rex head from `rex-head.webp`, a golden sun and gray hills. `grain.webp` is the paper grain. Do not make it look like a cartoon, and do not mention tmux in it.
