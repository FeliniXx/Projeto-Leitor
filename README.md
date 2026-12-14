# Leitor de Livros PDF e Estante Inteligente

Aplicativo multiplataforma em **Flutter (Android/iOS)** offline-first focado em leitura imersiva estilo livro físico, estante visual interativa, anotações híbridas com suporte avançado a **S Pen / Stylus**, busca semântica offline/híbrida com assistente curador animado, narração TTS com clonagem de voz, modo foco integrado ao sistema e sincronização em nuvem entre dispositivos.

## Documentação

- [Arquitetura Técnica e Especificação do MVP](docs/ARQUITETURA_TECNICA_MVP.md)
- [Configuração Google Drive OAuth 2.0 (PKCE + AppData)](docs/CONFIGURACAO_GOOGLE_DRIVE_OAUTH.md)
- [Checklist de Release e Teste em Hardware Real](docs/CHECKLIST_TESTE_DISPOSITIVO.md)
- [CI (GitHub Actions)](.github/workflows/ci.yml)

---

## Não-Objetivos (Guardrails Permanentes)

- **Sem loja, catálogo fechado ou assinatura de acervo:** o aplicativo é exclusivamente um ambiente pessoal para a biblioteca do próprio usuário.
- **Sem explosão de formatos antigos:** NÃO adicionar suporte a DJVU, CHM, FB2, ODT, MOBI, DOC ou DOCX. Foco absoluto em **PDF + S Pen** com alta performance (EPUB permanece adiado para fase futura pós-núcleo).
- **Offline-First estrito:** abertura do app, leitura, anotações, busca local e ativação do Curador nunca podem travar por ausência de internet.

---

## Status Atual — Níveis 0A a 16 (Concluídos)

- **Nível 0A & 0B (Fundação Offline-First):**
  - Drift (SQLite) + triggers **FTS5** (`document_chunks_fts`) + fila `sync_queue_entries` com compactação por `(entity_type, entity_id)`.
  - `BooksDao`, `AnnotationsDao`, `SearchDao`, `CuratorDao`, `TtsCacheDao`, `FocusDao`, `SyncDao`.
  - `FileVault` (SHA-256 em streaming e validação anti-*path traversal* via `assertSafeFileKey`), `ImportBookService`, `PdfiumMetadataExtractor` (`pdfrx`) e `SpineColorExtractor`.
- **Nível 1 (Estante Virtual & Leitor PDF Core):**
  - Estante com textura sutil de madeira e prateleira física (`WoodShelfBackground`, `ShelfPlank`).
  - Blocos recolhidos (lombada com espessura proporcional e aba vermelha) expandindo para capas frontais com barra de progresso e **marca-páginas vermelho contínuo** (`BookBlockCard`, `RedRibbonBookmark`).
  - Filtros combinados por **Autor**, **Data**, **Status de leitura** e ordenação (`LibraryFilterBar` + `LibraryFilterState`).
  - Leitor PDF estilo livro (`BookReaderScreen`) com página única/dupla, zoom (`InteractiveViewer`), sumário TOC (`TocBottomSheet`) e perfis de cor (`Papel Natural`, `Sépia`, `Noturno`, `Alto Contraste`).
- **Nível 2 (Suíte Híbrida de Anotações — S Pen & Post-its):**
  - `TextLineIndex` por página (`PdfrxTextLineAdapter`) e motor `StrokeModeClassifier` (`onPointerDown` decide **Marca-Texto Magnético** vs **Escrita Livre**).
  - `AnnotationCanvasLayer` com `RepaintBoundary` dedicado, pressão da S Pen, botão lateral para borracha, rejeição de palma (*Somente S Pen*) e `StickyNoteOverlay` ancorado em coordenadas normalizadas `[0..1]`.
- **Nível 3 (IA Semântica, Prateleiras Automáticas & Curador):**
  - Pipeline em `Isolate` (`BookIndexingPipeline`, `TextChunker`, `LocalSemanticEmbeddingProvider`).
  - Busca híbrida FTS5 BM25 + similaridade cosseno com RRF (`HybridSearchEngine`).
  - Auto-etiquetagem e prateleiras temáticas com fila offline (`AutoShelfService`, `LlmClient`, `CuratorPromptSanitizer`).
  - `CuratorSearchScreen` (debounce de 300 ms), `CuratorAvatarWidget` e `CuratorCustomizationScreen`.
- **Nível 4 (TTS Híbrido & Modo Foco Nativo):**
  - `TtsOrchestrator` com fallback offline nativo, cliente de clonagem de voz (`HttpVoiceCloneClient`), prefetch e cache em disco por hash SHA-256 (`tts_audio_caches`), `TtsHighlightOverlay` e `TtsPlayerPanel`.
  - `FocusSessionController` e `FocusSessionSheet` com pontes nativas Android (`FocusDndPlugin.kt` / `TtsPlaybackPlugin.kt` / `TtsPlaybackService.kt`) e iOS (`AppDelegate.swift` + Focus Filter).
- **Nível 5 (Sincronização em Nuvem & Hardening):**
  - `OAuth2PkceClient` + `SecureTokenStore` (`SecureTokenPlugin.kt` AES-GCM no Android Keystore / Keychain no iOS).
  - `CloudStorageProvider` com conectores `GoogleDriveProvider` (`AppData`), `OneDriveProvider` (`Approot`) e `DropboxProvider` (`App Folder`).
  - `SyncEngine` com backoff exponencial, merge sem perda (LWW + tombstones + `max(furthestPage)`), sanitização de caminhos (`CloudPathSanitizer`) e resiliência contra deltas truncados.
- **Nível 6 (Revisão Geral, Saneamento & Refatoração Estrutural):**
  - `.gitignore` blindado, `pubspec.yaml` enxugado (remoção de `sqlite3` direto redundante) e artefatos de IDE limpos.
  - `lib/app/di/core_providers.dart` desacoplado de widgets (`LibraryFilterState` extraído para `domain/`) e modularizado por feature (`database_providers.dart`, `bookshelf_providers.dart`, `ai_curator_providers.dart`, `sync_providers.dart`, `tts_focus_providers.dart`).
  - `lib/core/platform/` (`PlatformChannels`, `FocusModeBridge`) e `lib/core/network/` (`NetworkReachabilityProbe`, `OAuth2PkceClient`, `SecureTokenStore`) consolidados.
  - Compactação automática em `sync_queue_entries` (`sync_queue_compactor.dart` e `SyncDao.compactQueue()`).
  - `BookReaderScreen` fatiado em `ReaderController`, `PdfViewportLayer`, `ReaderOverlaysStack` (isolado em `RepaintBoundary` para 60/120 Hz na S Pen) e `ReaderChrome`.
- **Nível 7 (Drift Schema v2, Cache LRU & Multi-Documento):**
  - Migração segura **Drift Schema v1 → v2** (`MigrationStrategy` + schema snapshots em `drift_schemas/`) adicionando tabela `bookmarks` (`BookmarksDao`), colunas de organização em `books` (`series_name`, `series_index`, `is_favorite`, `is_to_read`, `preferred_tts_language`, `is_downloaded`) e sincronia visual↔TTS em `reading_progresses` (`last_tts_page`, `last_tts_segment_index`), integrados ao `SyncDeltaBundle` v2 e `SyncDao`.
  - Offload de PDF local (`ImportBookService.offloadLocalPdf`) preservando capa, progresso, marcadores, anotações e post-its, com reconexão automática via `file_hash` (SHA-256) ao reimportar.
  - `CacheEvictionService` com política LRU + TTL (`maxTtsCacheBytes`, `maxPdfVaultBytes`, `protectedBookIds`) sobre `FileVault` e `tts_audio_caches`, além de limpeza manual.
  - Multi-janela iPadOS (`UIApplicationSupportsMultipleScenes: true` no `Info.plist`) e modo **Multi-Documento / Tela Dividida** (`SplitBookReaderScreen`, `SplitReaderSessionNotifier`, `readerControllerProvider` isolado por `(paneId, bookId)` e `TtsHighlight` com escopo por `bookId`).
- **Nível 8 (Conforto Avançado em PDF, Robustez TTS & Sinergia com o Curador):**
  - Integração definitiva de `TtsPlayerPanel`, `TtsHighlightOverlay` e `FocusSessionSheet` no `BookReaderScreen` refatorado (`ReaderChrome`, `ReaderOverlaysStack`, `ReaderController`).
  - Corte automático de margens brancas com margem ajustável e divisão de páginas duplas escaneadas em coluna única (`PdfPageCropCalculator`, `PdfCroppedPageFrame`), preservando coordenadas `[0..1]` da S Pen e post-its.
  - Histórico de saltos (`NavigationJumpHistory` + chip flutuante *"Voltar p. X"*) e indicador de páginas restantes no capítulo via TOC (`ChapterProgressCalculator`).
  - Gesto lateral de brilho somente por toque (`EdgeBrightnessGesture`, sem conflitar com S Pen ou swipe de página) e adaptação retrato (1 página) ↔ paisagem tablet (2 páginas).
  - Dicionário instantâneo offline (`OfflineDictionary`) + *"Perguntar ao Curador"* contextual (`WordLookupSheet`) utilizando o tom salvo em `curator_profiles` e trechos indexados do livro.
  - Refinamento do TTS (`TtsSegmenter`, `TtsOrchestrator.playContinuous`, `TtsPlaybackPlugin.kt`, `AppDelegate.swift`): narração contínua multipágina com prefetch paralelo, trava de idioma por livro, sincronia bidirecional com debounce e captura de destaque/post-it em 1 toque.
- **Nível 9 (Biblioteca Histórica Viva, Menu de Configurações & "Hey, Curador!"):**
  - Abertura cinematográfica leve em vetores 2D com parallax (`LibraryEntranceOverlay`, duração `< 1,5 s` em paralelo ao carregamento do Drift) e skip instantâneo ao toque em qualquer ponto ou desativação nas Configurações.
  - Ambiente espacial da Home (`LibraryHomeView`, `BookshelfScreen`): **Mesa de Leitura** em primeiro plano (`ReadingDeskView`) exibindo exclusivamente livros `in_progress` prontos para retomada em 1 toque, e prateleiras navegáveis ao fundo filtráveis via botão superior direito (`LibraryFilterSheet`) por tema/prateleira, autor, assunto/tag, palavra-chave, série/volume, Favoritos, Para Ler, status, data e ordenação.
  - Escuta 100% offline em primeiro plano desacoplada atrás de `WakeWordEngine` (`OfflineKeywordWakeWordEngine`, canal `projeto_leitor/wake_word`) para `"Hey, Curador!"` com saudação padronizada *"Olá, como posso ajudar?"*, painel `CuratorAssistantSheet` (botão dedicado ou voz) e roteador `CuratorVoiceRouter` equivalente ao filtro manual.
  - Menu de Configurações persistido localmente (`SettingsScreen`, `AppSettings`, `FileAppSettingsStore`, `appSettingsProvider`) com toggles de animação de entrada, escuta `"Hey, Curador!"` (desligando o microfone imediatamente ao desativar), saudação falada do Curador, modo somente S Pen, limites e limpeza manual de cache LRU (`CacheEvictionService`) e preferências de sincronização em nuvem.
- **Nível 10 (Compatibilidade `pdfrx`, Build Android Instalável & Voz Nativa Offline):**
  - Atualização do `pdfrx` (`>=2.6.6 <2.7.0` / `pdfium_flutter 0.3.1`) compatível com Flutter 3.50 (`material_ui`) e migração dos adaptadores (`PdfrxPageTextExtractor`, `PdfrxTtsContentLoader` e `BookReaderScreen._lineIndexForPage` com `loadStructuredText(ensureLoaded: true)`).
  - Bridge nativa offline Android (`WakeWordPlugin.kt`, `MainActivity.kt`, `AndroidManifest.xml`) no canal `projeto_leitor/wake_word` usando `SpeechRecognizer.createOnDeviceSpeechRecognizer` (Android 12+) com fallback `EXTRA_PREFER_OFFLINE = true`, permissão `RECORD_AUDIO` solicitada estritamente sob demanda ao ativar `"Hey, Curador!"`, atalho `openAppSettings` e corte imediato (`cancel()`/`destroy()`) ao desativar ou ir para background.
  - Espelho iOS (`WakeWordBridge` em `AppDelegate.swift` + `Info.plist`) com `SFSpeechRecognizer` (`requiresOnDeviceRecognition = true`), autorização sob demanda e encerramento imediato em `willResignActiveNotification` / `didEnterBackgroundNotification`.
  - Tratamento explícito de `WakeWordState.permissionDenied` (`settings_providers.dart`, `SettingsScreen`, `LibraryHomeView`) revertendo o toggle sem loop de prompt e preservando diálogos ativos de permissão do SO.
  - Ajuste de memória do Gradle (`android/gradle.properties`, heap 2 GB) e geração validada de `app-debug.apk` com `libpdfium.so` e `libsqlite3.so` empacotados (`arm64-v8a`, `armeabi-v7a`, `x86_64`).
- **Nível 11 (Sincronização Real Google Drive `AppData` com OAuth2 PKCE + Deep Link):**
  - Canais nativos `projeto_leitor/oauth` (`OAuthBrowserPlugin.kt` com Chrome Custom Tabs / `onNewIntent` no Android e `OAuthBrowserBridge` com `ASWebAuthenticationSession` no iOS) e `projeto_leitor/network` (`NetworkStatusPlugin.kt` / `NWPathMonitor`), com deep link `com.projetoleitor.app:/oauth2redirect` registrado em `AndroidManifest.xml` e `Info.plist`.
  - Fluxo interativo `OAuth2PkceClient.authenticateInteractive` com PKCE `S256`, proteção CSRF por `state`, tratamento de cancelamento (`OAuthBrowserCancelledException`) e armazenamento cifrado no Keystore/Keychain (`SecureTokenPlugin.kt` / `SecureTokenBridge`).
  - Conexão real de `GoogleDriveProvider` (`appDataFolder`) no DI (`sync_providers.dart`, `--dart-define=GOOGLE_DRIVE_CLIENT_ID`), hidratação offline sem chamadas de rede no boot, políticas `autoSyncEnabled` e `autoSyncOnWifiOnly` (`SyncStatus.waitingForWifi` no `SyncEngine` e retomada em `LibraryHomeView`), botão manual para dados móveis na `CloudSyncScreen` e guia [CONFIGURACAO_GOOGLE_DRIVE_OAUTH.md](docs/CONFIGURACAO_GOOGLE_DRIVE_OAUTH.md).
- **Nível 12 (Identidade Visual, APK Release Assinado & Validação em Hardware Real):**
  - Nome definitivo (**Leitor Inteligente**) aplicado em `AndroidManifest.xml` e `Info.plist`, ícone adaptativo Android vetorial (`mipmap-anydpi-v26`, livro com fita vermelha `#B83A2D` e ponta de S Pen `#D4A359` sobre nogueira `#5B3A29`) + ícones PNG legados e `AppIcon` iOS opaco em todas as resoluções.
  - *Splash screen* nativa `#F3ECE1` sem flash branco em Android (`values`, `values-night`, `values-v31` e `launch_background.xml`) e iOS (`LaunchScreen.storyboard` + `LaunchImage.imageset`).
  - Configuração de assinatura release via `android/key.properties` ([key.properties.example](android/key.properties.example), `.gitignore` para `.jks`/`.keystore`), regras R8/ProGuard em [proguard-rules.pro](android/app/proguard-rules.pro) com `isMinifyEnabled = true` e `isShrinkResources = true` no `build.gradle.kts`, e roteiro [CHECKLIST_TESTE_DISPOSITIVO.md](docs/CHECKLIST_TESTE_DISPOSITIVO.md).
- **Nível 13 (Endurecimento Multi-Dispositivo, Ações na Estante & Segurança):**
  - Identificador único persistente por instalação (`DeviceIdStore` / `FileDeviceIdStore` em `device_id.txt`) integrado ao `SyncEngine` via `deviceIdResolver`, eliminando a colisão `'local-device'` entre aparelhos.
  - Persistência cifrada em Keystore/Keychain para `VoiceCloneConfig` (`SecureSecretStore` em `MethodChannelSecureTokenStore`), alinhamento do redirect URI `com.projetoleitor.app:/oauth2redirect` nos três provedores OAuth e suporte opcional ao `GeminiLlmClient` via `--dart-define=GEMINI_API_KEY`.
  - Menu completo de organização por livro (`BookActionsSheet` em `BookBlockCard`: **Favorito**, **Para Ler**, **Série/Volume & Idioma TTS**, **Offload local** e **Remover da estante** com `softDeleteBook` + tombstone), além do acesso direto ao modo **Tela Dividida** (`SplitBookReaderScreen`) pela barra superior da estante e pelo menu do livro.
- **Nível 14 (Sincronização de Binários PDF na Nuvem Sob Demanda + SHA-256):**
  - Serviço `CloudPdfTransferService` (`uploadBookPdf`, `downloadBookPdf`, `uploadPendingLocalBooks`) gravando `pdfs/<file_hash>.pdf` com deduplicação remota, trava *single-flight* por livro, verificação de integridade **SHA-256** via `FileVault.storePdfBytes` (`FileIntegrityException`) e respeito estrito à política `autoSyncOnWifiOnly` com *override* opcional para dados móveis.
  - Ações **Baixar PDF da nuvem** / **Enviar PDF para a nuvem** em `BookActionsSheet`, restauração in-place no `BookReaderScreen` (reabrindo o PDF imediatamente ao baixar) e botão **Backup de PDFs** em lote na `CloudSyncScreen`.
- **Nível 15 (OCR Offline On-Device para PDFs Escaneados & Fila IA Automática):**
  - Bridge nativa 100% offline no canal `projeto_leitor/ocr` (`OcrPlugin.kt` com Google ML Kit Latin bundled no Android e `OcrBridge` com Apple Vision `VNRecognizeTextRequest` no iOS) e contrato `OcrTextRecognizer` / `MethodChannelOcrTextRecognizer`.
  - Fallback automático de OCR no `PdfrxPageTextExtractor`, no leitor S Pen (`BookReaderScreen._lineIndexForPage` convertendo caixas OCR em `TextLineIndex`), no `PdfrxTtsContentLoader` (leitura e destaque sincronizado em páginas escaneadas) e sinalização `IndexingStatus.needsOcr` no `BookIndexingPipeline`.
  - Ação manual **Executar OCR / Reindexar texto** em `BookActionsSheet`, dreno automático não bloqueante da fila `ai_enrich` no `AppLifecycleState.resumed` (`AutoShelfService.processPendingEnrichmentQueueAsync`) quando `GEMINI_API_KEY` está configurada e painel **IA & OCR On-Device** em `SettingsScreen` (`watchPendingAiEnrichmentCount` + disparo manual).
- **Nível 16 (Fechamento da Versão 1.0 & Manutenção):**
  - Versão `1.0.0+16` em `pubspec.yaml`; migração de todos os `package:flutter/material.dart` (depreciado no Flutter 3.50) para `package:material_ui/material_ui.dart` (dependência direta) e `RadioListTile` do Curador migrado para `RadioGroup`, zerando os avisos do `flutter analyze`.
  - Limpeza de lints (`avoid_relative_lib_imports`, `prefer_const_declarations`, `unnecessary_import`) e estabilização do teste de sincronização com Google Drive (`InMemoryDeviceIdStore` + espera limitada).
  - Guia de distribuição com APK por ABI (`--split-per-abi`) / `appbundle` para reduzir o tamanho de instalação, roteiro de validação ampliado (OCR, fila IA, PDF na nuvem) e dicas de manutenção para Windows + OneDrive em [CHECKLIST_TESTE_DISPOSITIVO.md](docs/CHECKLIST_TESTE_DISPOSITIVO.md).

---

## Validação e Build Local (Windows / macOS / Linux)

```powershell
flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze --no-fatal-infos
flutter test -j 4
flutter build apk --release --split-per-abi   # APKs menores por arquitetura (arm64-v8a recomendado)
flutter build appbundle --release             # Play Store
```

## Visualização no Navegador (moldura de celular)

```powershell
dart tool/preview/servidor.dart
```

Abra <http://localhost:8123>. A página mostra a tela inicial real do app com livros fictícios (`lib/main_preview.dart`), recompila a cada arquivo salvo em `lib/` ou `assets/` e permite trocar aparelho, orientação e tamanho do texto. Não há banco de dados, leitor de PDF nem recursos nativos: tocar num livro abre os controles do leitor sobre uma página fictícia, e o que depende do resto só mostra um aviso ou não funciona. A validação final continua sendo no aparelho.
