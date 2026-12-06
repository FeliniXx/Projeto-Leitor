# Leitor de Livros PDF e Estante Inteligente

Aplicativo multiplataforma em **Flutter (Android/iOS)** offline-first focado em leitura imersiva estilo livro físico, estante visual interativa, anotações híbridas com suporte avançado a **S Pen / Stylus**, busca semântica offline/híbrida com assistente curador animado, narração TTS com clonagem de voz, modo foco integrado ao sistema e sincronização em nuvem entre dispositivos.

## Documentação

- [Arquitetura Técnica e Especificação do MVP](docs/ARQUITETURA_TECNICA_MVP.md)
- [CI (GitHub Actions)](.github/workflows/ci.yml)

---

## Não-Objetivos (Guardrails Permanentes)

- **Sem loja, catálogo fechado ou assinatura de acervo:** o aplicativo é exclusivamente um ambiente pessoal para a biblioteca do próprio usuário.
- **Sem explosão de formatos antigos:** NÃO adicionar suporte a DJVU, CHM, FB2, ODT, MOBI, DOC ou DOCX. Foco absoluto em **PDF + S Pen** com alta performance (EPUB permanece adiado para fase futura pós-núcleo).
- **Offline-First estrito:** abertura do app, leitura, anotações, busca local e ativação do Curador nunca podem travar por ausência de internet.

---

## Status Atual — Níveis 0A a 6 (Concluídos)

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

---

## Roadmap Pós-Nível 6 (Próximos Marcos)

- **Nível 7 — Evolução de Banco (Drift v2), Cache LRU & Suporte Multi-Documento:** migração segura v1 → v2 (`bookmarks`, séries, Favoritos, Para Ler, idioma TTS, sincronia leitura↔áudio), offload de PDF local preservando metadados/anotações com reconexão via `file_hash`, política LRU de cache e multi-janela/tela dividida (`UIApplicationSupportsMultipleScenes`).
- **Nível 8 — Conforto Avançado em PDF, Robustez TTS & Sinergia com o Curador:** integração definitiva de TTS/Foco no leitor refatorado, corte de margens brancas, divisão de páginas duplas escaneadas, histórico de saltos, páginas restantes do capítulo, gesto lateral de brilho, dicionário ao toque + "Perguntar ao Curador" e anotação rápida em 1 toque no TTS.
- **Nível 9 — Biblioteca Histórica Viva, Configurações & "Hey, Curador!":** abertura leve das portas da biblioteca (<1,5s com skip ao toque), Mesa de Leitura (`in_progress`) + prateleiras filtráveis ao fundo (botão e voz), `WakeWordEngine` offline (`"Hey, Curador!"` → `"Olá, como posso ajudar?"`) e Menu de Configurações completo.

---

## Validação Local (Windows / macOS / Linux)

```powershell
flutter clean
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze --no-fatal-infos
flutter test -j 4
```
