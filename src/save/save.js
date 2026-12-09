/** Progress and records, kept in the browser's localStorage. */
const KEY = 'coup-de-grace-save-v1';

export function loadSave() {
  let s;
  try { s = { best: {}, wins: {}, beaten: {}, difficulty: 1, ...JSON.parse(localStorage.getItem(KEY) || '{}') }; }
  catch { s = { best: {}, wins: {}, beaten: {}, difficulty: 1 }; }
  for (const id of Object.keys(s.wins)) s.beaten[id] = true; // saves from before progression existed
  return s;
}

export function writeSave(s) { try { localStorage.setItem(KEY, JSON.stringify(s)); } catch { /* private mode: no save */ } }

/** Records a finished fight. @returns {boolean} true when it is a new best time */
export function recordFight(s, oppId, result) {
  if (result.winner !== 'player') return false;
  s.wins[oppId] = (s.wins[oppId] ?? 0) + 1;
  s.beaten[oppId] = true;
  const prev = s.best[oppId];
  const isBest = result.method !== 'Décision' && (!prev || result.seconds < prev.seconds);
  if (isBest) s.best[oppId] = { seconds: result.seconds, method: result.method };
  writeSave(s);
  return isBest;
}
