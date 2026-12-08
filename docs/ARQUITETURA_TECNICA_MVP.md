# Arquitetura Técnica e Plano de MVP — Leitor de Livros PDF e Estante Inteligente

Este documento detalha a arquitetura técnica recomendada para o **Leitor de Livros PDF e Estante Inteligente**, utilizando **Flutter (Dart)** para Android e iOS/iPadOS com abordagem **offline-first** e recursos de **IA e voz híbridos** (processamento e indexação locais + APIs em nuvem).

---

## 1. Visão Geral da Stack e Organização do Código

### 1.1 Stack Principal
| Camada | Tecnologia Recomendada | Justificativa |
| :--- | :--- | :--- |
| **Framework UI** | Flutter (Dart) | Renderização a 60/120 Hz, suporte nativo a `PointerDeviceKind.stylus` (pressão, inclinação e botão da S Pen), `CustomPainter` para anotações e animações fluidas da estante. |
| **Gerenciamento de Estado** | Riverpod (`flutter_riverpod`) | Injeção de dependências limpa, reatividade granular entre estado do leitor, fila de sincronização e cache local. |
| **Banco Local & Busca** | SQLite via `drift` + FTS5 | Tipagem forte em Dart, suporte a consultas relacionais complexas (filtros combinados) e busca textual rápida offline (BM25). |
| **Busca Vetorial Offline** | Embeddings locais + busca por similaridade (Isolate / `sqlite-vec` via FFI) | Permite busca semântica 100% offline sobre trechos indexados sem depender de conexão. |
| **Motor PDF** | PDFium via FFI (ex.: `pdfrx`) | Renderização rápida em alta resolução, acesso às *bounding boxes* de palavras/caracteres (essencial para o marca-texto magnético) e extração de sumário (TOC). |
| **Animação do Curador** | Rive | Animações vetoriais leves controladas por *State Machines* (expressões faciais, apontar dicas, customização de aparência em tempo real). |
| **IA & Voz (Híbrido)** | APIs de LLM / Embedding / TTS Cloud + TTS nativo offline | Metadados temáticos, conversa do curador e clonagem de voz via nuvem com cache local; fallback offline garantido. |

### 1.2 Estrutura Modular (Feature-First + Clean Architecture)
```text
lib/
├── app/
│   ├── di/                     # Barrel core_providers.dart (sem UI/pdfrx) + providers.dart (PDFium)
│   │   ├── database_providers.dart
│   │   ├── bookshelf_providers.dart
│   │   ├── ai_curator_providers.dart
│   │   ├── reader_providers.dart
│   │   ├── settings_providers.dart
│   │   ├── sync_providers.dart
│   │   └── tts_focus_providers.dart
│   └── theme/                  # Perfis visuais (Papel Natural, Sépia, Noturno, Alto Contraste)
├── core/
│   ├── database/               # Drift tables v2 (incl. Bookmarks), DAOs (BooksDao c/ tag/keyword/in_progress, BookmarksDao), migrations e sync_queue_compactor.dart
│   ├── storage/                # FileVault (SHA-256 + assertSafeFileKey) e CacheEvictionService (LRU + TTL)
│   ├── network/                # OAuth2 PKCE, SecureTokenStore, NetworkReachabilityProbe
│   └── platform/               # PlatformChannels (incl. wake_word) e FocusModeBridge (DND Android / Focus Filter iOS)
└── features/
    ├── bookshelf/              # domain/ + LibraryHomeView, LibraryEntranceOverlay, ReadingDeskView, LibraryFilterSheet, BookshelfScreen
    ├── settings/               # AppSettings, FileAppSettingsStore e SettingsScreen
    ├── library_import/         # Seletor local, ImportBookService (offload + SHA-256 reconnect), PdfiumMetadataExtractor
    ├── sync/                   # CloudStorageProvider, SyncDeltaBundle v2, SyncEngine, CloudPathSanitizer
    ├── reader/                 # ReaderController, PdfViewportLayer, ReaderOverlaysStack, ReaderChrome, PdfPageCropCalculator, NavigationJumpHistory, ChapterProgressCalculator, OfflineDictionary, WordLookupSheet, SplitBookReaderScreen
    ├── annotations/            # TextLineIndex, StrokeModeClassifier (S Pen magnético vs escrita livre), StickyNoteOverlay
    ├── ai_indexing/            # BookIndexingPipeline (Isolate), TextChunker, EmbeddingProvider, LlmClient, AutoShelfService
    ├── curator_search/         # HybridSearchEngine (BM25 + Cosseno via RRF), WakeWordEngine, CuratorVoiceRouter, CuratorAssistantSheet, Curador animado
    ├── tts_audio/              # TtsOrchestrator, HttpVoiceCloneClient, cache por SHA-256, TtsHighlightOverlay, TtsPlayerPanel
    └── focus_mode/             # FocusSessionController (Pomodoro) + FocusSessionSheet
```

### 1.3 Não-Objetivos (Guardrails Permanentes)
- **Sem loja, catálogo fechado ou assinatura de acervo:** aplicativo estritamente pessoal para a biblioteca do próprio usuário.
- **Sem explosão de formatos antigos:** NÃO suportar DJVU, CHM, FB2, ODT, MOBI, DOC ou DOCX. Foco absoluto em **PDF + S Pen** com alta performance (EPUB adiado para fase pós-núcleo).
- **Offline-First estrito:** abertura do app, leitura, anotações, busca local e acionamento do Curador nunca travam por ausência de conexão.

---

## 2. Arquitetura Offline-First e Sincronização em Nuvem

### 2.1 Princípio Fundamental
O aplicativo **nunca bloqueia leitura, busca ou anotações por falta de internet**. Toda operação de escrita (progresso de página, criação de marca-texto, traço de caneta, post-it, alteração de estante) é persistida imediatamente no SQLite local e enfileirada na tabela `sync_queue_entries` com **compactação por `(entity_type, entity_id)`** (`sync_queue_compactor.dart`) e suporte a saneamento manual via `SyncDao.compactQueue()`, evitando crescimento silencioso em sessões offline longas.

### 2.2 Modelo de Dados Local (SQLite / Drift)
Principais entidades do esquema relacional:

- **`books`**: `id` (UUID), `title`, `author`, `file_hash` (SHA-256), `local_pdf_path`, `cover_path`, `spine_color_hex`, `page_count`, `published_or_added_at`, `reading_status` (`unread`, `in_progress`, `completed`), `ai_summary`, `indexing_status`, `cloud_provider`, `cloud_file_id`, `updated_at`.
- **`shelves`**: `id`, `name`, `is_ai_generated` (bool), `sort_order`.
- **`book_shelves`**: relação N:N entre `books` e `shelves`.
- **`reading_progress`**: `book_id`, `current_page`, `furthest_page`, `scroll_offset`, `last_read_at`, `total_reading_seconds`.
- **`annotations`**: `id` (UUID), `book_id`, `page_number`, `type` (`magnetic_highlight`, `freehand_ink`), `color_hex`, `stroke_width`, `geometry_json` (lista de `Rect` normalizados para marca-texto ou vetor de pontos `(x, y, pressure)` para tinta livre), `extracted_text`, `created_at`, `updated_at`, `deleted_at` (soft delete para sync).
- **`sticky_notes`**: `id` (UUID), `book_id`, `page_number`, `anchor_annotation_id` (opcional), `rel_x`, `rel_y`, `color_hex`, `content`, `updated_at`, `deleted_at`.
- **`document_chunks`**: `id`, `book_id`, `page_number`, `chapter_title`, `content`, `embedding_blob` (`Float32List` comprimido) — espelhada em tabela virtual **FTS5** (`document_chunks_fts`) para busca lexical instantânea.
- **`curator_profile`**: `avatar_config_json` (olhos, óculos, acessórios, cor), `voice_tone` (`academic`, `friendly`, `concise`, `socratic`), `custom_name`.
- **`sync_queue`**: `id`, `entity_type`, `entity_id`, `operation` (`upsert`, `delete`), `payload_json`, `retry_count`, `created_at`.

### 2.3 Integração com Nuvem (Google Drive, OneDrive, Dropbox)
1. **Abstração única (`CloudStorageProvider`):**
   - Métodos: `authenticate()`, `listPdfFiles(folderId)`, `downloadFile(fileId, destPath, onProgress)`, `uploadMetadataDelta(deltaBundle)`, `watchChanges(cursor)`.
   - Autenticação via **OAuth 2.0 + PKCE** com tokens armazenados no Keychain (iOS) / Keystore (Android).
2. **Estratégia de Sincronização:**
   - **Arquivos PDF:** baixados sob demanda ou pré-armazenados para uso offline; identificados por `file_hash` (SHA-256) para evitar duplicação caso o mesmo livro venha de fontes diferentes.
   - **Anotações e Progresso:** sincronizados como deltas JSON leves por livro (ou arquivo `.ann.json` em pasta oculta do app no provedor).
   - **Resolução de conflitos:**
     - `annotations` e `sticky_notes`: merge aditivo por `id` (UUID) com *Last-Write-Wins* por item e suporte a `deleted_at` (*tombstone*), evitando sobrescrever anotações feitas em dispositivos diferentes.
     - `reading_progress`: preserva o maior progresso ou o timestamp mais recente (configurável pelo usuário).

---

## 3. Estante Virtual (UI/UX e Motor Gráfico)

### 3.1 Estética e Metáfora Física
- **Fundo e Prateleiras:** tons neutros quentes e texturas sutis de madeira fosca/linho (com modo escuro confortável), evitando ruído visual.
- **Lombada Dinâmica:** ao importar um livro, extrai-se a paleta dominante da capa (página 1 do PDF) para colorir a lombada e gera-se uma espessura proporcional a `page_count` (limitada entre um mínimo e máximo ergonômico).

### 3.2 Máquina de Estados do Bloco de Livros
- **Estado Recolhido (Bloco/Pilha):**
  - Livros agrupados por prateleira temática (IA) ou critério de ordenação aparecem de lado (visão de lombada), levemente inclinados ou empilhados.
  - Livros com `reading_status == in_progress` exibem na borda superior da lombada a **aba do marca-páginas vermelho**.
- **Transição e Estado Expandido:**
  - Ao tocar no bloco, uma animação fluida (`AnimationController` coordenado com `Hero` / `Transform` 3D sutil) desliza e gira os volumes para a posição frontal, exibindo as **capas em alta definição**.
  - Sob cada capa, uma **barra de progresso sutil** reflete `current_page / page_count`.
  - **Continuidade Visual do Marca-Páginas:** o indicador vermelho da lombada se estende visualmente como um **marca-páginas em fita vermelha debruçado sobre a borda superior da capa** (desenhado via `CustomPainter` com sombra projetada suave).

### 3.3 Organização e Filtragem Combinada
- **Prateleiras Automáticas por IA:** agrupamento dinâmico por tema principal (ex.: *Arquitetura de Software*, *Filosofia*, *Ficção Científica*), permitindo também ajuste manual pelo usuário.
- **Barra de Filtros Combinados (Menu Suspenso):**
  - **Autor** (autocomplete / seleção múltipla),
  - **Data** (importação ou última leitura, por intervalo/ordenação),
  - **Status de Leitura** (`Não lido`, `Em andamento`, `Concluído`).
  - Todos os filtros compilam para uma única query reativa no SQLite (`drift` `watch()`), respondendo instantaneamente mesmo offline.

---

## 4. Pipeline Híbrido de IA, Busca Semântica e Assistente Curador

### 4.1 Pipeline de Indexação na Importação
Executado em segundo plano (`Isolate` no Dart para parsing sem travar a UI):

1. **Extração Local (100% Offline):**
   - Extrai sumário (TOC), metadados (título, autor) e texto de cada página com coordenadas de palavras.
   - Se o PDF for puramente digitalizado (imagem sem camada de texto), sinaliza `needs_ocr = true` e roda OCR on-device (ML Kit / Tesseract) ou fila opcional.
2. **Chunking e Indexação Lexical (100% Offline):**
   - Divide o texto por seções/parágrafos (~300–500 tokens com sobreposição de ~50 tokens) preservando `book_id` e `page_number`.
   - Insere na tabela FTS5 para busca instantânea por termos exatos, nomes de personagens e palavras-chave.
3. **Embeddings e Categorização Temática (Híbrido):**
   - **Vetorização:** gera embeddings locais (ex.: modelo compacto multilíngue quantizado via ONNX Runtime, ~384 dimensões) ou via API em nuvem quando conectado, mantendo consistência de espaço vetorial configurada no projeto.
   - **Etiquetas Temáticas e Resumo:** quando há internet, envia título + sumário + amostra representativa dos capítulos iniciais para o LLM em nuvem gerar de 2 a 5 tags temáticas e sugerir a prateleira. Se offline, marca `pending_ai_tagging` e processa automaticamente ao reconectar.

### 4.2 Motor de Busca Híbrida
Ao pesquisar na biblioteca, combina duas frentes usando **Reciprocal Rank Fusion (RRF)**:
- **Busca Lexical (FTS5):** ótima para nomes próprios, citações literais e códigos.
- **Busca Semântica (Cosseno nos embeddings):** ótima para conceitos ("onde o autor fala sobre solidão no espaço?").

### 4.3 Assistente Curador Animado (Estilo "Clippy")
- **Camada Visual (Rive):**
  - Personagem flutuante discreto no canto da tela de busca com estados animados (`idle`, `listening`, `searching`, `suggesting`, `celebrating`).
  - **Customização Fisionômica:** propriedades expostas na *State Machine* do Rive (formato do rosto/corpo, olhos, óculos, chapéu/adereço, paleta de cores) salvas em `curator_profile`.
- **Camada Conversacional e Dicas em Tempo Real:**
  - Enquanto o usuário digita (debounce de 250–400 ms), sugestões rápidas locais (autocomplete de autores, tags, capítulos e termos frequentes do FTS5) alimentam balões de dica sem custo de API.
  - Quando o usuário faz uma pergunta em linguagem natural ou solicita ajuda de curadoria, envia os top-$k$ chunks recuperados localmente (RAG) + o `voice_tone` configurado (ex.: *Professor Paciente*, *Curador Irônico*, *Direto ao Ponto*) para o LLM gerar a resposta com citações clicáveis (`book_id`, `page_number`).

---

## 5. Ambiente de Leitura e Suíte de Anotações Híbrida (S Pen)

### 5.1 Leitor PDF Estilo Livro Físico
- **Paginação e Layout:** modo página simples (smartphones/retrato) e página dupla com dobra central sutil (tablets em paisagem). Transição com física suave de virada ou deslize horizontal.
- **Perfis de Cor:**
  - *Papel Natural* (off-white quente),
  - *Sépia*,
  - *Noturno* (inversão inteligente ou filtro âmbar/baixo contraste mantendo figuras legíveis),
  - *Alto Contraste*.
- **Zoom e Navegação:** pinça com cache de tiles em alta resolução + barra inferior de capítulos (TOC) e miniaturas.

### 5.2 Algoritmo de Alternância Automática: Marca-Texto Magnético vs. Escrita Livre
Este é um dos diferenciais centrais do app e deve ser tratado com precisão geométrica e baixa latência:

1. **Captura de Ponteiro de Baixa Latência:**
   - Usar `Listener` (não apenas `GestureDetector`) para capturar eventos brutos `PointerDownEvent`, `PointerMoveEvent`, `PointerUpEvent`.
   - Diferenciar `PointerDeviceKind.stylus` (S Pen / Apple Pencil) de `touch` (dedo):
     - Quando a opção "Modo Somente Caneta para Anotar" estiver ativa, eventos `touch` fazem apenas scroll/virada de página (rejeição de palma natural), enquanto `stylus` desenha/destaca instantaneamente.
2. **Estrutura Espacial da Página:**
   - Ao abrir a página (e pré-carregar as páginas vizinhas $p-1$ e $p+1$), os retângulos normalizados `[0..1]` das linhas e palavras do PDF são indexados em uma grade espacial ou lista ordenada por eixo Y (`TextLineIndex`).
3. **Decisão no `onPointerDown`:**
   - Converte a coordenada do toque `(x, y)` para coordenadas normalizadas da página PDF.
   - Verifica interseção contra as *bounding boxes* de linhas de texto (com pequena tolerância vertical, ex.: ~4–6 dp).
   - **Caso A — Iniciou SOBRE uma linha de texto → `MagneticHighlightMode`:**
     - Conforme o ponteiro se move (`onPointerMove`), o sistema calcula o intervalo horizontal `[minX, maxX]` em cada linha interceptada pelo traço (ou entre a palavra inicial e a palavra sob o ponteiro atual, suportando seleção multi-linha).
     - Em vez de desenhar um traço torto do dedo/caneta, renderiza **faixas retangulares perfeitamente alinhadas à altura da linha e às letras**, com bordas levemente orgânicas/translúcidas (`BlendMode.multiply` no modo claro).
     - Ao soltar (`onPointerUp`), salva os `Rect` normalizados + `extracted_text` na tabela `annotations`.
   - **Caso B — Iniciou FORA das linhas de texto (margem ou espaço em branco) → `FreehandInkMode`:**
     - Alterna automaticamente para tinta livre, sem exigir que o usuário mude de ferramenta na barra.
     - Aplica suavização de traço (ex.: algoritmo estilo *perfect freehand* modulando espessura por `event.pressure` da S Pen e velocidade).
     - Renderiza o traço ativo em uma camada separada (`RepaintBoundary`) para manter 60/120 fps sem redesenhar a página PDF inteira a cada frame.
4. **Suporte Extra para S Pen:**
   - Botão lateral da S Pen (`kSecondaryStylusButton`): alterna temporariamente para borracha enquanto pressionado ou abre menu radial de cores/post-it.

### 5.3 Notas Adesivas (Post-its Digitais)
- Criação via toque longo em margem, botão flutuante ou ícone acoplado a um marca-texto magnético.
- Ancorados em `(page_number, rel_x, rel_y)` para manter posição exata independente de zoom ou orientação de tela.

---

## 6. Áudio (TTS + Clonagem de Voz) e Modo Foco

### 6.1 Narração TTS Híbrida e Clonagem de Voz
- **Fluxo de Reprodução:**
  1. Extrai os parágrafos ordenados da página atual (respeitando colunas de leitura).
  2. **Modo Padrão / Offline:** utiliza o motor TTS nativo do Android/iOS (zero custo, funcionamento sem internet).
  3. **Modo Voz Clonada (Nuvem):**
     - O usuário pode cadastrar ou selecionar um perfil de voz (ex.: áudio de referência autorizado de um professor ou voz personalizada via API como ElevenLabs / Cartesia / serviço próprio).
     - **Pipeline com Prefetch e Cache:** solicita síntese parágrafo a parágrafo, faz *prefetch* dos próximos 2 parágrafos em segundo plano e armazena os arquivos `.opus`/`.mp3` no cache local vinculados a `hash(text + voice_id)`. Assim, revisitar trechos já ouvidos funciona **offline** e sem custo duplicado.
  4. **Sincronização Visual:** destaca suavemente a frase/parágrafo atual no leitor PDF enquanto o áudio toca em segundo plano (com controles na tela de bloqueio via `audio_service`).

### 6.2 Modo Foco (Pomodoro + Integração com Sistema Operacional)
- **Temporizador Integrado:** ciclos configuráveis (ex.: 25/5 min ou personalizado), vinculado opcionalmente ao livro atual para registrar estatísticas reais de estudo (`total_reading_seconds`).
- **Integração Nativa via `MethodChannel`:**
  - **Android (Não Perturbe / DND):**
    - Usa `NotificationManager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)` ao iniciar o foco e restaura o estado anterior ao pausar/terminar.
    - Requer permissão especial `android.permission.ACCESS_NOTIFICATION_POLICY`, solicitada com tela explicativa guiando o usuário até `Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS`.
  - **iOS / iPadOS (Limitação de Plataforma e Solução):**
    - Por restrição de segurança do iOS, aplicativos de terceiros **não podem ligar ou desligar o modo "Não Perturbe / Foco" global do sistema programaticamente** sem ação do usuário.
    - **Abordagem recomendada no iOS:**
      1. Suprimir todas as notificações internas do próprio aplicativo durante a sessão.
      2. Implementar um **Focus Filter** (`SetFocusFilterIntent` via App Intents) para que, quando o Modo Foco do iOS estiver ativo, o app reaja automaticamente (ex.: ocultando badges/sugestões sociais).
      3. Oferecer integração guiada com **Atalhos (Shortcuts)** da Apple para usuários que desejarem acionar o DND automaticamente ao iniciar uma sessão.

---

## 7. Roadmap de Implementação

### Níveis 0A a 14 (Concluídos)
- [x] **Nível 0A & 0B:** Setup Flutter (Android/iOS), Drift + FTS5 + `sync_queue_entries`, `FileVault` (SHA-256 + validação anti-traversal) e `ImportBookService`.
- [x] **Nível 1 (MVP):** Estante virtual física (lombadas recolhidas ↔ capas expandidas, marca-páginas vermelho contínuo), filtros combinados e Leitor PDF estilo livro.
- [x] **Nível 2:** Motor híbrido S Pen (`TextLineIndex`, `StrokeModeClassifier`, `RepaintBoundary`, pressão, botão lateral, rejeição de palma) e post-its normalizados.
- [x] **Nível 3:** Pipeline em `Isolate` (chunking + FTS5 + embeddings locais 384d), busca híbrida RRF, auto-prateleiras com fila offline e Curador personalizável.
- [x] **Nível 4:** Orquestrador TTS híbrido (nativo offline + clonagem com cache SHA-256), destaque sincronizado e Modo Foco com bridge nativa Android DND / iOS Focus Filter.
- [x] **Nível 5:** Conectores Drive (`AppData`), OneDrive (`Approot`) e Dropbox (`App Folder`) com OAuth2 PKCE (Keystore/Keychain), `SyncEngine` LWW + tombstones, testes de conflito/queda de rede e CI no GitHub Actions.
- [x] **Nível 6:** Saneamento de repositório/`.gitignore`/`pubspec.yaml`, desacoplamento completo de DI (`lib/app/di/` sem UI), consolidação de `core/platform` e `core/network`, compactação de `sync_queue_entries` nos DAOs e refatoração modular do `BookReaderScreen`.
- [x] **Nível 7:** Migração Drift Schema v2 (`Bookmarks`, séries/favoritos/Para Ler/idioma TTS/`is_downloaded`, sincronia leitura↔áudio + snapshot tests), offload de PDF com reconexão via SHA-256, `CacheEvictionService` LRU/TTL, `UIApplicationSupportsMultipleScenes: true` no `Info.plist` e modo Multi-Documento / Tela Dividida com isolamento no Riverpod.
- [x] **Nível 8:** Integração definitiva de TTS/Foco no `BookReaderScreen` refatorado, corte automático de margens + divisão de páginas duplas escaneadas (`PdfPageCropCalculator`/`PdfCroppedPageFrame`), `NavigationJumpHistory`, `ChapterProgressCalculator`, `EdgeBrightnessGesture`, `OfflineDictionary` + `WordLookupSheet` (*"Perguntar ao Curador"*), `TtsOrchestrator.playContinuous` multipágina com trava de idioma e destaque/post-it em 1 toque no `TtsPlayerPanel`.
- [x] **Nível 9:** Abertura leve das portas da biblioteca histórica (`LibraryEntranceOverlay`, `< 1,5 s` com skip ao toque), Mesa de Leitura (`ReadingDeskView`, apenas `in_progress`) + prateleiras filtráveis via botão superior direito (`LibraryFilterSheet`) e voz (`CuratorVoiceRouter`), `WakeWordEngine` 100% offline (`"Hey, Curador!"` → `"Olá, como posso ajudar?"`) com desligamento imediato do microfone e `SettingsScreen` persistido em `FileAppSettingsStore`.
- [x] **Nível 10:** Atualização do `pdfrx` (`>=2.6.6 <2.7.0`) compatível com Flutter 3.50 + migração para `loadStructuredText`, `WakeWordPlugin.kt` (`SpeechRecognizer` offline Android com `createOnDeviceSpeechRecognizer` / `EXTRA_PREFER_OFFLINE`) + espelho `WakeWordBridge` (`SFSpeechRecognizer` `requiresOnDeviceRecognition = true`) no iOS ligados ao canal `projeto_leitor/wake_word`, permissão `RECORD_AUDIO` sob demanda com `WakeWordState.permissionDenied`, corte imediato ao sair para background e build `flutter build apk --debug` validado com `libpdfium.so`.
- [x] **Nível 11:** Lançador OAuth2 PKCE nativo (`OAuthBrowserPlugin.kt` / `NetworkStatusPlugin.kt` Android e `OAuthBrowserBridge` / `NetworkStatusBridge` iOS) com deep link `com.projetoleitor.app:/oauth2redirect`, validação CSRF (`state`), conexão de `GoogleDriveProvider` (`appDataFolder`) via `--dart-define` (`GOOGLE_DRIVE_CLIENT_ID`), políticas `autoSyncEnabled` / `autoSyncOnWifiOnly` (`SyncStatus.waitingForWifi`), fluxo real na `CloudSyncScreen` e guia `docs/CONFIGURACAO_GOOGLE_DRIVE_OAUTH.md`.
- [x] **Nível 12:** Nome final (`Leitor Inteligente`), ícone adaptativo Android + 15 PNGs opacos `AppIcon` iOS, splash nativa (`#F3ECE1`, incl. `values-v31` e `LaunchScreen.storyboard`), assinatura release via `android/key.properties` + ProGuard/R8 (`isMinifyEnabled` + `isShrinkResources`), build `flutter build apk --release` e roteiro `docs/CHECKLIST_TESTE_DISPOSITIVO.md`.
- [x] **Nível 13:** `FileDeviceIdStore` persistente no `SyncEngine` (`deviceIdResolver` único por aparelho), `SecureSecretStore` para `VoiceCloneConfig`, redirect `com.projetoleitor.app:/oauth2redirect` alinhado em todos os provedores OAuth, `--dart-define=GEMINI_API_KEY` opcional em `ai_curator_providers.dart`, menu `BookActionsSheet` com `softDeleteBook`/offload/organização nos cards da estante e entrada na UI para `SplitBookReaderScreen`.
- [x] **Nível 14:** `CloudPdfTransferService` (`uploadBookPdf`, `downloadBookPdf`, `uploadPendingLocalBooks`) sincronizando binários `pdfs/<file_hash>.pdf` com deduplicação, trava *single-flight*, integridade **SHA-256** via `FileVault.storePdfBytes` e respeito a `autoSyncOnWifiOnly`, integrado ao `BookActionsSheet`, restauração in-place no `BookReaderScreen` e backup em lote na `CloudSyncScreen`.
- [x] **Nível 15:** OCR 100% offline on-device via `projeto_leitor/ocr` (`OcrPlugin.kt` ML Kit Android + `OcrBridge` Vision iOS) integrado ao `PdfrxPageTextExtractor`, `BookIndexingPipeline` (`IndexingStatus.needsOcr`), marca-texto magnético S Pen (`_lineIndexForPage`), `PdfrxTtsContentLoader` e ação manual em `BookActionsSheet`; mais dreno automático não bloqueante da fila `ai_enrich` em `LibraryHomeView` e seção **IA & OCR On-Device** no `SettingsScreen`.
- [x] **Nível 16:** Fechamento da versão `1.0.0+16`: migração de `package:flutter/material.dart` para `package:material_ui/material_ui.dart` (dependência direta) e de `RadioListTile` para `RadioGroup`, `flutter analyze` sem avisos, lints de testes saneados, teste do Google Drive estabilizado, guia de distribuição por ABI (`--split-per-abi` / `appbundle`) e seção de manutenção Windows + OneDrive no `docs/CHECKLIST_TESTE_DISPOSITIVO.md`.

---

## 8. Pré-requisitos e Validação Local

```powershell
flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze --no-fatal-infos
flutter test -j 4
```
