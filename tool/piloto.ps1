param([Parameter(Mandatory)][uri]$Origem, [ValidateSet('debug','apk','appbundle')][string]$Modo='debug')
$ErrorActionPreference='Stop'
if ($Origem.Scheme -ne 'https' -or $Origem.IsLoopback -or $Origem.UserInfo -or $Origem.Query -or $Origem.Fragment -or $Origem.AbsolutePath -ne '/') {
    throw 'Informe apenas a origem HTTPS do servidor, sem /v1.'
}
$api = $Origem.GetLeftPart([UriPartial]::Authority) + '/v1'
$saude = Invoke-RestMethod "$api/saude" -TimeoutSec 25
if ($saude.status -ne 'ok' -or $saude.banco -ne 'ok') { throw 'API ou banco indisponível.' }
Push-Location (Join-Path $PSScriptRoot '..')
try {
    if ($Modo -eq 'debug') {
        flutter run --flavor homologacao "--dart-define=API_URL=$api"
    } else {
        if (!(Test-Path android/key.properties)) { throw 'Configure a assinatura de distribuição.' }
        flutter build $Modo --release "--dart-define=API_URL=$api"
    }
    if ($LASTEXITCODE -ne 0) { throw 'Falha ao executar o Flutter.' }
} finally { Pop-Location }
