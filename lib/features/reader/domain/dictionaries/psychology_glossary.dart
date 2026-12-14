import 'dictionary_models.dart';

/// Offline glossary for Psicologia (clínica, psicanálise, analítica, cognitiva e
/// do desenvolvimento).
const List<DictionaryRecord> kPsychologyGlossary = [
  DictionaryRecord(
    headword: 'psique',
    aliases: ['psyche'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Totalidade dos processos psíquicos conscientes e inconscientes que estruturam a vida mental e afetiva de um indivíduo.',
        etymology: 'Do grego ψυχή (psykhḗ, “sopro, alma, vida”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'inconsciente',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino / adjetivo',
        definition:
            'Domínio dos conteúdos, desejos, lembranças e conflitos psíquicos não imediatamente acessíveis à consciência, mas ativos na conduta e nos sintomas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'recalque',
    aliases: ['repressao', 'repressão'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Mecanismo de defesa pelo qual o sujeito afasta da consciência representações ligadas a pulsões conflitantes ou dolorosas.',
        etymology: 'Equivalente ao alemão Verdrängung (Freud).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'sublimação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Destino pulsional que redireciona energia afetiva e desejos originais para atividades culturais, intelectuais, artísticas ou altruístas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'transferência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Atualização inconsciente de protótipos afetivos infantis sobre a figura do terapeuta ou de outro interlocutor no vínculo presente.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'contratransferência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Conjunto das reações emocionais e inconscientes despertadas no clínico em resposta à transferência do paciente.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'projeção',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Mecanismo de defesa no qual o indivíduo atribui a outra pessoa ou ao mundo externo impulsos, afetos ou defeitos que recusa reconhecer em si.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'introjeção',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Processo psíquico pelo qual qualidades, normas ou objetos externos são assimilados para dentro do psiquismo como parte do self ou do superego.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'racionalização',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Elaboração de justificativas aparentemente lógicas e socialmente aceitáveis para encobrir motivações afetivas inconfessadas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'negação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Defesa psíquica que consiste em recusar o reconhecimento de uma realidade traumática ou de um desejo formulado na consciência.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'regressão',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Retorno temporário ou defensivo a modos de expressão, vínculo ou satisfação psíquica próprios de etapas anteriores do desenvolvimento.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'fixação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Apego persistente da libido ou do padrão comportamental a um estágio, objeto ou modo de gratificação específico do desenvolvimento.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'formação reativa',
    aliases: ['formacaoreativa'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Mecanismo defensivo em que um impulso inaceitável é mascarado pela adoção exagerada de uma atitude exatamente oposta.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'pulsão',
    aliases: ['trieb'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Força dinâmica fronteiriça entre o somático e o psíquico que impõe ao aparelho mental uma exigência constante de trabalho e descarga.',
        etymology: 'Do latim pulsio (“impulso”); em Freud, Trieb.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'libido',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Energia psíquica associada às pulsões de vida, ao desejo afetivo-sexual e ao investimento nos objetos e no próprio eu.',
        etymology: 'Do latim libido (“desejo, anseio”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ego',
    aliases: ['eu'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Instância mediadora da personalidade responsável pelo exame de realidade, síntese executiva e equilíbrio entre impulsos, ideais e exigências externas.',
        etymology: 'Do latim ego (“eu”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'superego',
    aliases: ['supereu'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Instância psíquica formadora da consciência moral, da autocrítica e do ideal do eu, constituída pela internalização de figuras parentais e normativas.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'id',
    aliases: ['isso'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Polo pulsional da personalidade, totalmente inconsciente, regido pelo princípio do prazer e pela busca imediata de satisfação.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'arquétipo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Forma ou padrão estruturante primordial do inconsciente coletivo (Jung) que predispõe imagens simbólicas, mitos e vivências universais.',
        etymology: 'Do grego ἀρχέτυπον (arkhétypon, “modelo original”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'persona',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Máscara social funcional adotada pelo indivíduo na interação com a coletividade; torna-se problemático confundir-se integralmente com ela.',
        etymology: 'Do latim persona (“máscara teatral”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'sombra',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Na psicologia analítica, conjunto de traços, instintos e potencialidades rejeitados pela consciência moral do ego e mantidos no inconsciente.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'anima',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Arquétipo da interioridade afetiva e relacional no inconsciente (Jung), frequentemente mediador entre o ego e o inconsciente profundo.',
        etymology: 'Do latim anima (“alma, sopro vital”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'individuação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Processo contínuo de diferenciação e integração psíquica pelo qual a pessoa se torna quem singularmente é, articulando consciência e inconsciente.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'self',
    aliases: ['si-mesmo'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Centro organizador e totalidade da psique (Jung), ou núcleo experiencial de identidade pessoal e continuidade subjetiva.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'catarse',
    aliases: ['katharsis'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Descarga emocional libertadora provocada pela rememoração e expressão verbal de um afeto anteriormente reprimido ou traumático.',
        etymology: 'Do grego κάθαρσις (kátharsis, “purificação”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'abreação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Liberação aguda da carga afetiva ligada a uma experiência traumática quando esta retorna à consciência em terapia.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'elaboração',
    aliases: ['perelaboracao'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Trabalho psíquico gradual de assimilação de conflitos, perdas ou interpretações até que percam seu poder compulsivo de repetição.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'apego',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Sistema motivacional inato (Bowlby) pelo qual a criança busca proximidade protetora de cuidadores, moldando modelos internos de vínculo na vida adulta.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'mentalização',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Capacidade reflexiva de compreender estados mentais próprios e alheios (crenças, desejos, intenções e afetos) por trás do comportamento visível.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'cognição',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Conjunto de processos mentais envolvidos na percepção, atenção, memória, linguagem, raciocínio e tomada de decisão.',
        etymology: 'Do latim cognitio (“conhecimento, exame”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'metacognição',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Capacidade de monitorar, avaliar e regular o próprio pensamento e os próprios processos de aprendizagem.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'esquema',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Estrutura cognitiva estável e organizada a partir de experiências prévias que filtra como o sujeito interpreta o mundo, a si e os outros.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'viés cognitivo',
    aliases: ['vies'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Desvio sistemático do julgamento racional causado por atalhos mentais, expectativas prévias ou pressões emocionais.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'dissonância cognitiva',
    aliases: ['dissonancia'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Desconforto psicológico gerado pela coexistência de duas crenças, valores ou atitudes incompatíveis entre si (Festinger).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'condicionamento',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Processo de aprendizagem associativa por pareamento de estímulos (clássico) ou por consequências de reforço e punição (operante).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'reforço',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Consequência que aumenta a probabilidade futura de um comportamento ocorrer novamente, seja pelo acréscimo de estímulo agradável ou remoção de aversivo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'extinção',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Diminuição progressiva de uma resposta aprendida quando cessa o reforçamento ou a associação que a mantinha.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'habituação',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Redução gradual da resposta fisiológica ou atencional diante da exposição repetida e segura a um mesmo estímulo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'dessensibilização',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Procedimento clínico de exposição gradual a estímulos ansiogênicos em pareamento com relaxamento ou regulação emocional.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'autoeficácia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Crença pessoal (Bandura) na própria capacidade de organizar e executar ações necessárias para enfrentar determinadas tarefas e desafios.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'regulação emocional',
    aliases: ['regulacao'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Conjunto de estratégias conscientes e automáticas pelas quais o indivíduo modula a intensidade, duração e expressão das emoções.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'temperamento',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Disposição afetiva e reativa de base constitucional, observável desde a infância, sobre a qual o caráter e os hábitos se desenvolvem.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'caráter',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Estrutura relativamente estável de hábitos morais, atitudes e modos habituais de resposta moldados pela história pessoal e escolhas do sujeito.',
        etymology: 'Do grego χαρακτήρ (kharaktḗr, “marca gravada”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'personalidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Organização dinâmica dos sistemas psicofísicos que determinam o padrão singular de pensar, sentir e agir de uma pessoa ao longo do tempo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'psicanálise',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Método de investigação do inconsciente, teoria do psiquismo e técnica psicoterápica inaugurados por Sigmund Freud baseada na associação livre.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'associação livre',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Regra fundamental da técnica psicanalítica que convida o analisando a verbalizar pensamentos e imagens sem censura prévia.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ato falho',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Lapso de fala, escrita, leitura ou esquecimento aparentemente casual no qual se manifesta uma intenção inconsciente reprimida.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'luto',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Trabalho psíquico gradual de desinvestimento e ressignificação diante da perda real ou simbólica de um objeto amado.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'trauma',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Acontecimento cuja intensidade excede a capacidade imediata de simbolização e elaboração do psiquismo, deixando sequelas na memória e regulação.',
        etymology: 'Do grego τραῦμα (traûma, “ferida”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'empatia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Capacidade de compreender e ressoar com a experiência emocional de outra pessoa mantendo a diferenciação entre o eu e o outro.',
        etymology: 'Do grego ἐμπάθεια (empátheia, “afeto interior”).',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'cathexia',
    aliases: ['catexia', 'investimento'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Concentração de energia psíquica ou interesse libidinal sobre uma representação, pessoa, objeto ou parte do corpo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'ambivalência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Coexistência simultânea de sentimentos ou impulsos opostos (como amor e ódio, atração e rejeição) dirigidos ao mesmo objeto.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'cisão',
    aliases: ['splitting'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Divisão defensiva das representações de si e dos outros em polos extremos (“totalmente bom” ou “totalmente mau”) sem integração.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'identificação projetiva',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Processo relacional e defensivo (Melanie Klein) em que partes cindidas do self são depositadas no outro com pressão sutil para que este as atue.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'resiliência',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Capacidade dinâmica de manter funcionamento psíquico integrado e reconstruir sentido após adversidades severas ou estresse crônico.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'psicoterapia',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Tratamento clínico conduzido por métodos psicológicos estruturados e aliança terapêutica para aliviar sofrimento e promover maturação psíquica.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'aliança terapêutica',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Vínculo colaborativo de confiança e acordo de objetivos entre paciente e clínico, principal preditor transversal de melhora.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'neuroplasticidade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Capacidade do sistema nervoso de reorganizar sinapses, conexões e circuitos em resposta à experiência, aprendizagem e reabilitação.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'função executiva',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Conjunto de habilidades corticais superiores: controle inibitório, memória de trabalho, planejamento e flexibilidade cognitiva.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'memória de trabalho',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'locução substantiva',
        definition:
            'Sistema de capacidade limitada que mantém e manipula temporariamente informações durante o raciocínio e a compreensão.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'esquiva',
    aliases: ['evitacao'],
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Comportamento ou estratégia mental orientada a impedir contato com situações, memórias ou afetos temidos, mantendo a ansiedade a longo prazo.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'narcisismo',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo masculino',
        definition:
            'Investimento libidinal voltado ao próprio eu; saudável na constituição da autoestima básica, patológico quando impede alteridade genuína.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'intersubjetividade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Campo compartilhado de reconhecimento mútuo e sintonização afetiva entre duas ou mais consciências.',
      ),
    ],
  ),
  DictionaryRecord(
    headword: 'subjetividade',
    senses: [
      DictionarySense(
        domain: DictionaryDomain.psicologia,
        partOfSpeech: 'substantivo feminino',
        definition:
            'Modo singular pelo qual cada sujeito experimenta, interpreta e simboliza sua própria história e relação com o mundo.',
      ),
    ],
  ),
];
