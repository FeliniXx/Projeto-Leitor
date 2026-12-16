# Ponte de design: Leitor Inteligente

Este documento leva as ideias visuais do chat do Claude para o código, e traz de volta.

- **Ida:** cole a parte 1 no início da conversa de design.
- **Volta:** traga o que a parte 2 pede.

---

## Parte 1: contexto para colar no Claude (chat)

> Estou redesenhando o visual de um app Android/iOS em Flutter chamado **Leitor Inteligente**: um leitor de PDF com uma estante inteligente. Os recursos já funcionam; só quero redesenhar a apresentação. Gere mockups de tela de celular (360 × 740 e 412 × 915) em HTML, além de um guia de estilo com tokens.
>
> **Princípio:** o mais minimalista e funcional possível. Menos enfeite e menos texto; ícones claros; o conteúdo (livros e páginas) em primeiro plano. Todo recurso listado abaixo precisa continuar acessível, mas pode mudar de lugar (ficar num menu, aparecer por gesto, sair da tela principal).
>
> Textos da interface em português do Brasil.

### Visual atual (para referência, não é obrigatório manter)

- **Tema "madeira quente":**
  - fundo `#F3ECE1`
  - superfície `#E7DBC8`
  - borda de prateleira `#C5A888`
  - texto `#231F1B`
  - destaque (fita marcadora) `#B3261E`
  - cor-semente `#7A4E2D`
- **Estante:** prateleiras de madeira com lombadas coloridas; cada livro tem uma cor de lombada extraída da capa.
- **Mesa de Leitura:** cena ilustrada com um personagem "Curador" (bibliotecário customizável), os livros em andamento e um balão de fala.
- **Abertura:** animação de portas da biblioteca (opcional, pode ser desligada).
- **Perfis de cor do leitor:**
  - papel natural `#FAF6EE`
  - sépia `#F2E5CC`
  - noturno `#141312`
  - alto contraste (preto)

### Telas e o que cada uma precisa oferecer

#### 1. Início (estante)

- Barra superior com os botões abaixo. Hoje são todos ícones, e isso é coisa demais na barra:
  - filtrar
  - busca semântica / Curador
  - tela dividida
  - modo foco
  - sincronização
  - personalizar Curador
  - configurações
- **Mesa de Leitura:** os livros em andamento. Cada um mostra capa ou lombada, título, autor, barra de progresso e "Retomar p. 108", com um menu ⋮.
- **Prateleiras do acervo:**
  - Grupos com nome e contagem.
  - Expandir/recolher; tocar no nome renomeia a prateleira.
  - Os livros aparecem como lombadas.
- **Botão "Importar PDF":** aceita vários arquivos de uma vez.
- **Estados:** estante vazia, importando ("Importando 2 de 5…"), mensagens curtas de resultado.

#### 2. Menu do livro (painel inferior)

- Cabeçalho com título e uma linha: "Autor • p. 108/256 • PDF offline • 1 h lidos".
- Chips de status: **Concluído**, **Favorito**, **Para ler**.
- Ações:
  - editar título e autor
  - **Prateleira** (escolher uma existente ou "Nova prateleira")
  - série, volume e idioma da voz
  - remover da estante
- Ações condicionais: liberar espaço (tirar o PDF do aparelho), baixar da nuvem, rodar OCR.

#### 3. Filtros da estante (painel)

- Busca por palavra-chave, assunto ou título.
- Filtros: status, autor, tema/prateleira, assunto/tag, série/coleção.
- Ordenar por: data de importação e outros critérios.

#### 4. Leitor de PDF

- Página em tela cheia. Um toque mostra ou esconde os controles. Brilho por gesto na borda; zoom com pinça.
- **Barra superior:**
  - voltar e título
  - voz (TTS)
  - modo foco
  - S Pen híbrida
  - perfil de cor
  - opções de leitura
  - painel do livro
  - tela cheia
- **Barra inferior:**
  - página anterior e próxima
  - controle deslizante de páginas ("p. 108 / 256")
  - marcador da página atual (fita vermelha)
- **Ferramentas de anotação:**
  - marca-texto magnético (gruda no texto)
  - tinta livre
  - borracha
  - post-it
  - desfazer
  - modo "somente caneta"
- **Dicionário e "Perguntar ao Curador":** aparece ao selecionar uma palavra.
- **Opções de leitura:**
  - transição de página (deslizar, virar com curvatura)
  - página dupla
  - corte de margens
- **Guia de primeira leitura:** uma camada com dicas.

#### 5. Painel do livro (dentro do leitor)

- Campo **"Buscar neste livro"** no topo. Enquanto você digita, os resultados (trecho, página e capítulo) substituem as abas.
- **Abas:**
  - **Sumário:** capítulos e páginas.
  - **Marcadores:** com nota opcional.
  - **Anotações:** destaques, post-its e páginas com tinta, por página; editar e remover.

#### 6. Leitura em voz alta (painel de player)

- Anterior, pausar ou parar, próximo.
- Velocidade e trava de idioma.
- Destacar o trecho narrado; criar post-it do trecho.
- Voz clonada opcional (chave da API e ID da voz).

#### 7. Modo foco (painel)

- Pomodoro com minutos, iniciar, pausar, retomar.
- Opção de ativar "Não perturbe".

#### 8. Tela dividida

- Dois livros lado a lado, com botão para alternar os painéis.

#### 9. Busca semântica / Curador

- Busca em todos os livros.
- Modos: exato, semântico, híbrido.
- Resultados com trecho, livro e página.

#### 10. Personalizar Curador

- Nome do Curador.
- Fisionomia, olhos, óculos, acessório ou chapéu.
- Saudação em áudio.

#### 11. Sincronização em nuvem

- Conectar ou desconectar Drive, OneDrive e Dropbox.
- "Sincronizar agora", sincronização automática, uso de dados móveis.
- Estados: sincronizando, sem rede, aguardando Wi-Fi, sessão expirada, nova tentativa.

#### 12. Configurações

- **Experiência da biblioteca:** animação de entrada, rever guia de leitura.
- **Leitor PDF e S Pen:** somente caneta.
- **IA e OCR no aparelho:** OCR offline, processar a fila de IA, reanalisar autores e títulos, atualizar capas.
- **Armazenamento:** limite de PDFs e de cache de áudio (MB), limpar cache.
- **Backup de PDFs:** apenas via Wi-Fi.

### O que eu quero de você (Claude do chat)

1. **Guia de estilo:**
   - cores (claro e escuro)
   - tipografia (família, tamanhos, pesos)
   - espaçamentos
   - raios de canto
   - sombras
   - ícones (qual conjunto)
2. **Mockup em HTML de cada tela que mudar**, com nome da tela igual ao da lista acima.
3. **Mapa de recursos:** para cada recurso que mudou de lugar ou sumiu da tela principal, onde ele fica agora.

---

## Parte 2: o que trazer de volta para o Claude Code

Cole ou anexe na conversa do projeto:

1. **Guia de estilo em tokens**, de preferência neste formato:

   ```
   cores.fundo = #......
   cores.superficie = #......
   cores.texto = #......
   cores.textoSecundario = #......
   cores.destaque = #......
   cores.erro = #......
   escuro.* = (mesmas chaves para o tema escuro)
   fonte.titulo = Família, tamanho, peso
   fonte.corpo = ...
   fonte.legenda = ...
   espaco = 4 / 8 / 12 / 16 / 24
   raio = 8 / 12 / 20
   icones = Material Symbols Rounded (ou outro)
   ```

2. **Telas:** o HTML ou uma imagem de cada mockup, nomeadas pelo número e nome da parte 1 (ex.: "4. Leitor de PDF").
3. **Mapa de recursos:** uma lista do tipo "Modo foco → menu ⋮ da barra superior".
4. **Decisões de identidade:**
   - Ficam ou saem a madeira, as lombadas, o Curador ilustrado e a animação das portas?
   - Qual é a ordem de prioridade das telas?

### Personagens (Curador da abertura)

O usuário escolhe o personagem em **Personalizar Curador → Personagem da abertura**. Hoje existem três: Professor, Livreiro e Bibliotecária.

Para cada novo personagem, traga:

- **Vídeo de abertura:** MP4 (H.264 + AAC), 1280 × 720 (16:9), cerca de 4 s, 24 fps, até ~3 MB.
  - Mesmo roteiro dos atuais: portas fechadas no centro → portas abrem → personagem caminha até a câmera e cumprimenta.
  - No celular em pé, só uma faixa vertical do centro aparece (cerca de 27% da largura). O personagem deve terminar com o rosto em x ≈ 700 de 1280 (um pouco à direita do centro), como nos três atuais. Se ficar em outro ponto, me diga onde, que eu ajusto o corte só daquele personagem.
- **Nome curto** para exibir (ex.: "Livreiro").
- **Retrato:** opcional; se não vier, eu recorto o rosto do último quadro do vídeo.

Cuidado: personagens parecidos com pessoas reais (rosto e visual reconhecíveis) podem trazer problema de direito de imagem quando o app for publicado.

### Como vou aplicar

- **Primeiro os tokens**, no tema central (`lib/app/theme/reading_themes.dart`); isso muda o app inteiro de uma vez.
- **Depois tela por tela**, na ordem que você definir, mostrando cada uma na moldura de celular para você aprovar.
- **Nenhum recurso some:** se sair da tela principal, vai para o lugar indicado no mapa. Os testes das telas são ajustados junto.
- **Mockup é referência:** efeitos que não existam em Flutter são adaptados ao mais próximo.
