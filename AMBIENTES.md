# Testar o ConnActions

## Homologação online (padrão do Android Studio)

Publique primeiro a API da mesma versão. O app consulta GET /v1/eu/termos antes de entrar. A API nova exige o aceite para cadastro e alterações, portanto atualize os clientes na mesma janela.

Abra a pasta Flutter connactions-app, selecione main.dart e o aparelho e use **Run**. O pubspec seleciona homologacao por padrão. A opção explícita equivalente é `flutter run --flavor homologacao`. Remova argumentos personalizados antigos de API_URL e --flavor da configuração padrão.

**ConnActions Homologação** usa app.connactions e o login Google do Firebase connactions-app-prod, com API https://connactions-api.onrender.com/v1 e o Supabase atual. A conta e as fotos são reais. Esta versão atualiza o piloto anterior se a assinatura for a mesma. A infraestrutura de produção independente ainda não foi criada. A compilação Release também aponta para homologação.

## Desenvolvimento isolado

A variante explícita local instala **ConnActions Dev** com pacote app.connactions.dev, autenticação anônima no emulador, sem push. Os dados ficam no computador. Sair e entrar cria outra identidade de teste.

1. Na pasta da API, suba o PostgreSQL local com `docker compose up -d --wait`. Use os valores de .env.example sem sobrescrever segredos. Confira DATABASE_URL local, AMBIENTE=dev, PORTA=8090 e MIDIA_BASE_URL=http://127.0.0.1:8090/midia.
2. Nesse diretório, com Firebase CLI disponível, execute `firebase emulators:start --only auth --project demo-connactions --config firebase.dev.json`. Deixe o processo aberto.
3. Em outro terminal da API execute `go run ./cmd/api`.
4. Para USB execute `adb reverse tcp:8090 tcp:8090` e `adb reverse tcp:9099 tcp:9099`. Repita após reconectar o cabo.
5. Use `flutter run --flavor local` ou crie outra configuração Flutter com Build flavor `local`. Para emulador Android, use `--dart-define=API_URL=http://10.0.2.2:8090/v1` e MIDIA_BASE_URL=http://10.0.2.2:8090/midia na API.

## Conferência

Recuse os termos antes de criar o perfil. Entre novamente, aceite, registre fotos numa atividade pública e em outra restrita e confira os avisos. Apague uma foto no Diário. Em Perfil, confira o cancelamento antes de excluir uma conta descartável. Faça a confirmação nos cinco minutos seguintes à entrada. Confira a fila de limpeza na API.
