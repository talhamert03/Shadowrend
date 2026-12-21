# Shadowrend

**Shadowrend** is a fast-paced action roguelite for mobile. You fight huge hordes, pick a new power every time you level up, call in a dragon, and collect 40 heroes across 10 worlds.

▶ **Google Play:** https://play.google.com/store/apps/details?id=com.alphagames.shadowrend

## Support / Destek
Questions, bug reports, purchase or account issues — email us and we will get back to you within 48 hours.
Sorular, hata bildirimleri, satın alma veya hesap sorunları için bize e-posta gönderin; 48 saat içinde yanıt veririz.

📧 **talhamert38@gmail.com**

## Features
- Survive hordes of hundreds of enemies, wave after wave
- 40 heroes, each with its own weapon, signature skills and SUPER ability
- 10 worlds, each with its own map, enemies and bosses
- A new power choice on every level-up, with evolutions and synergies
- Chests, gear sets, a battle pass, daily missions and events
- Turkish and English languages

## Tech
- **Engine:** Godot 4.5.1 (GDScript). The 3D world uses VAT (vertex animation texture) instanced enemies.
- **Audio:** a custom SFX engine with a compressor and limiter chain, plus a patched Android OpenSL driver (`tools/engine/`)
- **Platforms:** Android (arm64 phones + x86_64 Google Play Games on PC)
- **Backend:** Firebase (`backend/`)

## Project layout
| Folder | Contents |
|---|---|
| `godot/` | Godot project: scenes, scripts, shaders, assets |
| `tools/` | Release script, engine patch, asset baking tools |
| `backend/` | Firebase functions and Firestore rules |
| `game/` | The original web prototype |

## Build
```bash
# one time: build the patched Android engine
tools/engine/build_android_engine.sh
# release build (signing keys come from environment variables and are never committed to the repo)
tools/release.sh <version>
```

## Development
The game is developed by **talhamert03 (Alpha Wolf Games)** together with [Claude Code](https://claude.ai/code).

---

### Türkçe
Shadowrend, mobil için hızlı tempolu bir aksiyon roguelite oyunudur. Dev sürülerle savaşırsın, her seviyede yeni bir güç seçersin, ejderha çağırırsın ve 10 dünyada 40 kahraman toplarsın. Oyun Google Play'de yayında.

## License
MIT. See [LICENSE](LICENSE).
