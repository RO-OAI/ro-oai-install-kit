# 1. Basic Docker Checks
if (Get-Command "docker.exe" -ErrorAction SilentlyContinue) {
    Write-Host "Native Docker detected." -ForegroundColor Green
} else {
    Write-Error "Docker not found. Please run install.ps1 first."
    exit 1
}

# 2. Generate a random 32-character alphanumeric token
$RandomToken = -join ([char[]]((48..57) + (65..90) + (97..122) | Get-Random -Count 32))

# 3. Setup Paths and Variables
$DesktopPath = [System.IO.Path]::Combine($env:USERPROFILE, "Desktop")
$OniaSource = Join-Path $PSScriptRoot "ONIA"
$OniaDest = Join-Path $DesktopPath "ONIA"
$ReadmeFile = Join-Path $OniaDest "README.md"
# Use the same reviewed image as VS Code. Only allow the ONIA repository.
$ContainerConfig = Join-Path $OniaSource ".devcontainer\devcontainer.json"
$ImageName = (Get-Content -LiteralPath $ContainerConfig -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop).image
if ($ImageName -isnot [string] -or $ImageName -cnotmatch '\Aghcr\.io/ro-oai/ro-oai-install-kit-image:sha-[a-f0-9]{7,40}@sha256:[a-f0-9]{64}\z') {
    throw "Invalid ONIA image reference in devcontainer.json"
}
$ContainerName = "jupyter_server"

# 4. Download the pinned image before touching the local workspace
Write-Host "Pulling image..." -ForegroundColor Cyan
docker pull $ImageName
if ($LASTEXITCODE -ne 0) {
    throw "Image download failed. The existing Jupyter container was left in place."
}

# Keep the existing server available for recovery until the replacement is healthy.
$PreviousId = docker ps -aq --no-trunc --filter "name=^/$ContainerName$"
if ($LASTEXITCODE -ne 0) { throw "Cannot inspect local Docker containers." }
$WasRunning = $false
if ($PreviousId) {
    $PreviousImage = docker inspect --format '{{.Config.Image}}' $PreviousId
    if ($LASTEXITCODE -ne 0 -or $PreviousImage -notlike "ghcr.io/ro-oai/ro-oai-install-kit-image:*") {
        throw "The jupyter_server name is in use by another application."
    }
    $WasRunning = (docker inspect --format '{{.State.Running}}' $PreviousId) -eq "true"
    if ($LASTEXITCODE -ne 0) { throw "Cannot determine the old server status." }
}

# 4. Copy ONIA Folder to Desktop and create Jupyter Connection File
if (Test-Path $OniaSource) {
    Write-Host "Copying ONIA folder to Desktop..." -ForegroundColor Cyan
    if (-not (Test-Path $OniaDest)) {
        New-Item -ItemType Directory -Path $OniaDest -Force -ErrorAction Stop | Out-Null
    }
    foreach ($Example in "test_imports.ipynb", "test_imports.py") {
        $Existing = Join-Path $OniaDest $Example
        $Incoming = Join-Path $OniaSource $Example
        if ((Test-Path -LiteralPath $Existing -PathType Leaf) -and
            (Get-FileHash -LiteralPath $Existing -ErrorAction Stop).Hash -ne (Get-FileHash -LiteralPath $Incoming -ErrorAction Stop).Hash) {
            $Backup = $Existing + "." + [guid]::NewGuid().ToString("N") + ".bak"
            Copy-Item -LiteralPath $Existing -Destination $Backup -ErrorAction Stop
        }
    }
    Copy-Item -Path (Join-Path $OniaSource "*") -Destination $OniaDest -Recurse -Force -ErrorAction Stop
} else {
    throw "ONIA source folder not found at $OniaSource"
}

$CandidateName = "onia-check-" + [guid]::NewGuid().ToString("N")
$CandidateId = $null
$RenamedOld = $false
try {
    if ($WasRunning) {
        docker stop $PreviousId | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Cannot stop the previous server." }
    }
    $CandidateId = docker run -d --name $CandidateName "--cap-drop=ALL" "--security-opt=no-new-privileges" -p 127.0.0.1:8888:8888 -v "${OniaDest}:/home/jovyan/work" -w /home/jovyan/work -e JUPYTER_TOKEN=$RandomToken $ImageName
    if ($LASTEXITCODE -ne 0 -or -not $CandidateId -or $CandidateId -notmatch '^[a-f0-9]{64}$') { throw "Cannot start Jupyter." }

    $Deadline = (Get-Date).AddMinutes(3)
    do {
        $Health = docker inspect --format '{{.State.Health.Status}}' $CandidateId
        if ($LASTEXITCODE -ne 0 -or $Health -eq "unhealthy") { throw "Jupyter health check failed." }
        if ($Health -eq "healthy") { break }
        Start-Sleep -Seconds 2
    } while ((Get-Date) -lt $Deadline)
    if ($Health -ne "healthy") { throw "Timed out waiting for Jupyter." }

    if ($PreviousId) {
        $BackupName = "onia-previous-" + [guid]::NewGuid().ToString("N")
        docker rename $PreviousId $BackupName
        if ($LASTEXITCODE -ne 0) { throw "Cannot preserve the previous server." }
        $RenamedOld = $true
    }
    docker rename $CandidateId $ContainerName
    if ($LASTEXITCODE -ne 0) { throw "Cannot give Jupyter its usual name." }
    docker update "--restart=always" $CandidateId | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Cannot enable automatic startup." }
    if ($RenamedOld) {
        docker update "--restart=no" $PreviousId | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "Cannot disable automatic startup of the previous server." }
        Write-Host "Previous server retained, stopped, as $BackupName."
    }
} catch {
    $OriginalError = $_
    # Delete only the newly created candidate. Never remove the old container or the workspace.
    if (-not $CandidateId -or $CandidateId -notmatch '^[a-f0-9]{64}$') {
        $CandidateId = docker ps -aq --no-trunc --filter "name=^/$CandidateName$"
    }
    if ($CandidateId -match '^[a-f0-9]{64}$' -and $CandidateId -ne $PreviousId) {
        docker rm -f $CandidateId | Out-Null
        if ($LASTEXITCODE -ne 0) { Write-Warning "Unable to remove the failed replacement." }
    }
    if ($RenamedOld) {
        docker rename $PreviousId $ContainerName
        if ($LASTEXITCODE -ne 0) { Write-Warning "Restore the previous container name manually." }
    }
    if ($WasRunning) {
        docker start $PreviousId | Out-Null
        if ($LASTEXITCODE -ne 0) { Write-Warning "Unable to restart the previous server." }
    }
    throw $OriginalError
}

# 6. Create Jupyter README File in the copied folder
if (Test-Path $OniaDest) {
    # Define special characters for diacritics
    $s_comma = [char]0x219  # ș
    $t_comma = [char]0x21B  # ț
    $a_breve = [char]0x103  # ă
    $i_hat = [char]0xee     # î
    $a_hat = [char]0xe2     # â

    $JupyterUrl = "http://localhost:8888/?token=$RandomToken"
    $PlatformUrl = "https://platform.olimpiada-ai.ro/ro"
    $ReadmeContent = "# Informa" + $t_comma + "ii Conectare Jupyter`n`nAceasta este folderul t" + $a_breve + "u de lucru (ONIA). Fi" + $s_comma + "ierele tale de lucru (precum notebook-urile) se afl" + $a_breve + " " + $i_hat + "n subfolderul **`work`**.`n`nMai jos g" + $a_breve + "se" + $s_comma + "ti datele necesare pentru a accesa mediul Jupyter Notebook " + $s_comma + "i link-ul c" + $a_breve + "tre platforma concursului.`n`n### " + [char]0xD83C + [char]0xDF10 + " Platforma Concursului`nPo" + $t_comma + "i accesa platforma direct prin acest link sau folosind scurt" + $a_breve + "tura **`"Platforma_OAI.url`"** din acest folder:`n**Link:** [" + $PlatformUrl + "](" + $PlatformUrl + ")`n`n### " + [char]0xD83D + [char]0xDD17 + " Link de Conectare Jupyter`nPoti accesa Jupyter folosind scurt" + $a_breve + "tura **`"Open_Jupyter.url`"** din acest folder sau direct prin acest link:`n**Link:** [" + $JupyterUrl + "](" + $JupyterUrl + ")`n`n### " + [char]0xD83D + [char]0xDD11 + " Token de Acces`nDac" + $a_breve + " " + $t_comma + "i se cere un token pentru autentificare, folose" + $s_comma + "te codul de mai jos:`n**Token:** ``" + $RandomToken + "```n`n---`n`n### " + [char]0xD83D + [char]0xDCBB + " Lucrul " + $i_hat + "n VS Code (Dev Containers)`nRecomand" + $a_breve + "m folosirea VS Code cu extensia Dev Containers pentru o experien" + $t_comma + $a_breve + " integrat" + $a_breve + ".`n`n1. Deschide scurt" + $a_breve + "tura **`"Open_in_VSCode.lnk`"** din acest folder.`n2. Dac" + $a_breve + " apare o notificare " + $i_hat + "n col" + $t_comma + "ul din dreapta-jos, apas" + $a_breve + " pe **Reopen in Container**.`n3. Dac" + $a_breve + " notificarea nu apare, apas" + $a_breve + " **F1** " + $s_comma + "i alege **Dev Containers: Reopen in Container**.`n`n---`n`n### " + [char]0x26A0 + [char]0xFE0F + " Depanare: Docker Desktop nu ruleaz" + $a_breve + "?`nDac" + $a_breve + " Jupyter nu se " + $i_hat + "ncarc" + $a_breve + " sau prime" + $s_comma + "ti o eroare de conexiune, verific" + $a_breve + " dac" + $a_breve + " **Docker Desktop** este pornit:`n1. Caut" + $a_breve + " **Docker Desktop** " + $i_hat + "n meniul Start.`n2. Lanseaz" + $a_breve + " aplica" + $t_comma + "ia " + $s_comma + "i a" + $s_comma + "teapt" + $a_breve + " p" + $a_hat + "n" + $a_breve + " c" + $a_hat + "nd pictograma din bara de sistem (l" + $a_hat + "ng" + $a_breve + " ceas) arat" + $a_breve + " c" + $a_breve + " Docker este `"running`" (verde).`n3. Dup" + $a_breve + " ce Docker a pornit, re" + $i_hat + "ncearc" + $a_breve + " s" + $a_breve + " deschizi link-ul de mai sus.`n`n---`n`n### " + [char]0xD83C + [char]0xDF10 + " Set" + $a_breve + "ri Proxy (Dac" + $a_breve + " nu ai acces la documentatie/dataset)`nDac" + $a_breve + " documentatia sau datasetul nu sunt accesibile, este posibil s" + $a_breve + " fie necesar" + $a_breve + " configurarea manual" + $a_breve + " a proxy-ului " + $i_hat + "n Windows (Settings > Network & Internet > Proxy):`n`n1. Activeaz" + $a_breve + " **`"Use a proxy server`"** .`n2. **Proxy Server:** ``proxy.olimpiada-ai.ro```n3. **Port:** ``3128```n4. **Exceptions (Nu se folose" + $s_comma + "te proxy pentru):** ``localhost;127.0.0.1;*.olimpiada-ai.ro*```n`n---`n"
    $ReadmeContent | Out-File -FilePath $ReadmeFile -Encoding utf8
    Write-Host "Jupyter README file created at $ReadmeFile" -ForegroundColor Green

    # Create an Internet Shortcut (.url) file to open Jupyter directly
    $ShortcutFile = Join-Path $OniaDest "Open_Jupyter.url"
    $ShortcutContent = @"
[InternetShortcut]
URL=$JupyterUrl
"@
    $ShortcutContent | Out-File -FilePath $ShortcutFile -Encoding utf8
    Write-Host "Jupyter shortcut created at $ShortcutFile" -ForegroundColor Green

    # Create an Internet Shortcut (.url) file for the Platform
    $PlatformShortcutFile = Join-Path $OniaDest "Platforma_OAI.url"
    $PlatformShortcutContent = @"
[InternetShortcut]
URL=$PlatformUrl
"@
    $PlatformShortcutContent | Out-File -FilePath $PlatformShortcutFile -Encoding utf8
    Write-Host "Platform shortcut created at $PlatformShortcutFile" -ForegroundColor Green

    # 7. Create VS Code Shortcut to the ONIA folder
    $VSCodePath = "$env:ProgramFiles\Microsoft VS Code\Code.exe"
    if (Test-Path $VSCodePath) {
        # Calculate hex-encoded path for devcontainer URI
        # The URI format is: vscode-remote://dev-container+<hex_path><folder_inside_container>
        $Bytes = [System.Text.Encoding]::UTF8.GetBytes($OniaDest)
        $HexPath = ($Bytes | ForEach-Object { $_.ToString("x2") }) -join ""
        $DevContainerUri = "vscode-remote://dev-container+$HexPath/home/jovyan/work"

        $WshShell = New-Object -ComObject WScript.Shell
        $Shortcut = $WshShell.CreateShortcut((Join-Path $OniaDest "Open_in_VSCode.lnk"))
        $Shortcut.TargetPath = $VSCodePath
        $Shortcut.Arguments = "--folder-uri `"$DevContainerUri`""
        $Shortcut.WorkingDirectory = $OniaDest
        $Shortcut.Description = "Open ONIA folder in Dev Container"
        $Shortcut.Save()
        Write-Host "VS Code shortcut created in ONIA folder (opens in Dev Container)." -ForegroundColor Green
    } else {
        Write-Warning "VS Code not found at $VSCodePath. Skipping shortcut creation."
    }
}

# 8. Final Message
Write-Host "-----------------------------------------------" -ForegroundColor Green
Write-Host "Setup Complete!"
Write-Host "The ONIA folder has been copied to your Desktop with connection info."
Write-Host "-----------------------------------------------"
