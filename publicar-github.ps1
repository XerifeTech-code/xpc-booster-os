# Publica o XPC Booster OS no GitHub: codigo + README e, em Releases, o instalador e o portatil
# com NOMES FIXOS (XPC-Booster-OS-Instalador.exe / XPC-Booster-OS-Portatil.exe), para o link
#   https://github.com/<conta>/xpc-booster-os/releases/latest/download/XPC-Booster-OS-Instalador.exe
# sempre apontar para a versao mais nova.
# Uso: rode build.bat antes e depois:  .\publicar-github.ps1
param([string]$Repo = 'xpc-booster-os')
$ErrorActionPreference = 'Continue'   # o gh escreve avisos no stderr
Set-Location $PSScriptRoot

$Versao = (Get-Content package.json -Raw -Encoding UTF8 | ConvertFrom-Json).version
$inst = "dist\XPC-Booster-OS-$Versao-instalador.exe"
$port = "dist\XPC-Booster-OS-$Versao-portatil.exe"
if (-not (Test-Path $inst) -or -not (Test-Path $port)) { "Faltam os .exe da versao $Versao em dist\ (rode build.bat)"; exit 1 }

gh auth status | Out-Null
$login = gh api user --jq .login
$id = gh api user --jq .id
"Conta: $login  |  versao $Versao"

if (-not (Test-Path '.git')) { git init -b main | Out-Null }
git config user.name 'Xerife Tech'
git config user.email "$id+$login@users.noreply.github.com"   # e-mail privado do GitHub
git add -A
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) { git commit -q -m "XPC Booster OS $Versao" -m 'Deixa o Windows 10 e 11 leve como o Windows 7: otimizacao maxima com backup e Desfazer tudo, opcoes de Defender, Update, Loja, Edge e programas pelo winget.' }

$existe = gh repo view "$login/$Repo" --json name 2>$null
if (-not $existe) {
    gh repo create "$login/$Repo" --public --source . --remote origin --description 'Deixa o Windows 10 e 11 leve como o Windows 7, com o visual do 11: centenas de ajustes com backup e Desfazer tudo, Defender/Update/Loja/Edge opcionais e programas pelo winget. Gratis e em portugues. Criado por Xerife Tech.' --homepage 'https://www.youtube.com/@xerifetech'
} elseif (-not (git remote 2>$null | Select-String origin)) {
    git remote add origin "https://github.com/$login/$Repo.git"
}
git push -u origin main

gh repo edit "$login/$Repo" --add-topic windows --add-topic windows-11 --add-topic windows-10 --add-topic optimizer --add-topic debloat --add-topic performance --add-topic electron --add-topic powershell --add-topic winget --add-topic pt-br

$tmp = Join-Path $env:TEMP 'xpcos-release'
New-Item -ItemType Directory -Force $tmp | Out-Null
$a1 = Join-Path $tmp 'XPC-Booster-OS-Instalador.exe'; $a2 = Join-Path $tmp 'XPC-Booster-OS-Portatil.exe'
Copy-Item $inst $a1 -Force; Copy-Item $port $a2 -Force
$s1 = "$a1.sha256"; $s2 = "$a2.sha256"
[IO.File]::WriteAllText($s1, ((Get-FileHash $a1 -Algorithm SHA256).Hash + "  XPC-Booster-OS-Instalador.exe`n"))
[IO.File]::WriteAllText($s2, ((Get-FileHash $a2 -Algorithm SHA256).Hash + "  XPC-Booster-OS-Portatil.exe`n"))

$notas = (Get-Content 'build\notas-release.md' -Raw -Encoding UTF8).Replace('{versao}', $Versao)
$nf = Join-Path $tmp 'notas.md'; [IO.File]::WriteAllText($nf, $notas, (New-Object Text.UTF8Encoding $false))
$tag = "v$Versao"
gh release view $tag --repo "$login/$Repo" 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) { gh release upload $tag $a1 $a2 $s1 $s2 --repo "$login/$Repo" --clobber }
else { gh release create $tag $a1 $a2 $s1 $s2 --repo "$login/$Repo" --title "XPC Booster OS $Versao" --notes-file $nf --latest }
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue

"PRONTO: https://github.com/$login/$Repo"
"RELEASE: https://github.com/$login/$Repo/releases/tag/$tag"
"LINK1: https://github.com/$login/$Repo/releases/latest/download/XPC-Booster-OS-Instalador.exe"
"LINK2: https://github.com/$login/$Repo/releases/latest/download/XPC-Booster-OS-Portatil.exe"
