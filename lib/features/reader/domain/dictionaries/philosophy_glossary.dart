import 'dictionary_models.dart';

/// Offline glossary for Filosofia (clássica, escolástica, moderna, lógica,
/// fenomenologia e ética).
const List<DictionaryRecord> kPhilosophyGlossary = [
  DictionaryRecord(
    headword: 'epistemologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Ramo da filosofia que investiga a origem, validade, métodos, justificação e limites do conhecimento.',
        example: 'A epistemologia científica analisa como hipóteses são testadas.',
        etymology: 'Do grego ἐπιστήμη (epistḗmē, “ciência”) + λόγος.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ontologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estudo do ser enquanto ser e das categorias fundamentais da realidade, entidades e modos de existência.',
        etymology: 'Do grego ὄν, ὄντος (“o que é”) + λόγος.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'metafísica',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Investigação filosófica dos princípios primeiros, causas últimas, substância, ser e sentido além dos dados sensíveis isolados.',
        etymology: 'Do grego τὰ μετὰ τὰ φυσικά (“depois dos tratados da física”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'hermenêutica',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Teoria e arte da interpretação crítica de textos, tradições, discursos e fenômenos humanos em seu horizonte histórico.',
        etymology: 'Do grego ἑρμηνευτική (hermēneutikḗ).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'fenomenologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Tradição filosófica (Husserl, Heidegger, Merleau-Ponty) voltada ao estudo rigoroso das estruturas da consciência e do aparecer dos fenômenos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'dialética',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Método de investigação pelo confronto dialogado de teses opostas (Platão) ou movimento dinâmico de superação das contradições (Hegel).',
        etymology: 'Do grego διαλεκτική (dialektikḗ, “arte da conversação”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'maiêutica',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Método socrático de parturição das ideias mediante perguntas ordenadas que levam o interlocutor a reconhecer verdades por conta própria.',
        etymology: 'Do grego μαιευτική (“arte da parteira”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'socrático',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'adjetivo',
        definition:
            'Relativo ao método de diálogo baseado em perguntas que conduzem ao exame de si e à descoberta conceitual.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'silogismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Raciocínio dedutivo clássico (Aristóteles) no qual, postas duas premissas vinculadas por um termo médio, segue-se necessariamente uma conclusão.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'aporia',
    aliases: ['ἀπορία'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Impasse lógico ou perplexidade racional diante de duas razões igualmente plausíveis e inconciliáveis, ponto de partida da investigação.',
        etymology: 'Do grego ἀπορία (“sem passagem, dificuldade”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'antinomia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Conflito aparente ou estrutural entre duas leis, princípios ou proposições racionalmente demonstráveis que parecem contradizer-se.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'deontologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Ética fundada no dever e na retidão intrínseca dos atos morais, independentemente de sua utilidade consequencial imediata.',
        etymology: 'Do grego δέον (“o que é devido”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'teleologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Explicação dos seres ou ações humanas pela finalidade última, propósito ou bem para o qual tendem.',
        etymology: 'Do grego τέλος (télos, “fim, propósito”) + λόγος.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'virtude',
    aliases: ['arete', 'ἀρετή'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Disposição estável e excelência adquirida da alma que aperfeiçoa o agir moral e intelectual conforme a razão reta.',
        etymology: 'Do latim virtus; corresponde ao grego ἀρετή (aretḗ).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'prudência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Sabedoria prática deliberativa (phronēsis aristotélica) que discerne com retidão os meios adequados para agir bem nas circunstâncias concretas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'potência',
    aliases: ['potentia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Na metafísica aristotélico-tomista, capacidade real de um ente vir a ser ou receber determinada forma ou perfeição ainda não realizada.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ato',
    aliases: ['actus'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Realização efetiva, perfeição ou exercício pleno daquilo que antes existia apenas em potência.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'substância',
    aliases: ['substantia', 'ousia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Aquilo a que compete existir em si mesmo e não como atributo inerente a outro sujeito; fundamento permanente das mudanças acidentais.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'acidente',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Propriedade ou determinação que não subsiste por si, mas inere em uma substância (cor, tamanho, lugar, relação).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'essência',
    aliases: ['essentia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Aquilo que constitui o que uma coisa fundamentalmente é e responde à definição de sua natureza.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'existência',
    aliases: ['existentia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Ato efetivo pelo qual uma essência se encontra posta na realidade fora de suas causas ou na condição concreta humana.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'intencionalidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Propriedade essencial da consciência (Brentano, Husserl) de estar sempre dirigida para um objeto ou sentido visado.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'transcendência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Condição daquilo que ultrapassa a experiência empírica imediata ou o âmbito fechado do sujeito em direção ao ser, ao outro ou ao absoluto.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'imanência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Qualidade do que permanece contido dentro dos limites da própria experiência, natureza ou atividade interior sem apelo exterior.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'imperativo categórico',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Lei moral incondicional formulada por Kant que ordena agir apenas segundo máxima que possa querer-se lei universal e tratando pessoas sempre como fins.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'pragmático',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'adjetivo',
        definition:
            'Orientado para consequências práticas, aplicabilidade e resultados concretos da ação e do discurso.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'empirismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Doutrina epistemológica segundo a qual todo conhecimento válido origina-se fundamentalmente na experiência sensível e observação.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'racionalismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Posição filosófica que reconhece na razão e nos princípios intelectuais inatos ou necessários a fonte primordial da certeza.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'estoicismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Escola helenística fundada por Zenão (Sêneca, Epicteto, Marco Aurélio) centrada na virtude como único bem e distinção entre o que depende e o que não depende de nós.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'niilismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Experiência ou posição filosófica marcada pelo colapso de valores supremos, sentidos objetivos ou fundamentos morais.',
        etymology: 'Do latim nihil (“nada”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'contingência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Modalidade daquilo que existe ou ocorre sem necessidade absoluta, podendo tanto ser quanto não ser.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'necessidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Qualidade daquilo que não pode ser de outro modo nem deixar de ser, seja por força lógica, metafísica ou causal.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'alteridade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Condição do Outro enquanto distinto irredutível do Eu, fundamento ético do diálogo, do respeito e da responsabilidade.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'axiologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Teoria filosófica dos valores morais, estéticos e espirituais e de sua hierarquia objetiva.',
        etymology: 'Do grego ἄξιος (“digno, valioso”) + λόγος.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ceticismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Atitude filosófica que questiona a possibilidade de alcançar certeza dogmática e recomenda a suspensão prudente do juízo (epoché).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'solipsismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Posição extrema segundo a qual somente a própria consciência individual pode ser conhecida com certeza como existente.',
        etymology: 'Do latim solus (“só”) + ipse (“mesmo”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'eudaimonia',
    aliases: ['εὐδαιμονία'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Florescimento humano pleno ou felicidade realizada através da vida virtuosa e contemplativa segundo Aristóteles.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'angústia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Na filosofia existencial (Kierkegaard, Heidegger), vertigem da liberdade diante do nada e da responsabilidade de escolher o próprio projeto de ser.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'exílio',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Condição de estranhamento ou desenraizamento espiritual diante da pátria, da ordem do sentido ou de si mesmo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'causalidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Relação pela qual um princípio ou evento (causa eficiente, formal, material ou final) explica o ser ou o devir de outro.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'universalidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Caráter de um conceito, lei ou princípio aplicável validamente a todos os casos de um gênero sem exceção arbitrária.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'particularidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Traço distintivo que individualiza ou delimita parte de um todo universal às determinações históricas concretas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'sofisma',
    aliases: ['falacia', 'falácia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Argumento logicamente falacioso revestido de aparência convincente com o intuito de persuadir ou enganar.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'retórica',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Arte clássica da persuasão ordenada pelo logos (argumento), ethos (caráter) e pathos (afeto do ouvinte).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'eticidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Enraizamento concreto dos deveres morais nas instituições históricas, costumes e laços comunitários (Hegel).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'contemplação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Apreensão intelectiva serena e desinteressada da verdade, beleza ou ordem do real acima da utilidade técnica.',
      ),
    ],
  ),
];
