# Development guidelines

These rules apply to everyone working on this repository, human developers and AI coding agents alike.

## Languages

- Write game code in **GDScript** by default.
- Use another language only where profiling shows GDScript is too slow for a specific part of the game. Whether that will be C# or C++ (GDExtension) is still undecided. Don't introduce either one without the project owner's agreement.

## Cross-platform file paths

Development happens on both Windows and Linux, and the game ships to several platforms. Every path, file name and folder name must work everywhere.

### In code

- Refer to project files with `res://` paths and to saved player data with `user://` paths. Never hard-code an absolute OS path such as `C:\...` or `/home/...`.
- Use forward slashes (`/`) as the separator. Never write a literal backslash (`\`) in a path.
- When you need a real OS path, convert from a Godot path with `ProjectSettings.globalize_path()`. In C# or C++ code, build OS paths with the language's path API (for example `Path.Join` in C# or `std::filesystem::path` in C++). Don't join path strings by hand.
- Treat every path as case-sensitive. Linux and exported game packages are case-sensitive even though Windows is not, so `res://Art/Player.png` and `res://art/player.png` are different files. The case in code must match the case on disk exactly.

### Naming files and folders

- Use `snake_case` for files and folders, for example `player_controller.gd`, `player_controller.tscn` or `ui/main_menu/`. This follows Godot's official style guide.
  - Exception: if C# is ever introduced, C# script files must be named exactly like the class they contain, in `PascalCase`, for example `PlayerController.cs` for `class PlayerController`. Godot requires this.
- Use only lowercase letters, digits, `_`, `-` and `.`, plus capital letters in C# file names. No spaces.
- Never use characters that Windows forbids, `< > : " / \ | ? *`, or end a name with a dot or a space.
- Never use names that Windows reserves, with or without an extension: `CON`, `PRN`, `AUX`, `NUL`, `COM1`–`COM9` and `LPT1`–`LPT9`.
- Never create two files whose names differ only in letter case.
- Keep paths short. Windows limits paths to 260 characters by default, so avoid deeply nested folders and very long names.

### Configuration and tooling

- Don't commit machine-specific absolute paths in project, solution or export files (`project.godot`, `*.csproj`, `export_presets.cfg` and similar). Use paths relative to the project.
- Don't use symbolic links in the repository. They don't work reliably on Windows.
- Helper scripts must run on both Windows and Linux. Either write them in a cross-platform tool (for example a `dotnet` tool or Python), or provide matching `.ps1` and `.sh` versions.
- Line endings are normalized to LF by `.gitattributes`. Don't override it.
