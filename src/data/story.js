/**
 * Story mode: Nino, a kid from the Docks, climbs every circuit with Papy Rocco, the old coach of
 * the Phare gym: 12 chapters, all 49 boxers. A thread runs through it (a whistle on a letter, a
 * patron behind the strangest boxers) up to the final boss, the Referee himself. Original story.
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
  { who: 'nino', mood: 'confident', text: 'Alors c’est moi. Tous les circuits, tous les rings, tous les boxeurs. Je les monte tous.' },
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
    title: 'CHAPITRE 3', subtitle: 'LE CIRCUIT ARGENT',
    lines: [
      { who: 'rocco', mood: 'confident', text: 'Le quartier parle de toi, Nino. Les gamins collent ta photo sur les murs du Phare.' },
      { who: 'nino', mood: 'jolly', text: 'Sérieux ? Alors il faut que je sois à la hauteur de la photo.' },
      { who: 'rocco', mood: 'focus', text: 'L’Argent ne pardonne rien. Ici, chaque boxeur a un truc. Trouve-le avant qu’il te trouve.' },
    ],
  },
  or: {
    title: 'CHAPITRE 5', subtitle: 'LE CIRCUIT OR',
    lines: [
      { who: 'rocco', mood: 'tired', text: 'Il y a dix ans, j’étais assis dans le coin d’un boxeur du Phare, au circuit Or. Il n’est jamais allé plus loin.' },
      { who: 'nino', mood: 'focus', text: 'Moi, j’irai plus loin. Pour lui aussi.' },
    ],
  },
  legendes: {
    title: 'CHAPITRE 11', subtitle: 'LE PANTHÉON DES LÉGENDES',
    lines: [
      { who: 'rocco', mood: 'focus', text: 'La lettre du nounours disait vrai. Un cachet doré : « Le Panthéon des Légendes t’attend. »' },
      { who: 'nino', mood: 'panic', text: 'Le Panthéon ? Les huit plus grands boxeurs de tous les temps ?' },
      { who: 'rocco', mood: 'tired', text: 'Et au bout, il y a Sam. Mon vieil ami. Mon vieux rival. Je ne l’ai pas revu depuis quarante ans.' },
      { who: 'nino', mood: 'confident', text: 'Alors on va le chercher. Ensemble.' },
    ],
  },
  sauvage: {
    title: 'CHAPITRE 2', subtitle: 'LE CIRCUIT SAUVAGE',
    lines: [
      { who: 'rocco', mood: 'tired', text: 'Pas un sou pour un camp d’entraînement. Alors on part à la campagne. Là-bas, on boxe sans règlement.' },
      { who: 'nino', mood: 'panic', text: 'Sans règlement ? Ils ont le droit de taper avec les pieds ?' },
      { who: 'rocco', mood: 'jolly', text: 'Avec les pieds, la queue et les patins. Tu apprendras à lire tout un corps, pas seulement des gants.' },
    ],
  },
  foraine: {
    title: 'CHAPITRE 4', subtitle: 'LA FÊTE FORAINE',
    lines: [
      { who: 'rocco', mood: 'tired', text: 'Le propriétaire veut le loyer du Phare avant la fin du mois. Et la fête foraine offre une grosse bourse.' },
      { who: 'nino', mood: 'confident', text: 'Des clowns et des magiciens ? Ce sera une promenade.' },
      { who: 'rocco', mood: 'smug', text: 'C’est ce que disait mon dernier boxeur avant de se faire couper en deux. Façon de parler.' },
    ],
  },
  frisson: {
    title: 'CHAPITRE 6', subtitle: 'LE CIRCUIT FRISSON',
    lines: [
      { who: 'nino', mood: 'focus', text: 'Une invitation glissée sous la porte du Phare : « Le Manoir Grinçant. Minuit. » Le cachet, c’est un sifflet.' },
      { who: 'rocco', mood: 'panic', text: 'Un manoir, à minuit, sur invitation anonyme. Évidemment qu’on y va. Je déteste ma vie.' },
    ],
  },
  maison: {
    title: 'CHAPITRE 8', subtitle: 'À LA MAISON',
    lines: [
      { who: 'rocco', mood: 'jolly', text: 'Champion du monde ! Tout le monde veut sa photo avec toi. Même ta voisine.' },
      { who: 'nino', mood: 'tired', text: 'Je voulais juste rentrer dormir. Pourquoi tout le monde veut se battre avec moi, chez moi ?' },
      { who: 'rocco', mood: 'smug', text: 'Parce qu’un champion, ça se défie partout. Même dans une cuisine. Surtout dans une cuisine.' },
    ],
  },
  aventure: {
    title: 'CHAPITRE 9', subtitle: 'LA GRANDE AVENTURE',
    lines: [
      { who: 'rocco', mood: 'confident', text: 'La tournée mondiale du champion : la mer, les abysses, la montagne… et ils parlent d’une fusée.' },
      { who: 'nino', mood: 'jolly', text: 'Une fusée ? J’ai toujours rêvé d’aller dans l’espace !' },
      { who: 'rocco', mood: 'panic', text: 'Moi, j’ai toujours rêvé de rester sur ma chaise. On ne choisit pas.' },
    ],
  },
  bizarre: {
    title: 'CHAPITRE 10', subtitle: 'BIZARRE-BIZARRE',
    lines: [
      { who: 'nino', mood: 'focus', text: 'Un labo, une boîte de nuit, une ruche, un coffre à jouets… Quelqu’un a réuni les boxeurs les plus bizarres.' },
      { who: 'rocco', mood: 'focus', text: 'Et ce quelqu’un nous regarde depuis le début. Allons voir ce qu’il nous veut.' },
    ],
  },
  secret: {
    title: 'CHAPITRE 12', subtitle: 'LE PATRON',
    lines: [
      { who: 'rocco', mood: 'tired', text: 'Le Panthéon est à toi. Sam rentre au Phare. On devrait faire la fête…' },
      { who: 'nino', mood: 'focus', text: 'Mais personne ne siffle la fin. L’arbitre est resté au milieu du ring. Il enlève sa chemise rayée.' },
    ],
  },
  platine: {
    title: 'CHAPITRE 7', subtitle: 'LE CIRCUIT PLATINE',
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
  { opp: 'kiki',
    before: [
      { who: 'rocco', mood: 'focus', text: 'Ici, pas de règlement affiché. Ces gens-là boxent comme on se bat dans la nature.' },
      { who: 'kiki', mood: 'jolly', text: 'Boing ! Boing ! Le petit de la ville ! Tu sais sauter, au moins ?' },
      { who: 'rocco', mood: 'focus', text: 'Elle tape avec les pieds. Quand elle ouvre sa poche pour prendre de l’élan, elle est à toi.' },
    ],
    win: [
      { who: 'kiki', mood: 'dizzy', text: 'Boing… boing… Ouh là, le ciel tourne. Tu reviens jouer quand tu veux, hein ?' },
    ] },
  { opp: 'zaza',
    before: [
      { who: 'zaza', mood: 'taunt', text: 'Tu freines, tu perds ! Et moi, je n’ai pas de freins.' },
      { who: 'nino', mood: 'panic', text: 'Sur un ring ? En patins ?!' },
      { who: 'rocco', mood: 'smug', text: 'Quand elle rate son freinage, elle part dans les cordes. Laisse-la filer.' },
    ],
    win: [
      { who: 'zaza', mood: 'tired', text: 'J’ai… freiné. Pour la première fois de ma vie. C’est nul, freiner.' },
    ] },
  { opp: 'gaspard',
    before: [
      { who: 'gaspard', mood: 'angry', text: 'Mes bottes ont écrasé plus de boxeurs que mes poings. Tu chausses du combien ?' },
      { who: 'rocco', mood: 'focus', text: 'Il chausse du 52 et il lève la jambe pour écraser. Sur un pied, il ne tient pas debout.' },
    ],
    win: [
      { who: 'gaspard', mood: 'pain', text: 'Ouille, mon orteil… Bon. Tu as de bonnes jambes, le citadin. Rentre chez toi.' },
    ] },
  { opp: 'rex',
    before: [
      { who: 'rex', mood: 'shout', text: 'GRAAAOU ! Je suis le roi de la bagarre ! Le roi de la Vallée !' },
      { who: 'nino', mood: 'panic', text: 'Papy… c’est un vrai dinosaure ?' },
      { who: 'rocco', mood: 'jolly', text: 'C’est un monsieur en costume depuis 1998. Coupe-lui son rugissement et il n’a plus rien.' },
    ],
    win: [
      { who: 'rex', mood: 'down', text: 'Grou… grou… C’était le dernier dinosaure. Et tu l’as eu.' },
      { who: 'rocco', mood: 'victory', text: 'Le Circuit Sauvage est à toi, gamin ! Tu sais lire les jambes, maintenant. L’Argent nous attend.' },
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
  { opp: 'pouet',
    before: [
      { who: 'pouet', mood: 'jolly', text: 'Pouet pouet ! Tu veux voir un tour ? Regarde mon nez… PAF !' },
      { who: 'rocco', mood: 'focus', text: 'Ce clown fait rire tout le monde, sauf ceux qui baissent la garde. Fais-lui couiner le nez.' },
    ],
    win: [
      { who: 'pouet', mood: 'tired', text: 'Pouet… plus de pouet. On rit moins, d’un coup. Bravo, le champion.' },
    ] },
  { opp: 'abraca',
    before: [
      { who: 'abraca', mood: 'smug', text: 'Et pouf ! Plus de boxeur. Pour mon prochain tour, il me faut un volontaire… Toi.' },
      { who: 'nino', mood: 'angry', text: 'Où est passé Papy ?! Il était là il y a une seconde !' },
      { who: 'abraca', mood: 'jolly', text: 'Ah. Ça, c’est le tour que je n’arrive jamais à défaire. Gagne, et je te le rends.' },
      { who: 'rocco', mood: 'shout', text: 'JE SUIS DANS LA MALLE ! Quand il rate son tour, il se découvre !' },
    ],
    win: [
      { who: 'abraca', mood: 'pain', text: 'Abracada… bra. Voilà ton coach. Un peu froissé, désolé.' },
      { who: 'rocco', mood: 'angry', text: 'Trois rounds dans une malle à double fond. Je déteste la magie.' },
    ] },
  { opp: 'mime',
    before: [
      { who: 'mime', mood: 'focus', text: '…' },
      { who: 'nino', mood: 'focus', text: 'Il me montre un mur. Il n’y a pas de mur. Pourquoi j’ai l’impression qu’il y a un mur ?' },
      { who: 'rocco', mood: 'focus', text: 'Il te renvoie tes coups et te tire avec une corde invisible. Quand il lâche la corde, frappe.' },
    ],
    win: [
      { who: 'mime', mood: 'down', text: '…' },
      { who: 'nino', mood: 'jolly', text: 'Il applaudit sans faire de bruit. Je prends ça pour un bravo.' },
    ] },
  { opp: 'taco',
    before: [
      { who: 'taco', mood: 'confident', text: 'Un taco, ça se mange chaud. Et toi, je te mange tout cru !' },
      { who: 'rocco', mood: 'focus', text: 'La recette de la soirée paie un an de loyer du Phare. Et sa sauce lui brûle la gorge : quand c’est trop piquant, il souffle.' },
    ],
    win: [
      { who: 'taco', mood: 'tired', text: 'Trop piquant… même pour moi. Prends la recette, chef. Et un taco pour la route.' },
      { who: 'rocco', mood: 'victory', text: 'La fête foraine nous paie le loyer ! Le Phare tient bon, gamin. Allez, au Circuit Or.' },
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
  { opp: 'boo',
    before: [
      { who: 'boo', mood: 'jolly', text: 'Houuuuu… tu as peur ? Non ? Ah. Bon. Bonsoir, alors.' },
      { who: 'rocco', mood: 'focus', text: 'Un fantôme poli. Il traverse les murs, mais son drap se coince. Là, il est bien solide.' },
    ],
    win: [
      { who: 'boo', mood: 'tired', text: 'Houuu… Personne n’avait jamais traversé MA garde. Le patron va être content de toi.' },
      { who: 'nino', mood: 'focus', text: 'Le patron ? Quel patron ?' },
    ] },
  { opp: 'momie',
    before: [
      { who: 'momie', mood: 'angry', text: 'Trois mille ans que j’attends un adversaire… et on m’envoie un gamin ?' },
      { who: 'rocco', mood: 'focus', text: 'Quand elle se rembobine, elle ne se protège plus. Attends qu’une bande se défasse.' },
    ],
    win: [
      { who: 'momie', mood: 'down', text: 'Je retourne dormir. Réveillez-moi dans trois mille ans. Pas avant.' },
    ] },
  { opp: 'dracoule',
    before: [
      { who: 'dracoule', mood: 'smug', text: 'Je ne bois que… du jus de tomate. Mais ta jauge, elle, je la croque.' },
      { who: 'rocco', mood: 'focus', text: 'Il te vole ta flèche. Dépense-la avant ses crocs, et renverse-lui son jus.' },
    ],
    win: [
      { who: 'dracoule', mood: 'pain', text: 'Mon jus… renversé sur ma cape neuve. Tu es un monstre, mon garçon.' },
    ] },
  { opp: 'rouille',
    before: [
      { who: 'rouille', mood: 'shout', text: 'Halte-là ! *grince* Nul ne passe ! *grince grince*' },
      { who: 'rocco', mood: 'focus', text: 'Une armure qui n’a pas vu d’huile depuis le Moyen Âge. Quand elle se grippe, elle reste ouverte.' },
      { who: 'nino', mood: 'focus', text: 'Et c’est lui qui garde la dernière porte du manoir. Qui nous a invités ici, au juste ?' },
    ],
    win: [
      { who: 'rouille', mood: 'down', text: '*grince*… Le maître du manoir t’attend au sommet. Pas ce soir. Un jour.' },
      { who: 'nino', mood: 'panic', text: 'Il y a un sifflet gravé sur son plastron, Papy. Un sifflet d’arbitre.' },
      { who: 'rocco', mood: 'tired', text: 'Je n’aime pas ça. Rentrons. Le Platine nous attend, et la couronne avec.' },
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
    win: [
      { who: 'imperia', mood: 'down', text: 'Cinquante victoires… et un gamin des Docks. Prends-la, cette couronne. Tu l’as gagnée.' },
      { who: 'rocco', mood: 'victory', text: 'Champion du monde ! Le Phare ne fermera pas : la mairie a classé la salle « lieu de légende » !' },
      { who: 'nino', mood: 'jolly', text: 'Lieu de légende… Ils auraient pu dire « salle qui sent la chaussette », c’était plus vrai.' },
      { who: 'arbitre', mood: 'smug', text: '(Au milieu des confettis, l’arbitre range son sifflet et sourit.) Bien. Très bien. Ce n’est que le début.' },
    ] },
  { opp: 'flambe',
    before: [
      { who: 'rocco', mood: 'jolly', text: 'Depuis que tu es champion, on t’invite partout. Ce soir : un dîner de gala dans un grand restaurant.' },
      { who: 'flambe', mood: 'angry', text: 'Dans ma cuisine, c’est moi qui cogne ! Un champion ? Je le flambe et je le sers tiède.' },
      { who: 'rocco', mood: 'focus', text: 'Il pare tout avec sa poêle. Quand son flambé rate, il a les mains prises.' },
    ],
    win: [
      { who: 'flambe', mood: 'tired', text: 'Trois étoiles… et un K.-O. Je retire le dessert de la carte.' },
    ] },
  { opp: 'bebe',
    before: [
      { who: 'bebe', mood: 'shout', text: 'AREUH ! AREUUUH !' },
      { who: 'nino', mood: 'panic', text: 'C’est… un bébé. Un bébé de cent kilos.' },
      { who: 'rocco', mood: 'focus', text: 'En plein caprice, il ne sent plus rien. Confisque-lui le biberon et il pleure à découvert.' },
    ],
    win: [
      { who: 'bebe', mood: 'down', text: 'Ouiiiin… Dodo. Dodo tout de suite.' },
    ] },
  { opp: 'robot',
    before: [
      { who: 'robot', mood: 'smug', text: 'BIP BOUP. NETTOYAGE DE L’ADVERSAIRE EN COURS.' },
      { who: 'rocco', mood: 'focus', text: 'Il calcule où tu vas esquiver, mais sa batterie se vide vite. Fais-le travailler.' },
    ],
    win: [
      { who: 'robot', mood: 'dizzy', text: 'BATTERIE… FAIBLE… MODE… SIESTE… bip.' },
    ] },
  { opp: 'pantoufle',
    before: [
      { who: 'pantoufle', mood: 'jolly', text: 'Mets un pull, tu vas attraper froid. Et prends ça !' },
      { who: 'nino', mood: 'panic', text: 'Papy, c’est la mamie du deuxième. Celle qui me donnait des bonbons.' },
      { who: 'rocco', mood: 'focus', text: 'Ses bonbons à la menthe lui redonnent des forces. Vole-lui son bonbon.' },
    ],
    win: [
      { who: 'pantoufle', mood: 'jolly', text: 'Tu as bien grandi, mon petit. Tiens, un bonbon quand même.' },
      { who: 'rocco', mood: 'victory', text: 'Champion même à la maison ! Bon. Maintenant, on part faire le tour du monde.' },
    ] },
  { opp: 'capitaine',
    before: [
      { who: 'rocco', mood: 'jolly', text: 'La fédération organise une tournée mondiale. Premier arrêt : un bateau. Tu as le pied marin ?' },
      { who: 'capitaine', mood: 'pain', text: 'Hissez les voiles ! Euh… je crois que je vais être malade.' },
      { who: 'rocco', mood: 'focus', text: 'Quand il rate son abordage, il s’accroche au bastingage. Ouvert de partout.' },
    ],
    win: [
      { who: 'capitaine', mood: 'tired', text: 'Terre… terre en vue… Je descends. Pour toujours.' },
    ] },
  { opp: 'scaphandre',
    before: [
      { who: 'scaphandre', mood: 'focus', text: 'Blub. Blub blub. (Ça veut dire : tu vas couler.)' },
      { who: 'rocco', mood: 'focus', text: 'Au fond de l’océan, tout est lent et sombre. Son casque est fêlé : vise-le.' },
    ],
    win: [
      { who: 'scaphandre', mood: 'down', text: 'Blub… (Ça veut dire : bien joué.)' },
    ] },
  { opp: 'yeti',
    before: [
      { who: 'yeti', mood: 'angry', text: 'Grrr… ATCHOUM ! Pardon. GRRR !' },
      { who: 'rocco', mood: 'focus', text: 'Il cogne comme une avalanche. Mais quand il éternue, il ferme les yeux.' },
    ],
    win: [
      { who: 'yeti', mood: 'tired', text: 'Atchoum… Tu me prêtes ton écharpe ? Il fait froid, quand on perd.' },
    ] },
  { opp: 'cosmo',
    before: [
      { who: 'cosmo', mood: 'confident', text: 'Trois, deux, un… DÉCOLLAGE ! On boxe en apesanteur, champion !' },
      { who: 'nino', mood: 'panic', text: 'On est dans l’espace ?! Papy, on est DANS L’ESPACE ?!' },
      { who: 'rocco', mood: 'focus', text: 'Respire. Quand elle coupe son moteur pour retomber, elle ne peut plus rien faire.' },
    ],
    win: [
      { who: 'cosmo', mood: 'tired', text: 'Atterrissage… raté. Bienvenue dans le club des astronautes, Nino.' },
      { who: 'rocco', mood: 'victory', text: 'Le tour du monde, et même un peu plus. Plus rien ne peut nous étonner, hein ?' },
    ] },
  { opp: 'electron',
    before: [
      { who: 'electron', mood: 'smug', text: 'Selon mes calculs… tu vas recevoir 10 000 volts ! Et selon mes autres calculs, moi aussi.' },
      { who: 'rocco', mood: 'focus', text: 'Rien ne marche comme prévu chez lui. Quand son « eurêka » rate, il reste planté là.' },
    ],
    win: [
      { who: 'electron', mood: 'pain', text: 'Erreur de calcul… Tu sais qui finance mon labo ? Le même qui paie tous ces boxeurs bizarres.' },
      { who: 'nino', mood: 'focus', text: 'Laissez-moi deviner. Un homme avec un sifflet.' },
    ] },
  { opp: 'wub',
    before: [
      { who: 'wub', mood: 'jolly', text: 'Mets le son plus fort ! BOUM ! BOUM ! Le drop arrive !' },
      { who: 'rocco', mood: 'focus', text: 'Il boxe en musique. Quand son disque saute, il perd le rythme.' },
    ],
    win: [
      { who: 'wub', mood: 'tired', text: 'Disque rayé… La fête est finie. Mais quel son, ce combat !' },
    ] },
  { opp: 'bzzz',
    before: [
      { who: 'bzzz', mood: 'smug', text: 'Bzzz… À genoux devant ta reine !' },
      { who: 'rocco', mood: 'focus', text: 'Elle pique vite et se lèche les gants pleins de miel pour repartir. Renverse son pot.' },
    ],
    win: [
      { who: 'bzzz', mood: 'pain', text: 'Ma ruche… Le Patron a dit que tu serais coriace. Il avait raison, bzzz.' },
    ] },
  { opp: 'nounours',
    before: [
      { who: 'nounours', mood: 'jolly', text: 'Viens faire un gros câlin… UN TRÈS GROS CÂLIN !' },
      { who: 'nino', mood: 'focus', text: 'Le dernier des boxeurs bizarres. Ensuite, on saura qui tire les ficelles.' },
      { who: 'rocco', mood: 'focus', text: 'Ses câlins écrasent, mais quand il serre dans le vide, sa bourre ne protège rien.' },
    ],
    win: [
      { who: 'nounours', mood: 'down', text: 'Câlin… raté. Tu es le premier à refuser mon câlin. Ça fait de la peine.' },
      { who: 'rocco', mood: 'tired', text: 'Une lettre, sous la peluche. « Le Panthéon des Légendes. Puis moi. » Signé : un coup de sifflet.' },
    ] },
  { opp: 'sasha',
    before: [
      { who: 'sasha', mood: 'smug', text: 'Le nouveau champion ! Souris, gamin, on est en direct. Ce soir, c’est moi la vedette.' },
      { who: 'rocco', mood: 'focus', text: 'Il vit pour les applaudissements. Quand il salue la foule, il reprend des forces : coupe-lui le spectacle.' },
    ],
    win: [{ who: 'sasha', mood: 'tired', text: 'Coupez… coupez ! Bon. Tu feras une belle carrière à la télé, toi.' }] },
  { opp: 'gus',
    before: [
      { who: 'gus', mood: 'angry', text: 'Champion ? Un titre, ça se casse. Comme le reste.' },
      { who: 'nino', mood: 'panic', text: 'Il a les poings comme des parpaings…' },
      { who: 'rocco', mood: 'focus', text: 'Il fonce tout droit. Esquive au tout dernier moment, et laisse les cordes faire le travail.' },
    ],
    win: [{ who: 'gus', mood: 'dizzy', text: 'Le mur… il a bougé… Non, c’est moi.' }] },
  { opp: 'bjorn',
    before: [
      { who: 'bjorn', mood: 'focus', text: 'Hm.' },
      { who: 'rocco', mood: 'focus', text: 'Quand il frappe le sol, tout le ring tremble : garde. Et sa Hache d’acier, seul un Coup de grâce la fend.' },
      { who: 'nino', mood: 'confident', text: 'Alors je garde ma flèche pour la Hache.' },
    ],
    win: [{ who: 'bjorn', mood: 'tired', text: 'La montagne… s’incline. C’est rare. Profite.' }] },
  { opp: 'ada',
    before: [
      { who: 'ada', mood: 'smug', text: 'J’ai analysé tes 43 combats. Tu esquives à gauche 61 % du temps. Ton avenir est calculé.' },
      { who: 'nino', mood: 'angry', text: 'Encore quelqu’un qui m’espionne ?!' },
      { who: 'rocco', mood: 'smug', text: 'Alors sois imprévisible. Change de côté, change de cible. Les maths n’aiment pas le désordre.' },
    ],
    win: [{ who: 'ada', mood: 'pain', text: 'Résultat… impossible. Je dois revoir toutes mes équations.' }] },
  { opp: 'rafael',
    before: [
      { who: 'rafael', mood: 'confident', text: 'Mon père a fait trembler toutes les arènes. Ce soir, c’est à mon tour, pour son nom.' },
      { who: 'nino', mood: 'focus', text: 'Moi aussi je me bats pour quelqu’un. Pour un vieux têtu.' },
      { who: 'rocco', mood: 'focus', text: 'Sa Dynastie frappe trois fois : gauche, droite, puis d’en bas. Survis, et il sera à toi.' },
    ],
    win: [{ who: 'rafael', mood: 'tired', text: 'Papa aurait aimé ta façon de boxer. Il aurait dit : « Celui-là, il a du cœur. »' }] },
  { opp: 'tess',
    before: [
      { who: 'tess', mood: 'jolly', text: 'Oh, qu’il est mignon ! Tu as mangé, au moins ? Tu es tout maigre.' },
      { who: 'nino', mood: 'panic', text: 'Papy… je dois vraiment boxer contre une mamie ?' },
      { who: 'rocco', mood: 'panic', text: 'C’est elle qui m’a mis K.-O. en 1982. Ne la sous-estime pas, et renverse-lui sa tasse de thé.' },
    ],
    win: [{ who: 'tess', mood: 'jolly', text: 'Bien joué, mon petit ! Tiens, un biscuit. Tu l’as mérité.' }] },
  { opp: 'kiro',
    before: [
      { who: 'kiro', mood: 'smug', text: 'Dans mes ruelles, la lumière ment. Seuls mes gants disent la vérité.' },
      { who: 'rocco', mood: 'focus', text: 'Il éteint tout et disparaît. Ne bouge pas trop tôt. Et dépense ta flèche avant son Néon.' },
    ],
    win: [{ who: 'kiro', mood: 'tired', text: 'Les néons se rallument… pour toi, cette fois.' }] },
  { opp: 'sam',
    before: [
      { who: 'rocco', mood: 'tired', text: 'Sam Dalton. Le Vieux Lion. On a appris à boxer ensemble, au Phare. Puis il est parti, et il n’est jamais revenu.' },
      { who: 'sam', mood: 'confident', text: 'Salut, Rocco. Alors c’est lui, ton gamin ? Il a de bons yeux. Les tiens, à son âge.' },
      { who: 'nino', mood: 'focus', text: 'Je ne me bats pas contre une légende. Je me bats pour qu’il rentre à la maison.' },
      { who: 'sam', mood: 'focus', text: 'Alors montre-moi. Et souviens-toi, fils : ce n’est pas frapper qui compte. C’est se relever.' },
    ],
    win: [
      { who: 'sam', mood: 'down', text: 'Ha… Voilà quarante ans que personne ne m’avait couché. Tu as gagné, fils.' },
      { who: 'sam', mood: 'focus', text: 'Mais méfie-toi. Celui qui m’a envoyé ici n’est pas un boxeur comme les autres. Il compte. Il compte toujours.' },
    ] },
  { opp: 'arbitre',
    before: [
      { who: 'arbitre', mood: 'focus', text: 'Bonsoir, Nino. Tu me reconnais ? J’étais là à chacun de tes quarante-huit combats.' },
      { who: 'nino', mood: 'panic', text: 'L’arbitre… C’est vous, le Patron ? Le manoir, le labo, les lettres ?' },
      { who: 'arbitre', mood: 'smug', text: 'J’ai compté jusqu’à dix des milliers de fois. J’ai réuni les boxeurs les plus fous du monde pour trouver celui qui me battrait.' },
      { who: 'rocco', mood: 'angry', text: 'Et tu crois qu’un vieux sifflet va impressionner mon gamin ?' },
      { who: 'arbitre', mood: 'confident', text: 'Je connais chaque esquive, chaque feinte. Et je sais immobiliser un bras. Règlement, article premier : je gagne toujours.' },
      { who: 'rocco', mood: 'focus', text: 'Écoute-moi, Nino. S’il te bloque un bras, tape avec l’autre et secoue le bras mort. Et garde ta grande lumière pour la fin.' },
    ],
    win: [
      { who: 'arbitre', mood: 'down', text: 'Un… deux… trois… Je compte pour moi, cette fois. Et je n’arrive pas à dix. Tu as gagné, Nino. Le vrai titre.' },
    ] },
];

/** Papy Rocco after a lost fight (one is picked by the number of tries). */
export const LOSE_LINES = [
  { who: 'rocco', mood: 'focus', text: 'Debout, gamin. On regarde ce qui n’a pas marché, et on y retourne.' },
  { who: 'rocco', mood: 'tired', text: 'Tu crois que j’ai gagné du premier coup, moi ? Bois un coup d’eau. On recommence.' },
  { who: 'rocco', mood: 'confident', text: 'Il t’a montré son jeu. Maintenant, toi, tu le connais. Retour sur le ring.' },
];

export const ENDING = [
  { who: 'rocco', mood: 'victory', text: 'NINO ! Tu as battu l’Arbitre ! Le patron de tous les rings ! Le Phare a le plus grand champion de son histoire !' },
  { who: 'arbitre', mood: 'jolly', text: 'Quarante-neuf combats, et pas un seul abandon. Je cherchais ce boxeur depuis trente ans. Le titre est à toi, Nino.' },
  { who: 'sam', mood: 'jolly', text: 'Rocco, tu as vu ça ? Ton gamin a mis K.-O. l’arbitre. On aura tout vu.' },
  { who: 'rocco', mood: 'tired', text: 'Sam… Reviens à la maison. La salle a gardé ton casier. Je n’ai jamais eu le cœur de le vider.' },
  { who: 'sam', mood: 'jolly', text: 'Alors je reviens. Mais c’est le gamin qui entraîne, maintenant. On est trop vieux, Rocco.' },
  { who: 'arbitre', mood: 'smug', text: 'Et moi, je reprends mon sifflet. Au Phare, s’il y a de la place. Le poulet sera mon assistant.' },
  { who: 'nino', mood: 'jolly', text: 'D’accord. Mais Brioche apporte les croissants, Taco les tacos, et Mamie Tess le thé.' },
  { who: 'rocco', mood: 'victory', text: 'Tout le monde au Phare ! Les quarante-neuf ! Ce soir, c’est la fête des légendes !' },
];
