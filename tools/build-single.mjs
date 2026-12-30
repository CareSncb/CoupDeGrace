// Builds dist/coup-de-grace.html: the whole game in one file that opens by double-click (no server).
// It concatenates the ES modules in dependency order and removes import/export keywords.
import { readFile, writeFile, mkdir, readdir } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const ORDER = [
  'core/rng.js', 'core/hit-resolve.js', 'core/player.js', 'core/opponent-ai.js', 'core/match.js',
  'data/tuning.js', 'data/modes.js', 'data/difficulty.js', 'data/opponents/metronome.js', 'data/opponents/bronze.js', 'data/opponents/argent.js', 'data/opponents/or.js', 'data/opponents/platine.js',
  'data/opponents/legendes.js', 'data/opponents/sauvage.js', 'data/opponents/foraine.js',
  'data/opponents/frisson.js', 'data/opponents/maison.js', 'data/opponents/aventure.js',
  'data/opponents/bizarre.js', 'data/opponents/secret.js', 'data/throws.js', 'data/roster.js', 'data/player-look.js',
  'render/retro.js', 'render/rig.js', 'render/boxer-atlas-data.js', 'render/sprite-boxer.js', 'render/animator.js', 'render/arena.js', 'render/fx.js', 'render/renderer.js',
  'ui/hud.js', 'ui/screens.js', 'input/input.js', 'audio/sfx.js', 'save/save.js', 'main.js',
];

const names = new Map();
let js = '';
for (const f of ORDER) {
  let src = await readFile(join(root, 'src', f), 'utf8');
  src = src.replace(/^import .*?;\s*$/gm, '').replace(/^export /gm, '');
  for (const m of src.matchAll(/^(?:const|let|class|function) ([A-Za-z_$][\w$]*)/gm)) {
    if (names.has(m[1])) throw new Error(`Name clash: ${m[1]} in ${f} and ${names.get(m[1])}`);
    names.set(m[1], f);
  }
  js += `\n// ---- ${f} ----\n${src}`;
}
// The single-file build embeds the actual sprite atlas binaries for offline play.
for (const name of (await readdir(join(root,'godot/assets/sprites'))).filter(name=>name.endsWith('.png'))) {
  const path = 'godot/assets/sprites/' + name;
  js = js.replace(path, 'data:image/png;base64,' + (await readFile(join(root,path))).toString('base64'));
}
const retroFont = (await readFile(join(root, 'godot/assets/grace_arcade.ttf'))).toString('base64');
const html = (await readFile(join(root, 'index.html'), 'utf8'))
  .replace('godot/assets/grace_arcade.ttf', 'data:font/ttf;base64,' + retroFont)
  .replace('<script type="module" src="src/main.js"></script>', () => `<script>\n(() => {\n'use strict';\n${js}\n})();\n</script>`);
await mkdir(join(root, 'dist'), { recursive: true });
await writeFile(join(root, 'dist', 'coup-de-grace.html'), html);
console.log(`dist/coup-de-grace.html (${Math.round(html.length / 1024)} Kio, ${ORDER.length} modules)`);
