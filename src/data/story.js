/**
 * Story mode: Nino, a kid from the Docks, climbs the four circuits with Papy Rocco, the old coach
 * of the Phare gym, up to the Empress. Original story.
 *
 * Each line: { who, mood, text }. who: 'nino', 'rocco', or an opponent id (shown on the right).
 * mood: a face from the animator's MOODS (focus, confident, jolly, angry, shout, smug, tired,
 * pain, panic, taunt, victory...). Pages are played in order; a fight comes after its `before` lines.
 */

/** People who are not boxers of the roster. */
export const CAST = {
  nino: { name: 'NINO', side: 'left' },
  rocco: {
    name: 'PAPY ROCCO', side: 'left',
    look: { skin: '#d9a07a', skinShade: '#a8704f', hair: '#d8d4cc', hairStyle: 'bald', moustache: true, brows: 'flat', eyes: '#3a2a20', jaw: 'square', nose: 'broad', acc: ['scar'] },
  },
};

export const PROLOGUE = [
  { who: 'rocco', mood: 'tired', text: 'La salle du Phare ferme à la fin de la saison. Quarante ans de sueur, et on va en faire un parking.' },
  { who: 'nino', mood: 'angry', text: 'Pas question ! C’est ici que j’ai appris à tenir debout. On ne la laissera pas tomber.' },
  { who: 'rocco', mood: 'focus', text: 'Il n’y a qu’un moyen : qu’un boxeur du Phare décroche la couronne. Celle de l’Impératrice.' },
  { who: 'nino', mood: 'confident', text: 'Alors c’est moi. Quatre circuits, seize combats. Je les monte tous.' },
  { who: 'rocco', mood: 'jolly', text: 'Ha ! Tu as la tête aussi dure que moi à ton âge. Mets tes gants, gamin. On commence par le Bronze.' },
];

export const CHAPTERS = {
  bronze: {
    title: 'CHAPITRE 1', subtitle: 'LE CIRCUIT BRONZE',
    lines: [
      { who: 'rocco', mood: 'focus', text: 'Le Bronze, c’est là où tout le monde commence. Et là où la plupart s’arrêtent.' },
      { who: 'nino', mood: 'confident', text: 'Pas moi.' },
    ],
  },
  argent: {
    title: 'CHAPITRE 2', subtitle: 'LE CIRCUIT ARGENT',
    lines: [
      { who: 'rocco', mood: 'confident', text: 'Le quartier parle de toi, Nino. Les gamins collent ta photo sur les murs du Phare.' },
      { who: 'nino', mood: 'jolly', text: 'Sérieux ? Alors il faut que je sois à la hauteur de la photo.' },
      { who: 'rocco', mood: 'focus', text: 'L’Argent ne pardonne rien. Ici, chaque boxeur a un truc. Trouve-le avant qu’il te trouve.' },
    ],
  },
  or: {
    title: 'CHAPITRE 3', subtitle: 'LE CIRCUIT OR',
    lines: [
      { who: 'rocco', mood: 'tired', text: 'Il y a dix ans, j’étais assis dans le coin d’un boxeur du Phare, au circuit Or. Il n’est jamais allé plus loin.' },
      { who: 'nino', mood: 'focus', text: 'Moi, j’irai plus loin. Pour lui aussi.' },
    ],
  },
  platine: {
    title: 'CHAPITRE 4', subtitle: 'LE CIRCUIT PLATINE',
    lines: [
      { who: 'rocco', mood: 'focus', text: 'Le Platine. Les lumières, les caméras, le monde entier qui regarde.' },
      { who: 'nino', mood: 'panic', text: 'J’ai les jambes qui tremblent, Papy.' },
      { who: 'rocco', mood: 'jolly', text: 'Tant mieux. Ça veut dire qu’elles sont encore là. Allez, au boulot.' },
    ],
  },
};

/** One entry per fight, in circuit order. */
export const FIGHTS = [
  { opp: 'metronome',
    before: [
      { who: 'metronome', mood: 'smug', text: 'Un débutant. Un, deux, trois… tu seras par terre avant la mesure suivante.' },
      { who: 'rocco', mood: 'focus', text: 'Il boxe en rythme, comme une horloge. Écoute le tempo, et frappe entre deux temps.' },
      { who: 'nino', mood: 'confident', text: 'Entre deux temps. Compris.' },
    ],
    win: [{ who: 'metronome', mood: 'down', text: 'Hors tempo… complètement hors tempo… et pourtant ça marche.' }] },
  { opp: 'pia',
    before: [
      { who: 'pia', mood: 'taunt', text: 'Tu viens des Docks ? Moi, je viens d’un endroit où le vent te gifle toute la journée.' },
      { who: 'nino', mood: 'confident', text: 'Ici aussi, il y a du vent. Il s’appelle Nino.' },
      { who: 'rocco', mood: 'jolly', text: 'Pff. Garde tes répliques pour la conférence de presse, et surveille ses changements de pied.' },
    ],
    win: [{ who: 'pia', mood: 'tired', text: 'Trop lent, hein ? Bon… c’est moi qui étais trop lente. Encore.' }] },
  { opp: 'brioche',
    before: [
      { who: 'brioche', mood: 'jolly', text: 'Tu veux une chouquette avant de prendre ta raclée ? C’est la maison qui offre.' },
      { who: 'nino', mood: 'panic', text: 'Papy… il a vraiment un croissant dans son short ?' },
      { who: 'rocco', mood: 'focus', text: 'Et il le mange en plein combat. Frappe-le la bouche pleine, c’est là qu’il ne voit rien venir.' },
    ],
    win: [{ who: 'brioche', mood: 'dizzy', text: 'Mes… mes chouquettes… Tu reviendras goûter, hein ? Promis ?' }] },
  { opp: 'ixchel',
    before: [
      { who: 'ixchel', mood: 'confident', text: 'Championne du Bronze. Mes pieds parlent avant mes poings. Tu sais lire la danse ?' },
      { who: 'rocco', mood: 'focus', text: 'Elle feinte tout le temps. Ses vrais coups partent sur un claquement de talon. Écoute le talon.' },
      { who: 'nino', mood: 'focus', text: 'Le talon, pas les mains. Le talon…' },
    ],
    win: [
      { who: 'ixchel', mood: 'smug', text: 'Tu m’as eue au contre-pied. La ceinture de Bronze est à toi. Ne la laisse pas rouiller.' },
      { who: 'rocco', mood: 'victory', text: 'Champion du Bronze ! Le Phare a un champion, mes amis ! Le premier depuis dix ans !' },
    ] },
  { opp: 'volt',
    before: [
      { who: 'volt', mood: 'taunt', text: 'Mes gants stockent l’électricité de la foule. Plus ils crient, plus je suis chargé ! Bzzz !' },
      { who: 'nino', mood: 'panic', text: 'C’est vrai, ça ?' },
      { who: 'rocco', mood: 'smug', text: 'Bien sûr que non. Mais quand il recharge, il ne se protège plus. Court-circuite-le.' },
    ],
    win: [{ who: 'volt', mood: 'dizzy', text: 'Surtension… les fusibles… j’aurais dû mettre un disjoncteur…' }] },
  { opp: 'mirela',
    before: [
      { who: 'mirela', mood: 'smug', text: 'Tout ce que tu fais, je le fais mieux. Je suis ton reflet, Nino. En plus joli.' },
      { who: 'rocco', mood: 'focus', text: 'Elle protège ce que tu vises et te renvoie ton coup. Alors vise ce qu’elle ne regarde pas.' },
    ],
    win: [{ who: 'mirela', mood: 'pain', text: 'Le miroir s’est fendu… Personne ne m’avait jamais surprise. Bravo.' }] },
  { opp: 'toro',
    before: [
      { who: 'toro', mood: 'angry', text: 'Je ne contourne rien. Je traverse. Les murs, les cordes, et toi.' },
      { who: 'nino', mood: 'panic', text: 'Il est grand comme une porte de hangar…' },
      { who: 'rocco', mood: 'focus', text: 'Une porte, ça ne tourne pas. Esquive sa charge, laisse-le finir dans les cordes, et cogne.' },
    ],
    win: [{ who: 'toro', mood: 'tired', text: 'Tu es la première chose que je n’ai pas réussi à traverser. Respect, petit.' }] },
  { opp: 'constance',
    before: [
      { who: 'constance', mood: 'focus', text: 'Vingt-cinq victoires, zéro défaite. Attaque. Je t’attends.' },
      { who: 'rocco', mood: 'focus', text: 'Elle pare tout, puis elle punit. Ne lui donne rien. Attends son estocade, et réponds au visage.' },
      { who: 'nino', mood: 'confident', text: 'Si elle attend, j’attendrai aussi. On verra qui craque.' },
    ],
    win: [
      { who: 'constance', mood: 'pain', text: 'Touchée. Vraiment touchée. Ma première défaite… je m’en souviendrai.' },
      { who: 'rocco', mood: 'victory', text: 'Champion de l’Argent ! Gamin, les journaux ont écrit ton nom en entier !' },
    ] },
  { opp: 'kazimir',
    before: [
      { who: 'kazimir', mood: 'focus', text: '…' },
      { who: 'nino', mood: 'panic', text: 'Il ne dit rien. Il ne bouge pas un sourcil. C’est flippant.' },
      { who: 'rocco', mood: 'focus', text: 'Sur la glace, on ne montre rien. Mais quand il prépare sa stalactite, il se découvre au corps.' },
    ],
    win: [{ who: 'kazimir', mood: 'tired', text: '… Bien.' }, { who: 'nino', mood: 'jolly', text: 'Il a parlé ! Papy, il a parlé !' }] },
  { opp: 'lulu',
    before: [
      { who: 'lulu', mood: 'jolly', text: 'Salut mon chou ! Tout ce qui part revient, tu sais ? Surtout mes crochets !' },
      { who: 'rocco', mood: 'focus', text: 'Ses coups larges reviennent par l’autre côté. Quand elle lance, attrape-la au vol.' },
    ],
    win: [{ who: 'lulu', mood: 'dizzy', text: 'Ouille… celui-là, il n’est pas revenu. Tu me le rends, mon boomerang ?' }] },
  { opp: 'notaire',
    before: [
      { who: 'notaire', mood: 'smug', text: 'Article premier : tu esquives à gauche trois fois sur cinq. Tout est consigné. Tout.' },
      { who: 'nino', mood: 'angry', text: 'Il m’a espionné ?!' },
      { who: 'rocco', mood: 'smug', text: 'Alors change tes habitudes, et frappe-le quand il sort son tampon. Vice de forme, maître.' },
    ],
    win: [{ who: 'notaire', mood: 'pain', text: 'Ce combat est… nul et non avenu… je ferai appel… aïe.' }] },
  { opp: 'amaru',
    before: [
      { who: 'amaru', mood: 'confident', text: 'J’ai appris à boxer là où l’air manque. Regarde en l’air, Nino. Trop tard.' },
      { who: 'rocco', mood: 'tired', text: 'C’est lui qui a arrêté mon dernier boxeur, il y a dix ans. Il bondit plus haut que les cordes.' },
      { who: 'nino', mood: 'focus', text: 'Alors je l’attendrai à l’atterrissage. Pour toi, Papy.' },
    ],
    win: [
      { who: 'amaru', mood: 'tired', text: 'Tu as cassé mon aile. Ton vieux peut être fier : tu es allé plus haut que moi.' },
      { who: 'rocco', mood: 'jolly', text: 'Champion de l’Or… Pardon, gamin, j’ai une poussière dans l’œil. Une grosse poussière.' },
    ] },
  { opp: 'hana',
    before: [
      { who: 'hana', mood: 'focus', text: 'Je frappe entre l’éclair et le tonnerre. Tu as cligné des yeux ?' },
      { who: 'rocco', mood: 'focus', text: 'Quand elle prend son élan, elle disparaît. Ne cherche pas à la voir : renvoie-lui sa foudre.' },
    ],
    win: [{ who: 'hana', mood: 'tired', text: 'L’orage est passé. Tu as les yeux grands ouverts, toi.' }] },
  { opp: 'titan',
    before: [
      { who: 'titan', mood: 'focus', text: 'Quarante combats. Personne ne m’a fait reculer d’un pas. Frappe. Je t’attends.' },
      { who: 'nino', mood: 'panic', text: 'Ses poings… ils brillent comme de l’acier.' },
      { who: 'rocco', mood: 'focus', text: 'Son blindage ne cède qu’à un Coup de grâce. Remplis ta jauge, et fends-le.' },
    ],
    win: [{ who: 'titan', mood: 'tired', text: 'Un pas. Tu m’as fait reculer d’un pas. Puis de tous les autres.' }] },
  { opp: 'vesper',
    before: [
      { who: 'vesper', mood: 'smug', text: 'Chut. Écoute le noir. Quand la lumière s’éteint, tu ne vois plus que mes gants.' },
      { who: 'rocco', mood: 'focus', text: 'Dans le noir, elle frappe à minuit pile. C’est là qu’elle se découvre. Fais lever le jour.' },
    ],
    win: [{ who: 'vesper', mood: 'tired', text: 'Le jour se lève… Mon vrai nom ? Peut-être, un jour, champion.' }] },
  { opp: 'imperia',
    before: [
      { who: 'imperia', mood: 'smug', text: 'Le gamin des Docks. Et son vieux coach. J’ai battu ton dernier boxeur, Rocco. Et toi avant lui.' },
      { who: 'rocco', mood: 'angry', text: 'Ce soir, ce n’est pas mon combat. C’est le sien.' },
      { who: 'nino', mood: 'focus', text: 'Je ne me bats pas pour une couronne. Je me bats pour une salle, un quartier, et un vieux têtu.' },
      { who: 'imperia', mood: 'confident', text: 'Agenouille-toi. Ou tombe.' },
    ],
    win: [{ who: 'imperia', mood: 'down', text: 'Cinquante victoires… et un gamin des Docks. Prends-la, cette couronne. Tu l’as gagnée.' }] },
];

/** Papy Rocco after a lost fight (one is picked by the number of tries). */
export const LOSE_LINES = [
  { who: 'rocco', mood: 'focus', text: 'Debout, gamin. On regarde ce qui n’a pas marché, et on y retourne.' },
  { who: 'rocco', mood: 'tired', text: 'Tu crois que j’ai gagné du premier coup, moi ? Bois un coup d’eau. On recommence.' },
  { who: 'rocco', mood: 'confident', text: 'Il t’a montré son jeu. Maintenant, toi, tu le connais. Retour sur le ring.' },
];

export const ENDING = [
  { who: 'rocco', mood: 'victory', text: 'NINO ! Champion du monde ! Le Phare ne fermera pas : la mairie a classé la salle « lieu de légende » !' },
  { who: 'nino', mood: 'jolly', text: 'Lieu de légende… Ils auraient pu dire « salle qui sent la chaussette », c’était plus vrai.' },
  { who: 'imperia', mood: 'confident', text: 'Profite de ta couronne, Nino. Je reviendrai la chercher. Entraîne-toi bien.' },
  { who: 'nino', mood: 'confident', text: 'Je serai au Phare. La porte est toujours ouverte.' },
  { who: 'rocco', mood: 'jolly', text: 'Allez, tout le monde à la salle ! Ce soir, c’est Brioche qui régale !' },
];
