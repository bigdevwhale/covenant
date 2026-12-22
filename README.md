
<div align="center">

<img src="docs/logo.png" width="96" alt="Covenant" />

# Covenant

### A dark card roguelike in a book of dead gods: five fights to the heart of the eclipse

[Website](https://bigdevwhale.github.io/stillcraft/apps/covenant/) · [Download APK](https://github.com/bigdevwhale/covenant/releases/latest/download/Covenant.apk) · [Русский](README.ru.md) · [Changelog](CHANGELOG.md)

</div>

A sister has gone missing in the snow, and a line of wolf tracks leads to a monastery gate. Swear a covenant with one of nine cults and fight your way through five guardians to the god sleeping at the heart of the eclipse. Then decide whether to wake it.

The game is in Russian. No ads, no purchases, no internet.

<p align="center">
<img src="docs/screenshots/0-cover.png" width="160" alt="The cover">
<img src="docs/screenshots/1-cult.png" width="160" alt="Choosing a cult">
<img src="docs/screenshots/2-battle.png" width="160" alt="A fight">
<img src="docs/screenshots/3-map.png" width="160" alt="Three roads">
<img src="docs/screenshots/4-card.png" width="160" alt="A card up close">
<img src="docs/screenshots/5-ending.png" width="160" alt="An ending">
</p>

## How it plays

- **Three places.** The guardian marks its targets. Your creatures strike first and shield you from retaliation. A piercing hit passes up to 3 excess damage through a defender. Boost the defender to block it all.
- **Hold a card.** Tap the bookmark on a card to keep it for the next turn, where it arrives as a fourth card.
- **Sacrifice and awakening.** Give up a creature for mana and damage, and light a rune. Eight runes unlock your god's power once per battle. Wake the god after the fifth victory to use that power twice per battle on separate turns. Refuse to gain 2 extra mana at the start of each battle. The bonus lasts for the rest of the run.
- **Nine cults.** Necromancer, Demonologist, Druid, Puppeteer, Plague Doctor, Fallen Angel, Astrologer, Smith and Vampire. Each has twelve creatures, five spells, a secret spell and a gift of its own.
- **Your own deck.** Before the first fight, build a 12-card deck from your cult's cards: up to three copies of each, one to four spells and at least two creatures that cost 1 mana. After each won fight, take one of three cult cards into the deck or pass.
- **The road.** Three forks with elite foes, a spellcaster's shop with creatures of your own cult, a workshop, encounters with a price, 30 relics in 15 pairs, gifts and two forms of evolution for your cards.
- **Sixth fight.** Defeat at least one elite at a fork and finish the fifth battle with eight runes in the same run. Choose either ending, then select «Дальше» and «Шестой бой».
- **After the end.** Eleven endings, the endless Abyss with its own rules and bosses, and the God of Six Seals once you complete the trials of any six cults.
- **Numbers:** 26 foes, 108 cult creatures and 3 legends, 45 spells, 8 achievements and a chronicle of everything you have found.
- **Portrait and landscape.**

## Build

Godot 4.5.1 (GL Compatibility). Open `project.godot` in the editor, or run the checks headless:

```
godot --headless --path . -s tests/rules.gd --quit-after 2      # battle rules
godot --headless --path . -s tests/hold.gd                      # holding a card
godot --headless --path . -s tests/finale.gd                    # piercing hits, sixth fight and ending bonuses
godot --headless --path . -s tests/tactics.gd -- 200            # 1,200 campaigns per strategy
godot --headless --path . -s tests/god_powers.gd                # six divine powers
godot --headless --path . -s tests/power_balance.gd -- 100      # paired runs with and without powers
godot --headless --path . -s tests/classes.gd                   # nine cults, deck builder and loot
godot --headless --path . -s tests/sim.gd                       # balance bot, 2700 runs
godot --path . --resolution 432x936 -s tests/ui_audit.gd        # screenshots to build/ux
godot --headless --path . --export-debug Android build/covenant.apk
```

The Android export needs the build template in `android/build` (Project → Install Android Build Template), raised to API 36 by `python tools/android_api36.py`.

The full list of checks and the version history (in Russian) are in [docs/DEVLOG.ru.md](docs/DEVLOG.ru.md). Package id: `com.covenant.game`. Pushing a `v*` tag builds a signed APK and an AAB for Google Play in GitHub Actions and publishes a release with the notes from `CHANGELOG.md`.

## License

MIT. Font: Kurale (SIL OFL, `art/OFL-kurale.txt`). Pictures were made with the help of a neural network; prompts are in `art/*.md`.
