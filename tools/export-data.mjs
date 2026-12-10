// Exports the game data (tuning, difficulty, circuits and opponents) from the web modules to JSON
// for the Godot version (godot/data/*.json). Run: node tools/export-data.mjs
import { writeFile, mkdir } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { TUNING } from '../src/data/tuning.js';
import { DIFFICULTY, DIFFICULTY_ORDER } from '../src/data/difficulty.js';
import { CIRCUITS } from '../src/data/roster.js';
import { PLAYER_LOOK } from '../src/data/player-look.js';
import * as STORY from '../src/data/story.js';
import { TROPHIES } from '../src/data/trophies.js';
import { GLOVES, ITEMS } from '../src/data/gear.js';
import { RULES, CARDS, TOUR, DAILY, SLOWMO, SURVIVAL, MINIGAME, CROWD, ADS, MINIGAMES, DODGE, GETUP } from '../src/data/modes.js';
import { COINS, DEFAULT_CHAMP, OPTIONS, TABS, NICK } from '../src/data/champion.js';

const out = join(dirname(fileURLToPath(import.meta.url)), '..', 'godot', 'data');
await mkdir(out, { recursive: true });
const write = (name, data) => writeFile(join(out, name), JSON.stringify(data, null, 1) + '\n');
await write('tuning.json', TUNING);
await write('difficulty.json', { order: DIFFICULTY_ORDER, levels: DIFFICULTY });
await write('circuits.json', CIRCUITS.map((c) => ({ ...c, opponents: c.opponents.map((o) => o.id) })));
await write('player.json', PLAYER_LOOK);
await write('story.json', { ...STORY });
await write('trophies.json', TROPHIES);
await write('gear.json', { gloves: GLOVES, items: ITEMS });
await write('modes.json', { rules: RULES, cards: CARDS, tour: TOUR, daily: DAILY, slowmo: SLOWMO, survival: SURVIVAL, minigame: MINIGAME, crowd: CROWD, ads: ADS, minigames: MINIGAMES, dodge: DODGE, getup: GETUP });
await write('champion.json', { coins: COINS, champ: DEFAULT_CHAMP, options: OPTIONS, tabs: TABS, nick: NICK });
for (const c of CIRCUITS) for (const o of c.opponents) await write(`opponents/${o.id}.json`, o);
console.log('godot/data written');
