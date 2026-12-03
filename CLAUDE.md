# Roblox-spel, byggda via Claude

Spelet byggs helt härifrån. Koden ligger i filer, Rojo synkar den till Roblox Studio, och Claude styr Studio via Roblox Studio MCP (`Roblox_Studio` i `.mcp.json`).

## Struktur

- `src/server/` → ServerScriptService.Server (`*.server.luau` = Script)
- `src/client/` → StarterPlayer.StarterPlayerScripts.Client (`*.client.luau` = LocalScript)
- `src/shared/` → ReplicatedStorage.Shared (`*.luau` = ModuleScript)
- `docs/game.md` – speldesignen. Läs den först, uppdatera den när designen ändras.
- `default.project.json` – Rojo-trädet. Nya toppmappar läggs till här.

## Arbetssätt

1. Läs `docs/game.md`. Saknas något avgörande om spelet, fråga.
2. Skriv all kod i `src/`. Redigera aldrig skript i Studio via MCP (`multi_edit`) – Rojo skriver över dem. MCP används för att se, testa och bygga världen.
3. Världen (parts, terräng, modeller, UI-instanser) byggs via `execute_luau` med `datamodel_type = "Edit"`, eller som kod i `src/` om den ska skapas vid körning. Spara med `save_place`.
4. Testa varje ändring:
   - `start_stop_play` för att starta speltest
   - `get_console_output` för fel och `print`
   - `screen_capture` för att se resultatet
   - `character_navigation` / `user_keyboard_input` för att spela
   - `start_stop_play` igen för att stoppa
5. Kör `selene src` och `stylua src` innan en ändring räknas som klar.
6. Publicera aldrig spelet. Det gör människan i Studio.

## Kodregler

- Luau med `--!strict` där det går.
- All tillit på servern: klienten skickar bara avsikter via RemoteEvents, servern validerar.
- Tal som styr spelkänslan (hastighet, skada, tider) i `src/shared/Config.luau`.
- `game:GetService(...)` överst i varje fil.

## Starta en arbetsdag

```powershell
.\dev.cmd
```

`dev.cmd` kör `dev.ps1` (som Windows annars blockerar). Skriptet bygger `game.rbxl` från `src/`, öppnar den i Studio och kör `rojo serve`. Koden i Studio är alltså aktuell direkt, och med Connect i Rojo-pluginet synkas ändringar medan man kodar. `game.rbxl` byggs om varje gång: det som bara sparats i Studio försvinner, så allt ska ligga i `src/`.

Första gången, efter att Studio installerats: `rojo plugin install`. Kontrollera att Studio MCP är på (Assistant → ... → Manage MCP Servers).
