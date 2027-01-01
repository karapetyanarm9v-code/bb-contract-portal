# Contract Portal — Battle Brothers

Optional paid fast travel for an active delivery or caravan escort contract. Designed for Battle Brothers 1.5.2.x with Reforged 0.10.0, MSU 1.9.0 and Modern Hooks 0.7.0. Not an official game or Reforged add-on.

## Install the mod

Download `mod_art_contract_teleport-1.1.0.zip` from this repository or its releases, close the game, back up your save, remove older versions of this mod, and place the ZIP **unextracted** in `Battle Brothers/data`. Keep all dependencies installed. No new campaign is required by design; confirm behavior on a copied save first.

- Open **Mod Settings → Портал по контракту → Стоимость портала → Цена портала (%)** in the MSU settings menu.
- Choose **1–100%** in whole-percent increments (default **15%**). The new slider is managed by MSU.
- With an active delivery or caravan escort contract on the world map, press **Ctrl+Alt+T** (Latin T). The confirmation dialog shows the current percentage, fee, and remaining crowns.
- Cost is the advance plus guaranteed completion reward, multiplied by the chosen percentage, rounded upward to a whole crown. Conditional enemy bounties are excluded. Example: 110 crowns at 15% → 17 crowns; at 25% → 28 crowns.
- The purchase is revalidated before moving the party. Changing the percentage or reward before confirmation cancels the ticket rather than silently charging a different price.
- The existing game logic processes the arrival, rewards and relationships. Caravan and party travel together. No teleport in combat, camp, towns, other contract types, special contract stages, with stolen cargo, or unavailable caravans. One portal per contract.

### Русская инструкция

Подробная инструкция: [README_ARTTP.txt](README_ARTTP.txt). Ползунок цены в MSU: **от 1% до 100%**, стандартные 15%, шаг 1%. Мод совместим по структуре с Reforged 0.10.0, но реальный запуск игры не выполнялся.

## Build and tests

The source files at the root are original mod code; `build.py` packages them into the correct in-game ZIP paths. No Battle Brothers/Reforged/MSU code is distributed here.

```sh
python3 build.py
# Tests require Node.js 24 and a local clone of BB Mod Lab:
git clone --depth 1 --branch v0.1.0-beta.1 https://github.com/karapetyanarm9v-code/bb-mod-lab.git
BB_MOD_LAB_PATH=./bb-mod-lab node test.cjs
```

On Windows PowerShell, set `$env:BB_MOD_LAB_PATH = './bb-mod-lab'` before running `node test.cjs`.

The 1.1.0 build passed Squirrel compilation for both game scripts and 61 mock/registration checks, including dynamic slider values, rounding and revalidation. Those checks use the real mod code through the independent Squirrel WASM test harness, with simulated game interfaces. **No in-game integration run** was performed. For bugs, report your game and mod versions, the slider value and relevant log excerpt (remove personal data).

## Dependencies

- [MSU](https://github.com/MSUTeam/MSU/releases/tag/1.9.0)
- [Modern Hooks](https://github.com/MSUTeam/Modern-Hooks/releases/tag/0.7.0)
- [Reforged](https://github.com/Battle-Modders/mod-reforged)

The mod uses the documented MSU range setting API. Only original mod and test code is covered by the [MIT license](LICENSE); upstream projects have their own licenses. External libraries are separate requirements.
