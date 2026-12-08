# Configuração do Google Drive OAuth 2.0 (PKCE + AppData)

Este guia descreve como gerar e injetar um **Client ID OAuth 2.0** próprio no aplicativo **Leitor Inteligente** para habilitar a sincronização real com a pasta oculta **`appDataFolder`** do Google Drive — sem expor segredos no repositório Git e mantendo o modo 100% offline-first.

---

## 1. Criar Projeto e Ativar a Google Drive API

1. Acesse o [Google Cloud Console](https://console.cloud.google.com/).
2. Crie um projeto novo (ex.: `leitor-inteligente-sync`) ou selecione um projeto existente.
3. No menu **APIs e serviços → Biblioteca**, procure por **Google Drive API** e clique em **Ativar**.

---

## 2. Configurar a Tela de Consentimento OAuth

1. Acesse **APIs e serviços → Tela de permissão OAuth** (ou *Google Auth Platform → Branding / Audience*).
2. Selecione tipo **Externo**.
3. Preencha nome do app (`Leitor Inteligente`), e-mail de suporte e contato de desenvolvedor.
4. Em **Escopos**, adicione **exclusivamente**:
   - `https://www.googleapis.com/auth/drive.appdata`
   > **Privacidade:** esse escopo restringe o aplicativo apenas à pasta oculta `AppData` dedicada ao próprio app, sem permissão de leitura ou escrita nos seus documentos pessoais do Google Drive.
5. Enquanto o app estiver em modo **Teste** (*Testing*), adicione a(s) sua(s) conta(s) Google em **Usuários de teste**.

---

## 3. Criar as Credenciais OAuth 2.0 (PKCE sem Client Secret)

### Opção A — Android (`applicationId` + SHA-1) ou iOS (`Bundle ID`)

1. Acesse **APIs e serviços → Credenciais → Criar credenciais → ID do cliente OAuth**.
2. Para **Android**:
   - **Tipo de aplicativo:** Android
   - **Nome do pacote:** `com.projetoleitor.projeto_leitor`
   - **Impressão digital SHA-1** (chave de debug local no Windows):
     ```powershell
     keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
     ```
   - *(Para builds de release no Nível 12, cadastre também o SHA-1 do keystore de produção.)*
3. Para **iOS**:
   - **Tipo de aplicativo:** iOS
   - **Bundle ID:** verifique o identificador configurado no Runner do Xcode.
4. O Google gera um Client ID no formato `1234567890-abc...apps.googleusercontent.com`.

### Redirect URI / Deep Link

O aplicativo escuta o scheme customizado `com.projetoleitor.app` em:
- Android: `<intent-filter>` configurado em `android/app/src/main/AndroidManifest.xml` recebendo `com.projetoleitor.app:/oauth2redirect`.
- iOS: `CFBundleURLSchemes = [com.projetoleitor.app]` configurado em `ios/Runner/Info.plist` via `ASWebAuthenticationSession`.

Por padrão, o `GOOGLE_DRIVE_REDIRECT_URI` assumido pelo app é `com.projetoleitor.app:/oauth2redirect`. Caso você utilize o scheme reverso padrão gerado pelo Google para clientes nativos Android/iOS (`com.googleusercontent.apps.<CLIENT_ID>:/oauth2redirect`), sobrescreva via `--dart-define=GOOGLE_DRIVE_REDIRECT_URI=...`.

---

## 4. Executar e Compilar com `--dart-define`

Nunca grave o Client ID diretamente no código-fonte. Passe em tempo de compilação:

```powershell
# Rodar diretamente em dispositivo/emulador conectado:
flutter run `
  --dart-define=GOOGLE_DRIVE_CLIENT_ID=SEU_CLIENT_ID.apps.googleusercontent.com

# Gerar APK de debug com Google Drive ativo:
flutter build apk --debug `
  --dart-define=GOOGLE_DRIVE_CLIENT_ID=SEU_CLIENT_ID.apps.googleusercontent.com
```

Se também desejar sobrescrever o redirect URI:

```powershell
flutter build apk --debug `
  --dart-define=GOOGLE_DRIVE_CLIENT_ID=SEU_CLIENT_ID.apps.googleusercontent.com `
  --dart-define=GOOGLE_DRIVE_REDIRECT_URI=com.projetoleitor.app:/oauth2redirect
```

---

## 5. Checklist de Segurança & Funcionamento

- **Sem `client_secret` no binário:** o fluxo usa **OAuth 2.0 + PKCE (`S256`)** e validação criptográfica do parâmetro `state` contra CSRF.
- **Armazenamento cifrado:** `access_token` e `refresh_token` ficam exclusivamente no **Android Keystore (AES-256-GCM)** e no **Keychain (iOS)**.
- **Offline-first & Economia de Dados:**
  - Sem `--dart-define=GOOGLE_DRIVE_CLIENT_ID`, o botão **Conectar** exibe um aviso claro sem quebrar o funcionamento offline do aplicativo.
  - Quando **"Sincronizar apenas via Wi-Fi"** está ativo nas Configurações, a sincronização automática aguarda conexão não tarifada (`SyncStatus.waitingForWifi`), liberando opção manual na tela **Sincronização em Nuvem** caso queira sincronizar em dados móveis.
