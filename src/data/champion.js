/**
 * MON CHAMPION: the player's own boxer. Every option below is a choice on the editor screen; an
 * option with a price is bought once with coins (pièces), earned by fighting (COINS), then stays.
 * The save keeps the choice in `champ` ({ name, nickname, skin, hairStyle, hair, eyes, face, hat,
 * shorts, trim, cry }), the coins in `coins` and the bought option ids in `owned` ("hat:crown").
 * Coins are only earned in the game; there is no real money anywhere.
 */

/** Coins won at the end of a fight. */
export const COINS = { win: 30, loss: 10, ko: 10, perfect: 25, firstWin: 50, knockdown: 3 };

/** The default champion: the boxer of the first versions. */
export const DEFAULT_CHAMP = {
  name: '', nickname: '', skin: 'cuivre', hairStyle: 'short', hair: 'noir', eyes: 'brun', face: 'rien',
  hat: 'rien', shorts: 'turquoise', trim: 'blanc', cry: 'attaque',
};

export const OPTIONS = {
  skin: [
    { id: 'clair', name: 'Clair', skin: '#f2c9a6', shade: '#c99472' },
    { id: 'peche', name: 'Pêche', skin: '#e8b08a', shade: '#b87e5a' },
    { id: 'dore', name: 'Doré', skin: '#d9a066', shade: '#a8723e' },
    { id: 'cuivre', name: 'Cuivre', skin: '#c98a62', shade: '#93603f' },
    { id: 'brun', name: 'Brun', skin: '#9a6440', shade: '#6c4128' },
    { id: 'ebene', name: 'Ébène', skin: '#6b4128', shade: '#472816' },
    { id: 'vert', name: 'Martien', skin: '#8fd16a', shade: '#5a9a3e', price: 150 },
    { id: 'bleu', name: 'Schtroumpf', skin: '#7fb6ff', shade: '#4a7cc8', price: 150 },
  ],
  hairStyle: [
    { id: 'short', name: 'Hérissés' }, { id: 'slick', name: 'Plaqués' }, { id: 'buzz', name: 'Ras' },
    { id: 'bald', name: 'Chauve' }, { id: 'afro', name: 'Afro' }, { id: 'bun', name: 'Chignon' },
    { id: 'ponytail', name: 'Queue de cheval' }, { id: 'long', name: 'Longs' },
    { id: 'mohawk', name: 'Crête', price: 60 },
  ],
  hair: [
    { id: 'noir', name: 'Noir', color: '#2a1c14' }, { id: 'chatain', name: 'Châtain', color: '#6a4026' },
    { id: 'roux', name: 'Roux', color: '#c4562a' }, { id: 'blond', name: 'Blond', color: '#e8c25a' },
    { id: 'gris', name: 'Gris', color: '#b8b4b0' },
    { id: 'bleu', name: 'Bleu électrique', color: '#2f7bff', price: 80 },
    { id: 'rose', name: 'Rose bonbon', color: '#ff6fb5', price: 80 },
    { id: 'vert', name: 'Vert fluo', color: '#5be05b', price: 80 },
    { id: 'violet', name: 'Violet', color: '#8a4fd8', price: 80 },
  ],
  eyes: [
    { id: 'brun', name: 'Bruns', color: '#4a2e1a' }, { id: 'noir', name: 'Noirs', color: '#1a1214' },
    { id: 'vert', name: 'Verts', color: '#3d8a4a' }, { id: 'bleu', name: 'Bleus', color: '#3a6ac8' },
    { id: 'gris', name: 'Gris', color: '#7a8088' },
  ],
  face: [
    { id: 'rien', name: 'Rien', acc: [] },
    { id: 'taches', name: 'Taches de rousseur', acc: ['freckles'] },
    { id: 'moustache', name: 'Moustache', moustache: true },
    { id: 'barbe', name: 'Barbe', acc: ['beard'] },
    { id: 'cicatrice', name: 'Cicatrice', acc: ['scar'], price: 40 },
    { id: 'monocle', name: 'Monocle', acc: ['monocle'], price: 70 },
    { id: 'lunettes', name: 'Lunettes d’aviateur', acc: ['goggles'], price: 90 },
    { id: 'nez', name: 'Nez de clown', acc: ['clownnose'], price: 50 },
    { id: 'mamie', name: 'Lunettes de mamie', acc: ['glasses'], price: 60 },
    { id: 'tetine', name: 'Tétine', acc: ['pacifier'], price: 60 },
    { id: 'crocs', name: 'Dents de vampire', acc: ['fangs'], price: 90 },
    { id: 'mime', name: 'Maquillage de mime', acc: ['mimepaint'], paint: ['#f4f1ec', '#c8c4bc'], price: 120 },
    { id: 'perroquet', name: 'Perroquet sur l’épaule', acc: ['parrot'], price: 250 },
  ],
  hat: [
    { id: 'rien', name: 'Rien', acc: [] },
    { id: 'bandeau', name: 'Bandeau', acc: ['headband'] },
    { id: 'bandana', name: 'Bandana', acc: ['bandana'], price: 50 },
    { id: 'fleur', name: 'Fleur', acc: ['flower'], price: 60 },
    { id: 'toque', name: 'Toque de chef', acc: ['toque'], price: 80 },
    { id: 'casque', name: 'Casque de roller', acc: ['helmet'], price: 100 },
    { id: 'oreilles', name: 'Oreilles de kangourou', acc: ['ears'], price: 120 },
    { id: 'dino', name: 'Capuche dino', acc: ['dinohood'], price: 200 },
    { id: 'couronne', name: 'Couronne', acc: ['crown'], price: 300 },
    { id: 'beret', name: 'Béret', acc: ['beret'], price: 70, hairStyle: 'buzz' },
    { id: 'bonnet', name: 'Bonnet de bébé', acc: ['bonnet'], price: 80, hairStyle: 'buzz' },
    { id: 'bigoudis', name: 'Bigoudis', acc: ['curlers'], price: 90 },
    { id: 'antennes', name: 'Antennes d’abeille', acc: ['antennae'], price: 110 },
    { id: 'nounours', name: 'Oreilles de nounours', acc: ['bearears'], price: 120 },
    { id: 'casque_audio', name: 'Casque de DJ', acc: ['headphones'], price: 150 },
    { id: 'haut_forme', name: 'Haut-de-forme', acc: ['tophat'], price: 180, hairStyle: 'buzz' },
    { id: 'pirate', name: 'Bicorne de pirate', acc: ['bicorne'], price: 200, hairStyle: 'buzz' },
    { id: 'yeti', name: 'Capuche de yéti', acc: ['furhood'], price: 220, hairStyle: 'bald' },
    { id: 'heaume', name: 'Heaume de chevalier', acc: ['knighthelm'], price: 280, hairStyle: 'bald' },
    { id: 'astronaute', name: 'Casque d’astronaute', acc: ['spacehelm'], price: 350, hairStyle: 'buzz' },
    { id: 'robot', name: 'Tête de robot', acc: ['robothead'], price: 400, hairStyle: 'bald' },
  ],
  shorts: [
    { id: 'turquoise', name: 'Turquoise', color: '#0f8f7a' }, { id: 'rouge', name: 'Rouge', color: '#c8202c' },
    { id: 'bleu', name: 'Bleu', color: '#1f4fc0' }, { id: 'noir', name: 'Noir', color: '#1c1820' },
    { id: 'blanc', name: 'Blanc', color: '#ece8de' }, { id: 'jaune', name: 'Jaune', color: '#f0b81c' },
    { id: 'violet', name: 'Violet', color: '#6a2fb0', price: 40 }, { id: 'rose', name: 'Rose', color: '#ff5fa8', price: 40 },
    { id: 'or', name: 'Or', color: '#e3b23c', price: 150 },
  ],
  trim: [
    { id: 'blanc', name: 'Blanc', color: '#f4f1e8' }, { id: 'or', name: 'Doré', color: '#ffd23a' },
    { id: 'noir', name: 'Noir', color: '#18121c' }, { id: 'rouge', name: 'Rouge', color: '#e02a36' },
    { id: 'cyan', name: 'Cyan', color: '#39e6ff' },
  ],
  cry: [
    { id: 'attaque', name: 'À L’ATTAQUE !' }, { id: 'pret', name: 'PRÊT À COGNER !' },
    { id: 'tremble', name: 'TREMBLE, GROS BALOURD !' }, { id: 'banane', name: 'BANANE POWER !' },
    { id: 'patate', name: 'PATATE DE FORAIN !' }, { id: 'dodo', name: 'AU DODO !' },
    { id: 'cocorico', name: 'COCORICOOO !', price: 30 }, { id: 'pizza', name: 'QUATRE FROMAGES !', price: 30 },
    { id: 'tonnerre', name: 'PAR LA BARBE DU TONNERRE !', price: 30 },
  ],
};

/** The order of the editor's tabs, with their titles. */
export const TABS = [
  ['skin', 'Peau'], ['hairStyle', 'Coiffure'], ['hair', 'Cheveux'], ['eyes', 'Yeux'], ['face', 'Visage'],
  ['hat', 'Chapeau'], ['shorts', 'Short'], ['trim', 'Liseré'], ['cry', 'Cri'],
];

/** Nickname generator: "Le" + a noun + a complement ("La Tornade en Pyjama"). */
export const NICK = {
  nouns: [['Le', 'Marteau'], ['La', 'Tornade'], ['Le', 'Tigre'], ['La', 'Fusée'], ['Le', 'Bulldozer'], ['La', 'Panthère'],
    ['Le', 'Ouragan'], ['La', 'Comète'], ['Le', 'Petit Volcan'], ['La', 'Foudre'], ['Le', 'Yéti'], ['La', 'Baleine'],
    ['Le', 'Hérisson'], ['La', 'Mangouste'], ['Le', 'Croissant'], ['La', 'Sardine']],
  tails: ['des Docks', 'en Pyjama', 'du Phare', 'Masqué', 'Sauvage', 'à Roulettes', 'du Dimanche', 'Furieux', 'en Chocolat',
    'de la Cantine', 'du Grenier', 'Turbo', 'Atomique', 'qui Pique', 'du Quartier', 'en Tongs'],
};

/** The option `id` of `kind`, or the first one. */
export function option(kind, id) {
  return OPTIONS[kind].find((o) => o.id === id) ?? OPTIONS[kind][0];
}

/** Whether an option can be worn: free, or bought in this save. */
export function owned(kind, opt, save) {
  return !opt.price || (save.owned ?? []).includes(`${kind}:${opt.id}`);
}

/**
 * Buys an option: returns a new save with the coins spent and the option owned, or null when it is
 * free, already owned, or too dear.
 */
export function buy(save, kind, opt) {
  if (!opt.price || owned(kind, opt, save) || (save.coins ?? 0) < opt.price) return null;
  return { ...save, coins: save.coins - opt.price, owned: [...(save.owned ?? []), `${kind}:${opt.id}`] };
}

/**
 * Coins for a finished fight. r: { won, ko (he was counted out), perfect (no damage taken),
 * knockdowns (his falls), firstWin (first win against him) }.
 */
export function fightCoins(r, C = COINS) {
  if (!r.won) return C.loss + C.knockdown * (r.knockdowns ?? 0);
  return C.win + (r.ko ? C.ko : 0) + (r.perfect ? C.perfect : 0) + (r.firstWin ? C.firstWin : 0) + C.knockdown * (r.knockdowns ?? 0);
}

/** The look of a champion for BoxerView (the player's look fields, gloves aside). */
export function champLook(champ) {
  const c = { ...DEFAULT_CHAMP, ...champ };
  const skin = option('skin', c.skin), face = option('face', c.face), hat = option('hat', c.hat);
  // a hat may squash the hair (hairStyle), a face paint may cover the skin (paint: [skin, shade])
  return {
    skin: face.paint?.[0] ?? skin.skin, skinShade: face.paint?.[1] ?? skin.shade, hair: option('hair', c.hair).color,
    hairStyle: hat.hairStyle ?? option('hairStyle', c.hairStyle).id,
    eyes: option('eyes', c.eyes).color, shorts: option('shorts', c.shorts).color, trim: option('trim', c.trim).color,
    moustache: !!face.moustache, acc: [...(face.acc ?? []), ...(hat.acc ?? [])], jaw: 'square', nose: 'button',
  };
}
