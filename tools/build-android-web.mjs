// Prepares www/ for the Android app: the single-file build (dist/coup-de-grace.html) becomes www/index.html.
// Run after tools/build-single.mjs; `npm run android:apk` does both, then Capacitor sync and Gradle.
import { copyFile, mkdir } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
await mkdir(join(root, 'www'), { recursive: true });
await copyFile(join(root, 'dist', 'coup-de-grace.html'), join(root, 'www', 'index.html'));
console.log('www/index.html ready');
