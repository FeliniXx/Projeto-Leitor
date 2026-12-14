import 'dictionary_models.dart';

/// Offline glossary for Psiquiatria clínica e Psicopatologia semiológica.
const List<DictionaryRecord> kPsychiatryPsychopathologyGlossary = [
  DictionaryRecord(
    headword: 'psicopatologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Disciplina que descreve, analisa e compreende de modo sistemático os fenômenos vivenciais, sinais e sintomas dos transtornos mentais.',
        etymology: 'Do grego ψυχή + πάθος + λόγος.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'psiquiatria',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Especialidade médica dedicada à prevenção, diagnóstico, psicofarmacologia e reabilitação dos transtornos mentais e comportamentais.',
        etymology: 'Do grego ψυχή (“mente”) + ἰατρεία (“cura médica”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'semiologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estudo metódico dos sinais objetivos e sintomas subjetivos no exame do estado mental para formulação diagnóstica.',
        etymology: 'Do grego σημεῖον (sēmeîon, “sinal”) + λόγος.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'anedonia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Redução ou perda significativa da capacidade de experimentar prazer ou interesse em atividades antes gratificantes.',
        example: 'A anedonia severa é sintoma nuclear do episódio depressivo maior.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'abulia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Diminuição patológica da vontade e da iniciativa motora ou psíquica, com incapacidade de iniciar ações intencionais.',
        etymology: 'Do grego ἀ- (negação) + βουλή (boulḗ, “vontade”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'hipobulia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Enfraquecimento moderado da volição e da energia decisória, intermediário entre a volição preservada e a abulia completa.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'apatia',
    aliases: ['apatheia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estado clínico de indiferença afetiva e motivacional com marcada redução da resposta emocional a eventos internos ou externos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'embotamento afetivo',
    aliases: ['embotamento'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Empobrecimento grave da modulação e da expressividade emocional (facial, vocal e gestual), frequente em quadros esquizofrênicos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'labilidade afetiva',
    aliases: ['labilidade'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Oscilações rápidas, intensas e pouco moduladas do estado afetivo diante de estímulos mínimos ou sem causa proporcional.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'disforia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estado de humor desagradável marcado por irritabilidade, inquietação, amargura e mal-estar difuso.',
        etymology: 'Do grego δυσφορία (“difícil de suportar”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'eutimia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estado de humor equilibrado e estável, sem episódios depressivos, maníacos ou hipomaníacos ativos.',
        etymology: 'Do grego εὐθυμία (“serenidade de espírito”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'distimia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Transtorno depressivo persistente de curso crônico (ao menos dois anos), com humor rebaixado contínuo e menor gravidade episódica.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ciclotimia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Oscilação crônica do humor entre períodos hipomaníacos e sintomas depressivos subclínicos ao longo de pelo menos dois anos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'hipomania',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Episódio de elevação do humor, energia e aceleração psicomotora com duração de ao menos 4 dias, sem psicose nem prejuízo grave funcional.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'mania',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Síndrome de exaltação extrema do humor ou irritabilidade expansiva, grandiosidade, insônia sem fadiga, pressão de fala e impulsividade grave.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'melancolia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Forma severa de depressão caracterizada por anedonia profunda, dor moral, lentificação ou agitação psicomotora e piora matinal.',
        etymology: 'Do grego μέλαινα χολή (mélaina kholḗ, “bile negra”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'angústia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Vivência opressiva de aperto físico (torácico/epigástrico) e ameaça existencial indeterminada, distinta do medo por carecer de objeto definido.',
        etymology: 'Do latim angustia (“estreiteza, aperto”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ansiedade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estado antecipatório de apreensão diante de perigo futuro ou incerto, acompanhado de hipervigilância autonômica e tensão muscular.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'delírio',
    aliases: ['delusional', 'delusion'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Juízo patologicamente falso mantido com convicção irremovível, impermeável à contra-argumentação lógica e alheio ao consenso cultural do sujeito.',
        etymology: 'Do latim delirare (“sair do sulco do arado”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'delirium',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Estado confusional agudo de origem orgânica com flutuação da consciência, desorientação, déficit atencional e alterações perceptivas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'alucinação',
    aliases: ['hallucination'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Percepção clara e corpórea de um objeto (auditivo, visual, tátil, olfativo) na ausência de estímulo sensorial externo real.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'pseudoalucinação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Vivência sensorial interna vívida (“vozes dentro da cabeça”), sem nitidez corpórea projetada no espaço objetivo externo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ilusão',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Percepção distorcida ou interpretada erroneamente a partir de um estímulo sensorial real presente no ambiente.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ideia prevalente',
    aliases: ['ideia sobrevalorada'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Convicção intensamente investida de afeto que domina a mente do indivíduo, compreensível biograficamente e sem a certeza absoluta do delírio.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'obsessão',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Ideia, imagem ou impulso intrusivo, recorrente e egodistônico que gera ansiedade e resiste às tentativas voluntárias de supressão.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'compulsão',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Ato motor ou mental repetitivo executado segundo regras rígidas para neutralizar angústia ou evitar evento temido ligado a uma obsessão.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'fuga de ideias',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Aceleração extrema do curso do pensamento em que associações mudam rapidamente por assonância ou estímulos casuais, típica da mania.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'taquipsiquismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Aceleração global do ritmo do pensamento e dos processos associativos, acompanhada muitas vezes de logorreia.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'bradipsiquismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Lentificação acentuada da fluidez e da velocidade dos processos mentais, visível em depressões graves ou quadros orgânicos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'desagregação do pensamento',
    aliases: ['desagregacao'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Ruptura profunda dos elos lógicos e associativos do discurso, tornando a fala fragmentada ou incompreensível.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'tangencialidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Alteração da forma do pensamento em que o paciente responde de modo oblíquo e jamais chega ao ponto central perguntado.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'circunstancialidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Discurso sobrecarregado de pormenores irrelevantes e digressões antes de finalmente alcançar a ideia final.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'perseveração',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Repetição persistente de uma mesma palavra, frase ou gesto mesmo após mudança do contexto ou da pergunta.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'neologismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Criação de palavra nova ou atribuição de sentido idiossincrático fechado a um vocábulo comum no discurso psicótico.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ecolalia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Repetição automática e involuntária das últimas palavras ou frases pronunciadas pelo interlocutor.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'dissociação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Descontinuidade na integração normal entre consciência, memória, identidade, emoção, percepção e controle motor.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'despersonalização',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Sensação angustiante de estranheza ou irrealidade em relação ao próprio corpo ou processos mentais, como observador externo de si.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'desrealização',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Vivência subjetiva de que o ambiente externo parece artificial, distante, bidimensional ou onírico, mantendo-se o juízo de realidade.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'psicose',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Síndrome psiquiátrica caracterizada por perda do teste de realidade, manifesta por delírios, alucinações ou grave desorganização.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'neurose',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Configuração psíquica histórica marcada por conflito intrapsíquico, angústia e sintomas fóbicos, obsessivos ou histéricos com juízo preservado.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'esquizofrenia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Transtorno psicótico crônico com sintomas positivos (delírios, alucinações), negativos (abulia, embotamento) e prejuízo cognitivo-funcional.',
        etymology: 'Do grego σχίζειν (“dividir”) + φρήν (“mente”) — Bleuler.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'catatonia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Síndrome psicomotora marcada por estupor, mutismo, flexibilidade cérea, negativismo, ecofenômenos ou agitação estereotipada.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'estupor',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Suspensão quase total da atividade motora espontânea e da resposta verbal, embora possa haver preservação parcial da consciência.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'acatisia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Sensação subjetiva intensa de inquietação interna e necessidade irresistível de mover pernas ou caminhar, frequentemente induzida por antipsicóticos.',
        etymology: 'Do grego ἀκαθισία (“incapacidade de permanecer sentado”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'discinesia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Distúrbio de movimentos involuntários repetitivos (frequentemente orofaciais), como na discinesia tardia por bloqueio dopaminérgico crônico.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'distonia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Contração muscular sustentada e dolorosa que provoca torções ou posturas anormais, podendo surgir agudamente com neurolépticos.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'somatização',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Expressão de sofrimento psicológico ou conflito emocional através de queixas e sintomas corporais recorrentes sem lesão orgânica explicativa.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'hipocondria',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Preocupação ansiosa persistente e infundada com a possibilidade de portar doença grave a partir da interpretação catastrófica de sinais normais.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'aleximia',
    aliases: ['alexitimia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Dificuldade acentuada em identificar, diferenciar e nomear verbalmente os próprios sentimentos e sensações emocionais.',
        etymology: 'Do grego ἀ- (“sem”) + λέξις (“palavra”) + θυμός (“afeto”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'egossintônico',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'adjetivo',
        definition:
            'Comportamento, traço ou sintoma percebido pelo indivíduo como compatível com seus valores e identidade, gerando pouca autocrítica.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'egodistônico',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'adjetivo',
        definition:
            'Pensamento, impulso ou sintoma vivenciado como estranho, repulsivo ou incompatível com o ideal do eu, causando sofrimento direto.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'insight',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo masculino (inglês clínico)',
        definition:
            'Grau de consciência e juízo crítico do paciente quanto à natureza mórbida de suas vivências, sintomas e necessidade de cuidado.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'comorbidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Coexistência de dois ou mais transtornos clínicos ou psiquiátricos distintos num mesmo paciente durante determinado período.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'prodromo',
    aliases: ['pródromo'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Conjunto de sinais inespecíficos e sutis que precedem a eclosão plena de um episódio psicótico, maníaco ou depressivo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'remissão',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Desaparecimento parcial ou completo dos sintomas de um episódio clínico, com retorno do funcionamento basal.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'recaída',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Reaparecimento de sintomas plenos de um mesmo episódio antes da recuperação sustentada.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'iatrogenia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Efeito adverso, complicação ou agravamento involuntário decorrente da própria intervenção terapêutica, diagnóstica ou medicamentosa.',
        etymology: 'Do grego ἰατρός (“médico”) + γένεσις (“origem”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'anamnestico',
    aliases: ['anamnese', 'anamnesis'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino / adjetivo',
        definition:
            'História clínica reconstituída por entrevista sobre sintomas atuais, antecedentes pessoais, familiares e desenvolvimento biográfico.',
        etymology: 'Do grego ἀνάμνησις (anámnēsis, “recordação”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'diagnóstico diferencial',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'locução substantiva',
        definition:
            'Comparação sistemática de hipóteses nosológicas e causas orgânicas que poderiam explicar um quadro sintomático semelhante.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'etiologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estudo das causas e fatores predisponentes, precipitantes e mantenedores de um transtorno ou condição clínica.',
        etymology: 'Do grego αἰτία (“causa”) + λόγος.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'fenomenologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Método (Jaspers, Binswanger, Minkowski) que descreve com precisão a forma subjetiva da experiência vivida do paciente sem reducionismos prévios.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'psicofarmacologia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Estudo da ação de fármacos sobre neurotransmissão, humor, cognição, sono e comportamento nos transtornos mentais.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'neurotransmissor',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Mensageiro químico sináptico (como serotonina, dopamina, noradrenalina, GABA e glutamato) que modula circuitos neuronais.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'virada maníaca',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psiquiatria,
        partOfSpeech: 'locução substantiva',
        definition:
            'Transição rápida de um quadro depressivo para hipomania ou mania, espontaneamente ou desencadeada por antidepressivo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'paranoia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Desconfiança sistemática e autorreferencial ou sistematização delirante persecutória sem deterioração difusa da personalidade.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'autorreferência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Tendência a atribuir significado pessoal dirigido a si a eventos, gestos ou comentários neutros do ambiente.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'teste de realidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicopatologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Capacidade objetiva de distinguir estímulos originados no mundo externo daqueles produzidos por fantasias ou afetos internos.',
      ),
    ],
  ),
];
