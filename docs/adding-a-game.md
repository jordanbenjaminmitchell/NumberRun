# Adding a game that was made on its own

Alchemist Apprentice is finished in its own Godot project and then moved in with one command. The app has its place ready: a cabinet in the arcade that shows up as soon as the folder `alchemy` is there.

```sh
python3 tools/add_alchemy.py /path/to/Alchemist-Apprentice-Godot picture.png
```

The picture is for the screen of the cabinet: any screenshot, the middle is used.

## What the tool does

- Copies the game into `alchemy`, without notes and saves. Its tests come along, but stay out of the finished app.
- Changes every `res://` path, and sends `res://user-data/` and `user://` to a folder of the player who is playing. Every player has their own run and grimoire.
- Turns quitting into going back to the arcade.
- Writes `alchemy/guest.json` with the size of its screen, taken from its `project.godot`.
- Puts in the crew the way they look in the app today.
- Loads every script once, and lists everything that needs a look.

## What the game has to keep to

- **Godot 4.8**, the Compatibility renderer, and one main scene. Landscape. 1280 by 720 with `aspect = "expand"` fits the phones best; 1280 by 800 works too, with bars at the sides.
- **No autoloads and no input actions** in its `project.godot`, because those belong to the whole app. Its own scripts can `preload` each other.
- **It leaves the app alone:** no window size, full screen, frame rate, orientation or time scale. Extra sound buses get names that start with `AA_`.
- **`var app`** in the main script is filled in by the app. It is empty when the game runs by itself.
- **`func step_back() -> bool`** in the main script: close what is open, or pause, and return true. Return false when there is nothing to go back to, and the app leaves. The back swipe and Esc both end up there.
- **Leave at any moment without losing anything:** save the run at every step, not only with a button.
- **One finger is enough:** nothing that needs a right click, a key or hovering. Buttons at least 64 units high.
- **`grimoire.json`** keeps `bound_essences` (a list) and `furthest_night` (a number). The cabinet shows the best of the family from those.
- **The look:** fonts `res://fonts/Grandstander-Black.ttf` for names and numbers and `res://fonts/Andika-Bold.ttf` for reading, cream paper `fbf3e0`, ink `2a2622`, and red `c4472d`, orange `d9692a`, gold `e9b23b`, green `4e7f4b`, blue `2f5d8a`, purple `6a4a86`, pink `b0476a`. `pocket/src/ui/paper.gd` has the paper panels, buttons and tags ready to copy.

## Two mistakes in the 1.0.0 package

The Godot project in `Alchemist-Apprentice-Full-Game-1.0.0.zip` does not start as it is. Two small fixes, and it runs in Godot 4.8 without errors:

- `scripts/potions.gd`: `extends RefCounted` has to be the first line, above the `const ComboBalance` line.
- `scripts/rivals.gd`, in `description()`: the bracket after `%.0f HP` closes the string too early. It should be `return ("Day %d: "+title(route)+" (%s, %.0f HP), arrives at 8s ... %s")%[day,info.aspects,info.hp,info.tell,effect,...]`.
