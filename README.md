# Leitor de Livros PDF e Estante Inteligente

Aplicativo multiplataforma em **Flutter (Android/iOS)** focado em leitura imersiva estilo livro físico, estante visual interativa, anotações híbridas com suporte avançado a **S Pen / Stylus**, busca semântica offline/híbrida com assistente curador animado, narração TTS com clonagem de voz e modo foco integrado ao sistema.

## Documentação

- [Arquitetura Técnica e Especificação do MVP](docs/ARQUITETURA_TECNICA_MVP.md)

## Status Atual — Milestone 0 & Milestone 1 (MVP Estante + Leitor)

- **Milestone 0 (Fundação Offline-First):**
  - Drift (SQLite) + triggers **FTS5** (`document_chunks_fts`) + fila `sync_queue`.
  - `BooksDao`, `FileVault` (SHA-256 em streaming), `ImportBookService` + `PdfiumMetadataExtractor` (`pdfrx`) + `SpineColorExtractor`.
- **Milestone 1 (Estante Virtual & Leitor PDF):**
  - Estante com fundo em textura sutil de madeira e prateleira física (`WoodShelfBackground`, `ShelfPlank`).
  - Blocos recolhidos (visão de lombada com espessura proporcional + aba vermelha) expandindo para capas frontais com barra de progresso e **marca-páginas vermelho contínuo** (`BookBlockCard`, `RedRibbonBookmark`).
  - Barra de filtros combinados por **Autor**, **Data**, **Status de leitura** e ordenação (`LibraryFilterBar`).
  - Leitor PDF estilo livro (`BookReaderScreen`) com página única/dupla, zoom (`InteractiveViewer`), sumário TOC (`TocBottomSheet`), perfis de cor (`Natural`, `Sépia`, `Noturno`, `Alto Contraste`) e salvamento automático de progresso.

## Como Instalar o Flutter SDK e Validar Localmente (Windows)

```powershell
# Exemplo de instalação rápida via winget (caso ainda não tenha o Flutter no PATH):
winget install --id Google.Flutter -e

# Na raiz do projeto, após reiniciar o terminal:
flutter create --org com.projetoleitor --platforms=android,ios .
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```
