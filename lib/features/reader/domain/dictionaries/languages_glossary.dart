import 'dictionary_models.dart';

/// Offline linguistic & general glossary covering Português culto (including
/// frequent verb lemmas like `dirigir`), Inglês clínico/acadêmico, Latim, and
/// Grego clássico (both Greek script and Latinized aliases).
const List<DictionaryRecord> kLanguagesAndGeneralGlossary = [
  // ================= PORTUGUÊS CULTO & VERBOS FREQUENTES =================
  DictionaryRecord(
    headword: 'dirigir',
    aliases: ['dirige', 'dirigir-se', 'se dirige'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo / pronominal',
        definition:
            '1. Orientar, endereçar ou encaminhar discurso, obra ou atenção a alguém (“este livro se dirige a…”). 2. Conduzir, governar ou orientar rumo e propósito.',
        example: 'Não escrevi este livro exclusivamente para especialistas, mas também para leigos.',
        etymology: 'Do latim dirigere (“alinhar, orientar em linha reta”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'compreender',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            '1. Apreender o sentido global ou as razões íntimas de algo. 2. Abarcar ou incluir elementos dentro de um todo.',
        etymology: 'Do latim comprehendere (“abarcar juntamente”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'discernir',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            'Distinguir com clareza intelectual e senso de proporção o que difere essencialmente ou o que convém fazer.',
        etymology: 'Do latim discernere (“separar passando pelo crivo”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'submeter',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo / pronominal',
        definition:
            'Sujeitar a exame, método, terapia ou autoridade; colocar sob a influência ou critério de algo ou alguém.',
        etymology: 'Do latim submittere (“colocar por baixo”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'equipar',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            'Prover dos instrumentos conceituais, técnicos ou práticos necessários para enfrentar uma tarefa ou exame crítico.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'instalar',
    aliases: ['instalacao', 'instalação'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo / pronominal',
        definition:
            '1. Estabelecer ou assentar de modo duradouro num lugar ou contexto. 2. Em acepção filosófica/clínica, posicionar-se concretamente diante da própria realidade e relações.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'vocação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Chamado interior e inclinação madura que orientam as capacidades de uma pessoa para um serviço ou obra significativa no mundo.',
        etymology: 'Do latim vocatio (“chamado, convocação”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'idiossincrasia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Modo particular e irrepetível de reagir, sentir ou ver o mundo próprio de um temperamento ou indivíduo.',
        etymology: 'Do grego ἰδιοσυγκρασία (“mistura temperamental própria”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'vicissitude',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Alternância de acontecimentos favoráveis e adversos ao longo do tempo; revés ou mudança súbita na sorte.',
        etymology: 'Do latim vicissitudo (“alternância, sucessão”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'índole',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Inclinação natural do caráter, feitio íntimo e disposição habitual de uma pessoa ou obra.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'magnanimidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Grandeza de espírito que inclina a aspirar a obras elevadas sem mesquinhez nem vaidade servil.',
        etymology: 'Do latim magna anima (“alma grande”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'soberba',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Orgulho desordenado e autossuficiência presunçosa que impede reconhecer limites, dependência ou valor alheio.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'suscitar',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            'Despertar, provocar ou fazer emergir reflexões, afetos, dúvidas ou debates relevantes.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'elucidar',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            'Tornar claro, inteligível e distinto o que antes se apresentava confuso, ambíguo ou obscuro.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'corroborar',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            'Confirmar, fortalecer ou dar apoio probatório a uma hipótese, testemunho ou interpretação.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'mitigar',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            'Suavizar, atenuar ou tornar mais tolerável um sofrimento, angústia ou rigor excessivo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'exacerbar',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo / pronominal',
        definition:
            'Intensificar, agravar ou exasperar um sintoma, conflito ou resposta emocional.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'apreender',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            'Captar com a inteligência ou os sentidos o núcleo significativo de um objeto ou texto.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'transcender',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'verbo transitivo',
        definition:
            'Ultrapassar os limites ordinários de um âmbito, situação ou experiência rumo a um plano superior.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'dicotomia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Divisão rígida de um conceito ou campo em dois polos mutuamente excludentes.',
        etymology: 'Do grego διχοτομία (“corte em duas partes”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'paradoxo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Enunciado aparentemente contraditório ao senso comum que revela uma verdade profunda ao exame atento.',
        etymology: 'Do grego παράδοξον (“contrário à opinião comum”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'semântica',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estudo do significado de palavras, frases e relações conceituais num contexto linguístico.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'léxico',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Repertório total de palavras e expressões disponíveis em uma língua ou domínio técnico.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'metáfora',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Figura de linguagem que transfere o sentido de um domínio a outro por analogia implícita.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'sinopse',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.portugues,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Visão geral condensada que reúne os pontos essenciais de uma obra ou argumento.',
      ),
    ],
  ),

  // ================= INGLÊS CLÍNICO, PSICOLÓGICO & ACADÊMICO =================
  DictionaryRecord(
    headword: 'insight',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Compreensão súbita e penetrante sobre a estrutura de um problema ou sobre as motivações inconscientes da própria conduta.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'mindfulness',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Atenção plena deliberada e não julgadora à experiência imediata do momento presente (sensações, pensamentos e emoções).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'coping',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Esforços cognitivos e comportamentais empregados pelo indivíduo para lidar com demandas internas ou externas avaliadas como estressantes.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'burnout',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Síndrome de esgotamento físico e emocional crônico associada ao estresse ocupacional não gerenciado, acompanhada de distanciamento cínico e queda de eficácia.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'attachment',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Vínculo afetivo duradouro de apego e segurança estabelecido precocemente entre a criança e sua figura cuidadora.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'acting out',
    aliases: ['actingout'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'phrasal noun (inglês)',
        definition:
            'Passagem ao ato impulsiva pela qual um conflito ou afeto inconsciente é atuado diretamente em vez de ser recordado e verbalizado.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'working through',
    aliases: ['workingthrough'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'phrasal noun (inglês)',
        definition:
            'Elaboração terapêutica contínua (equivalente ao Durcharbeiten freudiano) pela qual resistências e repetições são superadas na prática.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'double bind',
    aliases: ['doublebind'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun phrase (inglês)',
        definition:
            'Duplo vínculo comunicacional (Bateson): situação em que um sujeito recebe duas mensagens contraditórias simultâneas das quais não pode escapar nem comentar.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'bias',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Viés sistemático de julgamento, interpretação ou amostragem que inclina conclusões numa direção pré-concebida.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'framework',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Arcabouço conceitual, metodológico ou teórico de referência utilizado para analisar e estruturar um problema.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'flow',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Estado ótimo de imersão total e absorção atencional numa atividade desafiadora e significativa (Csikszentmihalyi).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'awareness',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Consciência vigilante e perceptiva do que ocorre no campo interno e relacional em dado instante.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'appraisal',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Avaliação cognitiva primária ou secundária que determina o significado emocional e o grau de ameaça de um evento.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'arousal',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Nível de ativação neurofisiológica e alerta autonômico do organismo diante de estímulos internos ou ambientais.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'craving',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Fissura ou desejo intenso e imperativo pelo consumo de substância psicoativa ou realização de comportamento compulsivo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'mood',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Humor basal sustentado ao longo do tempo que colore globalmente a percepção subjetiva e o tônus emocional.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'affect',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Expressão emocional observável e flutuante no momento presente (fácies, entonação e gestual), distinta do humor sustentado.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'drive',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Impulso motivacional ou pulsão biológica/psíquica que impele o organismo à ação orientada a uma meta.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'trait',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Traço disposicional relativamente estável de personalidade ao longo do tempo e das situações (em contraste com “state”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'baseline',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Linha de base ou nível inicial de funcionamento usado como referência comparativa após intervenções clínicas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'trigger',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Gatilho ou estímulo contextual que dispara abruptamente uma reação emocional, lembrança traumática ou crise sintomática.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'stressor',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Fator ou exigência ambiental ou intrapsíquica que solicita adaptação extraordinária do organismo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'grounding',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.ingles,
        partOfSpeech: 'noun (inglês)',
        definition:
            'Técnica de ancoragem sensorial no aqui-e-agora empregada para estabilizar dissociação, pânico ou sobrecarga emocional.',
      ),
    ],
  ),

  // ================= LATIM FILOSÓFICO, CLÍNICO & CLÁSSICO =================
  DictionaryRecord(
    headword: 'a priori',
    aliases: ['apriori'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            'Conhecimento, juízo ou condição válida independentemente da experiência empírica particular, fundada na estrutura da razão.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'a posteriori',
    aliases: ['aposteriori'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            'Conhecimento ou raciocínio que procede dos efeitos para as causas ou apoia-se na observação empírica posterior aos fatos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'tabula rasa',
    aliases: ['tabularasa'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Tábua raspada / folha em branco”: metáfora aristotélico-empirista do intelecto antes de receber impressões da experiência.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'cogito',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'verbo / substantivo latino',
        definition:
            '“Penso”: referência ao princípio cartesiano “Cogito, ergo sum” (“Penso, logo existo”) como evidência primeira da autoconsciência.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'alter ego',
    aliases: ['alterego'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Outro eu”: amigo íntimo equivalente a si mesmo, ou personagem/faceta alternativa em que se projeta o próprio sujeito.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'anima',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'substantivo feminino (latim)',
        definition:
            'Princípio vital, sopro e alma enquanto forma animadora do corpo vivo (em oposição a animus).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'animus',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'substantivo masculino (latim)',
        definition:
            'Espírito racional, disposição da vontade, coragem, intenção jurídica/subjetiva ou arquétipo do logos na psicologia junguiana.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'habitus',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'substantivo masculino (latim)',
        definition:
            'Disposição adquirida, estável e difícil de remover que aperfeiçoa uma faculdade para agir bem ou de modo característico.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'modus operandi',
    aliases: ['modusoperandi'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            'Modo característico e recorrente de agir, conduzir um procedimento ou operar clinicamente.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'modus vivendi',
    aliases: ['modusvivendi'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            'Modo prático de convivência ou arranjo estável que permite viver e coexistir com equilíbrio.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'sine qua non',
    aliases: ['sinequanon'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Sem a qual não”: condição absolutamente indispensável para que algo exista ou tenha validade.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'mutatis mutandis',
    aliases: ['mutatismutandis'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Mudando o que deve ser mudado”: aplicando a analogia com as devidas adaptações contextuais.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ad hominem',
    aliases: ['adhomimen', 'adhominem'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            'Argumento dirigido às qualidades ou contradições pessoais do interlocutor em vez de refutar objetivamente sua tese.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ad hoc',
    aliases: ['adhoc'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Para este fim específico”: solução, explicação ou comissão criada exclusivamente para um caso particular.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'per se',
    aliases: ['perse'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Por si mesmo”: tomado em sua natureza intrínseca e essencial, sem depender de fatores acidentais.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'status quo',
    aliases: ['statusquo'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            'Estado atual ou situação estabelecida das coisas antes de qualquer mudança.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'sui generis',
    aliases: ['suigeneris'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“De seu próprio gênero”: singular, peculiar, que não se enquadra perfeitamente em classificações comuns.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ipso facto',
    aliases: ['ipsofacto'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Pelo próprio fato”: por consequência direta e imediata da própria realidade do ato ocorrido.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'memento mori',
    aliases: ['mementomori'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Lembra-te de que és mortal”: advertência sapiencial clássica sobre a finitude da vida para orientar escolhas presentes.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'carpe diem',
    aliases: ['carpediem'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Colhe o dia” (Horácio): convite à presença atenta e fecunda no instante presente diante da fugacidade do tempo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'amor fati',
    aliases: ['amorfati'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“Amor ao destino”: aceitação afirmativa e corajosa da realidade necessária e dos acontecimentos da própria existência.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'prima facie',
    aliases: ['primafacie'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'locução latina',
        definition:
            '“À primeira vista”: aparência ou evidência inicial suficiente até que prova contrária mais profunda seja apresentada.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ratio',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'substantivo feminino (latim)',
        definition:
            'Razão discursiva, cálculo, proporção ou fundamento explicativo pelo qual algo se ordena.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'intellectus',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'substantivo masculino (latim)',
        definition:
            'Intelecto contemplativo e apreensão direta dos primeiros princípios do ser e da verdade (complementar à ratio discursiva).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'voluntas',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'substantivo feminino (latim)',
        definition:
            'Vontade livre, apetite racional inclinado ao bem apreendido pela inteligência.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'conscientia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'substantivo feminino (latim)',
        definition:
            'Conhecimento compartilhado consigo mesmo; tanto a percepção psíquica desperta quanto o juízo moral sobre os próprios atos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'veritas',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.latim,
        partOfSpeech: 'substantivo feminino (latim)',
        definition:
            'Verdade; na definição escolástica, adequação entre o intelecto e a realidade das coisas (adaequatio rei et intellectus).',
      ),
    ],
  ),

  // ================= GREGO CLÁSSICO & FILOSÓFICO =================
  DictionaryRecord(
    headword: 'logos',
    aliases: ['λόγος', 'λογος'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo masculino (grego: λόγος)',
        definition:
            'Palavra articulada, discurso racional, razão ordenadora do cosmos e sentido inteligível que estrutura a realidade.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'pathos',
    aliases: ['πάθος', 'παθος'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo neutro (grego: πάθος)',
        definition:
            'Aquilo que se padece ou se experimenta passivamente: paixão, afeto intenso, sofrimento psíquico e força expressiva do discurso.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ethos',
    aliases: ['ἦθος', 'ηθος'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo neutro (grego: ἦθος)',
        definition:
            'Morada habitual, caráter ético consolidado pelos hábitos e credibilidade moral manifesta no agir e no falar.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'telos',
    aliases: ['τέλος', 'τελος'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo neutro (grego: τέλος)',
        definition:
            'Fim último, propósito realizador e plenitude de sentido para a qual um ser ou ação está ordenado.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'phronesis',
    aliases: ['φρόνησις', 'φρονησις'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: φρόνησις)',
        definition:
            'Sabedoria prática ou prudência ética capaz de discernir o justo meio em situações humanas singulares.',
      ),
      DictionarySense(
        domain: DictionaryDomain.filosofia,
        partOfSpeech: 'conceito ético aristotélico',
        definition:
            'Virtude intelectual da razão prática voltada à deliberação sobre o agir bom e oportuno.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'aletheia',
    aliases: ['ἀλήθεια', 'αληθεια'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: ἀλήθεια)',
        definition:
            'Verdade entendida originariamente como desvelamento ou saída do esquecimento/ocultamento (α- + λήθη).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'episteme',
    aliases: ['ἐπιστήμη', 'επιστημη'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: ἐπιστήμη)',
        definition:
            'Conhecimento demonstrado, fundamentado e universalmente verdadeiro pelas causas, em contraste com a mera opinião.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'doxa',
    aliases: ['δόξα', 'δοξα'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: δόξα)',
        definition:
            'Opinião comum, parecer plausível ou reputação aparente, distinta da epistēme rigorosamente demonstrada.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'techne',
    aliases: ['τέχνη', 'τεχνη'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: τέχνη)',
        definition:
            'Saber-fazer produtivo guiado por regras racionais (arte, ofício, técnica), distinto da mera rotina empírica.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'nous',
    aliases: ['νοῦς', 'νους'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo masculino (grego: νοῦς)',
        definition:
            'Intelecto intuitivo, mente ou faculdade espiritual mais elevada que apreende diretamente os primeiros princípios inteligíveis.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'pneuma',
    aliases: ['πνεῦμα', 'πνευμα'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo neutro (grego: πνεῦμα)',
        definition:
            'Sopro, respiração vital e espírito imaterial na tradição filosófica grega, estoica e patrística.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'soma',
    aliases: ['σῶμα', 'σωμα'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo neutro (grego: σῶμα)',
        definition:
            'Corpo orgânico vivo; raiz de termos clínicos como psicossomático e somatoforme.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'kairos',
    aliases: ['καιρός', 'καιρος'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo masculino (grego: καιρός)',
        definition:
            'Tempo oportuno e qualitativo; o instante decisivo e propício para a ação fecunda, distinto da duração linear.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'chronos',
    aliases: ['χρόνος', 'χρονος'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo masculino (grego: χρόνος)',
        definition:
            'Tempo cronológico mensurável e sucessivo medido segundo o antes e o depois.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'hubris',
    aliases: ['ὕβρις', 'υβρις', 'hibris'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: ὕβρις)',
        definition:
            'Desmedida arrogante e presunção que ultrapassa os limites humanos devidos e precede a queda trágica.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'daimon',
    aliases: ['δαίμων', 'δαιμων'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo masculino (grego: δαίμων)',
        definition:
            'Espírito mediador, voz interior orientadora (como o daimon socrático) ou gênio singular ligado ao destino.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'eros',
    aliases: ['ἔρως', 'ερως'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo masculino (grego: ἔρως)',
        definition:
            'Desejo apaixonado nascido da carência que impulsiona a alma para a beleza, o conhecimento e o bem (Platão).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'philia',
    aliases: ['φιλία', 'φιλια'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: φιλία)',
        definition:
            'Amizade virtuosa e benquerença recíproca baseada na escolha consciente do bem para o amigo (Aristóteles).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'agape',
    aliases: ['ἀγάπη', 'αγαπη'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: ἀγάπη)',
        definition:
            'Amor oblativo e incondicional voltado ao bem gratuito do outro independentemente de retorno utilitário.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ataraxia',
    aliases: ['ἀταραξία', 'αταραξια'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: ἀταραξία)',
        definition:
            'Imperturbabilidade serena da alma, livre de agitações temerosas e paixões turbulentas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'mimesis',
    aliases: ['μίμησις', 'μιμησις', 'mimese'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: μίμησις)',
        definition:
            'Representação artística ou imitação criadora da ação e do caráter humano na poética clássica.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'poiesis',
    aliases: ['ποίησις', 'ποιησις'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: ποίησις)',
        definition:
            'Atividade produtora e criadora que traz algo novo à existência fora do agente, como a arte e a poesia.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'praxis',
    aliases: ['πρᾶξις', 'πραξις', 'práxis'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: πρᾶξις)',
        definition:
            'Ação moral e política consciente cujo fim reside no próprio agir virtuoso e transformador do agente.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'theoria',
    aliases: ['θεωρία', 'θεωρια', 'teoria'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: θεωρία)',
        definition:
            'Contemplação especulativa atenta à ordem inteligível das coisas antes de qualquer aplicação utilitária.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'sophia',
    aliases: ['σοφία', 'σοφια', 'sofia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: σοφία)',
        definition:
            'Sabedoria suprema que une a ciência demonstrada (epistēme) e a intuição dos princípios (nous).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'physis',
    aliases: ['φύσις', 'φυσις'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: φύσις)',
        definition:
            'Natureza dinâmica compreendida como princípio interno de brotar, crescer e estruturar os seres.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'nomos',
    aliases: ['νόμος', 'νομος'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo masculino (grego: νόμος)',
        definition:
            'Lei, costume instituído ou norma moral e cívica convencionada pela comunidade humana.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'polis',
    aliases: ['πόλις', 'πολις'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: πόλις)',
        definition:
            'Comunidade política e cidade-estado grega concebida como espaço próprio da realização humana plena.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'kosmos',
    aliases: ['κόσμος', 'κοσμος', 'cosmo'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo masculino (grego: κόσμος)',
        definition:
            'Universo concebido como todo ordenado, belo e inteligível, oposto ao caos informe.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'arche',
    aliases: ['ἀρχή', 'αρχη', 'arqué'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.grego,
        partOfSpeech: 'substantivo feminino (grego: ἀρχή)',
        definition:
            'Princípio originário, fundamento primeiro e princípio de governo do real.',
      ),
    ],
  ),

  // ================= TERMOS GERAIS & TÉCNICOS ORIGINAIS =================
  DictionaryRecord(
    headword: 'arquitetura',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estrutura organizacional de um sistema e relação entre seus módulos e restrições.',
        example: 'A arquitetura offline-first separa estado local e sincronização.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'heurística',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estratégia prática ou atalho cognitivo que orienta decisões rápidas sem garantir otimalidade.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'paradigma',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Modelo ou conjunto de pressupostos que orienta uma comunidade científica, filosófica ou técnica.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'entropia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Medida de desordem de um sistema físico ou de incerteza informacional média.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'algoritmo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Sequência finita e bem definida de passos executáveis para resolver um problema.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'latência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Intervalo de tempo entre um estímulo ou requisição e o início efetivo da resposta.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'idempotente',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'adjetivo',
        definition:
            'Propriedade de uma operação que produz o mesmo efeito ao ser aplicada uma ou várias vezes.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'indexação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Organização estruturada de termos e vetores para acelerar buscas e recuperação de trechos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'offline',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'adjetivo / advérbio',
        definition:
            'Modo de operação integralmente local no dispositivo, sem dependência de conexão de rede.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'cache',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Armazenamento local intermediário de acesso rápido usado para reutilizar dados já obtidos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'trade-off',
    aliases: ['tradeoff'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.geral,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Relação de compromisso em que melhorar um atributo exige ceder parcialmente em outro.',
      ),
    ],
  ),
];
