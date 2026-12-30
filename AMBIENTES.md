# Testar o ConnActions

## Piloto online com dados reais

Publique primeiro a API da mesma versão. O app consulta GET /v1/eu/termos antes de entrar. A API nova exige o aceite para cadastro e alterações, portanto atualize os clientes na mesma janela.

No Android Studio, com um aparelho físico conectado, selecione o dispositivo e execute Flutter em **Profile** (ou use `flutter run --profile` no terminal). Esse modo e Release usam app.connactions, Google, Firebase connactions-app-prod e https://connactions-api.onrender.com/v1. Excluir a conta nesses modos afeta dados reais.

## Desenvolvimento isolado

O Run em Debug instala **ConnActions Dev** com pacote app.connactions.dev, autenticação anônima no emulador, sem push. Os dados ficam no computador. Sair e entrar cria outra identidade de teste.

1. Na pasta da API, suba o PostgreSQL local com `docker compose up -d --wait`. Use os valores de .env.example sem sobrescrever segredos. Confira DATABASE_URL local, AMBIENTE=dev, PORTA=8090 e MIDIA_BASE_URL=http://127.0.0.1:8090/midia.
2. Nesse diretório, com Firebase CLI disponível, execute `firebase emulators:start --only auth --project demo-connactions --config firebase.dev.json`. Deixe o processo aberto.
3. Em outro terminal da API execute `go run ./cmd/api`.
4. Para USB execute `adb reverse tcp:8090 tcp:8090` e `adb reverse tcp:9099 tcp:9099`. Repita após reconectar o cabo.
5. Abra a pasta do app no Android Studio. Retire API_URL dos argumentos de execução e use Run. Para emulador Android, use `--dart-define=API_URL=http://10.0.2.2:8090/v1` e MIDIA_BASE_URL=http://10.0.2.2:8090/midia na API.

## Conferência

Recuse os termos antes de criar o perfil. Entre novamente, aceite, registre fotos numa atividade pública e em outra restrita e confira os avisos. Apague uma foto no Diário. Em Perfil, confira o cancelamento antes de excluir uma conta descartável. Faça a confirmação nos cinco minutos seguintes à entrada. Confira a fila de limpeza na API.
