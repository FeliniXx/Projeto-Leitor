# Checklist de Build Release e Teste em Hardware Real — Leitor Inteligente

Roteiro prático para assinar o **APK de produção**, instalar em dispositivos reais (smartphone Android, tablet Samsung com **S Pen** e iPhone/iPad) e validar todas as capacidades do MVP antes de distribuir.

---

## 1. Assinatura Release (Produção) e Build

1. Gere o keystore de upload (uma única vez — **nunca** commite arquivos `.jks`/`.keystore`):
   ```powershell
   keytool -genkey -v `
     -keystore android\upload-keystore.jks `
     -keyalg RSA -keysize 2048 -validity 10000 `
     -alias leitor_inteligente
   ```
2. Copie [android/key.properties.example](../android/key.properties.example) para `android/key.properties` (já ignorado pelo `.gitignore`) e preencha `storePassword`, `keyPassword`, `keyAlias` e `storeFile`.
3. Se for testar sincronização real com o Google Drive, capture o **SHA-1** do seu keystore e cadastre-o no Google Cloud Console (ver [CONFIGURACAO_GOOGLE_DRIVE_OAUTH.md](CONFIGURACAO_GOOGLE_DRIVE_OAUTH.md)):
   ```powershell
   keytool -list -v -keystore android\upload-keystore.jks -alias leitor_inteligente
   ```
4. Compile o APK de produção com R8 / shrink de recursos ativados:
   ```powershell
   # Build padrão offline-first:
   flutter build apk --release

   # Build com Google Drive OAuth habilitado:
   flutter build apk --release `
     --dart-define=GOOGLE_DRIVE_CLIENT_ID=SEU_CLIENT_ID.apps.googleusercontent.com

   # Distribuição enxuta (recomendado): um APK por arquitetura.
   # O APK universal inclui 3 ABIs + modelos do ML Kit (~107 MB); o arm64-v8a fica bem menor.
   flutter build apk --release --split-per-abi

   # Play Store (entrega apenas a ABI do aparelho):
   flutter build appbundle --release

   # Opcional: chave Gemini para refinar tags/prateleiras na nuvem (sem ela, tudo segue 100% offline):
   #   --dart-define=GEMINI_API_KEY=SUA_CHAVE
   ```
   *(Se `android/key.properties` ainda não existir, `android/app/build.gradle.kts` usa assinatura debug temporária apenas para validação local do R8.)*

---

## 2. Instalação no Aparelho

Com depuração USB ativa:
```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```
Ou copie `build/app/outputs/flutter-apk/app-release.apk` diretamente para o aparelho e instale pelo gerenciador de arquivos.

---

## 3. Roteiro de Validação em Dispositivo Real

### 3.1 Identidade Visual, Splash e Abertura
- [ ] Ícone adaptativo (**Leitor Inteligente**) aparece corretamente na gaveta de apps (quadrado arredondado, círculo e tema claro/escuro).
- [ ] Splash screen abre imediatamente em tom pergaminho (`#F3ECE1`) sem flash branco/preto e exibe o emblema centralizado antes das portas da biblioteca.
- [ ] Abertura leve das portas (`< 1,5 s`) executa sem travar e aceita **skip instantâneo** ao tocar em qualquer ponto da tela.

### 3.2 Estante, Mesa de Leitura e Filtros
- [ ] **Mesa de Leitura** em primeiro plano exibe apenas livros com status `Em andamento` prontos para retomada em 1 toque.
- [ ] Prateleiras ao fundo alternam suavemente entre bloco de lombadas recolhidas e capas frontais com marca-páginas vermelho contínuo.
- [ ] Botão de filtros no topo direito (`LibraryFilterSheet`) combina Autor, Assunto/Tag, Palavra-chave, Série, Favoritos, Para Ler, Status, Data e Ordenação.

### 3.3 Importação e Leitor PDF (PDFium)
- [ ] Importar um PDF real extrai capa/cor da lombada, grava hash SHA-256 no cofre local e conclui indexação sem bloquear a UI.
- [ ] Páginas renderizam nítidas em modo retrato (1 página) e paisagem em tablet (2 páginas com dobra central).
- [ ] Zoom por pinça/duplo toque, sumário **TOC**, histórico de saltos (*"Voltar p. X"*) e contador de páginas restantes no capítulo funcionam normalmente.
- [ ] Perfis de cor (*Papel Natural*, *Sépia*, *Noturno*, *Alto Contraste*), controle de brilho na borda esquerda e **Corte Automático de Margens** / divisão de páginas duplas escaneadas respondem sem falhas.

### 3.4 Anotações Híbridas com S Pen / Stylus
- [ ] Iniciar o traço da **S Pen** diretamente sobre o texto ativa o **Marca-Texto Magnético** alinhado à altura da linha e salva o texto extraído.
- [ ] Iniciar o traço na margem ou espaço em branco alterna automaticamente para **Escrita Livre** com variação de espessura por pressão.
- [ ] Segurar o **botão lateral da S Pen** apaga traços/destaques sob a ponta.
- [ ] Com **"Modo somente caneta (S Pen)"** ligado, tocar a página com dedo/palma não cria rabiscos acidentais e apenas vira/arrasta a página.
- [ ] Post-its digitais mantêm a âncora proporcional `[0..1]` após zoom e rotação de tela.

### 3.5 Busca Semântica, Dicionário e Curador
- [ ] Toque longo em uma palavra abre o **Dicionário Offline** + botão **"Perguntar ao Curador"** citando páginas do livro.
- [ ] Busca Semântica combina FTS5 + embeddings locais e abre o livro exatamente na página da citação.
- [ ] Customização fisionômica e tom de voz do Curador são persistidos entre reinicializações do app.

### 3.6 `"Hey, Curador!"` (Offline, Permissão & Background)
- [ ] Ao abrir o app pela primeira vez (com o toggle desligado), **nenhum** pedido de permissão de microfone aparece.
- [ ] Ligar `"Escuta offline 'Hey, Curador!'"` nas Configurações solicita `RECORD_AUDIO` (ou fala no iOS) apenas naquele momento.
- [ ] Recusar a permissão reverte o toggle para desligado sem loop de pop-ups e exibe o botão **"Abrir permissões do app"**.
- [ ] Com a escuta ativa, dizer `"Hey, Curador! filtrar autor ..."` abre o painel com saudação *"Olá, como posso ajudar?"* e aplica o filtro.
- [ ] Desativar o toggle ou minimizar o app (ir para background) libera o microfone / `SpeechRecognizer` imediatamente.

### 3.7 Narração TTS & Modo Foco
- [ ] Iniciar TTS na página lê parágrafos continuamente avançando de página e destacando a frase atual.
- [ ] Bloquear a tela mantém a narração ativa e exibe controles funcionais (Play/Pause/Avançar/Voltar) na tela de bloqueio / notificação.
- [ ] Botão de captura em 1 toque no player cria marca-texto ou post-it no trecho narrado.
- [ ] Iniciar **Modo Foco (Pomodoro)** no Android solicita acesso de *Não Perturbe* (`ACCESS_NOTIFICATION_POLICY`), ativa o DND durante a sessão e **restaura** o estado anterior ao encerrar ou após reiniciar o app se fechado no meio.

### 3.8 Sincronização Google Drive (`AppData`) & Cache Offline
- [ ] (Com `GOOGLE_DRIVE_CLIENT_ID` configurado) Tocar em **Conectar** no Google Drive abre o navegador / Custom Tab, conclui o login e retorna ao app via `com.projetoleitor.app:/oauth2redirect`.
- [ ] Com **"Sincronizar apenas via Wi-Fi"** ligado e o aparelho em 4G/5G, o status exibe *"Aguardando Wi-Fi"* sem consumir dados móveis (mantendo botão manual opcional).
- [ ] Configurações de limite LRU e botões **Aplicar política LRU agora** / **Limpar cache de áudio TTS** funcionam sem apagar livros abertos no leitor.
- [ ] **Teste em Modo Avião:** fechar o app completamente, ativar Modo Avião e reabrir — estante, leitura, PDF, S Pen, busca local e Curador continuam 100% funcionais.

### 3.9 OCR Offline, Fila de IA e PDFs na Nuvem
- [ ] Importar um **PDF escaneado** (somente imagens): a indexação conclui sem travar; o livro fica com status `needs_ocr` até rodar o OCR.
- [ ] Menu do livro → **Executar OCR / Reindexar texto** extrai o texto localmente (sem internet) e a busca semântica passa a encontrar trechos desse livro.
- [ ] Em página escaneada, a **S Pen** sobre uma linha ativa o Marca-Texto Magnético e o **TTS** lê e destaca a frase atual.
- [ ] Configurações → **IA & OCR On-Device** mostra a quantidade de itens pendentes; com `GEMINI_API_KEY` o botão **Processar fila IA agora** esvazia a fila e sem a chave informa o modo 100% offline.
- [ ] Menu do livro → **Enviar PDF para a nuvem** / **Baixar PDF da nuvem** respeita *Somente Wi-Fi* e rejeita arquivo corrompido (SHA-256).
- [ ] Dois aparelhos na mesma conta Google Drive mantêm progresso, marcadores e anotações sincronizados (cada aparelho com `device_id` próprio).

---

## 4. Manutenção do Projeto (Windows + OneDrive)

- **Build travando em `mergeReleaseResources` (`AccessDeniedException`)**: o OneDrive bloqueia `build/`. Pare o Gradle (`cd android; .\gradlew.bat --stop`), apague `build\app` com `cmd /c "rmdir /s /q build\app"` e rode o build novamente. O ideal é manter o projeto fora de pastas sincronizadas.
- **`git`: `fatal: mmap failed: Invalid argument`**: objetos antigos de `.git/objects` ficam como placeholders na nuvem. Prefira *"Manter sempre neste dispositivo"* na pasta `.git` e faça o *stage* de caminhos explícitos (`git update-index --add <arquivos>`); nunca adicione `build/`, `*.apk`, `*.jks` ou `android/key.properties`.
- **Testes**: antes de `flutter test`, remova `build\unit_test_assets` para evitar bloqueios de arquivo do OneDrive.
- **Memória**: pare o daemon Gradle após cada build (`.\gradlew.bat --stop`) em máquinas com pouca RAM.
