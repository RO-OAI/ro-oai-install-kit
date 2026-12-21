# Instrucțiuni de Instalare și Verificare (Kit Olimpiada AI)

Urmați pașii de mai jos pentru a configura mediul de lucru pentru concurs. 

**IMPORTANT:** Toate instrucțiunile trebuie executate fiind autentificat cu **utilizatorul de Windows care va fi folosit de elevi** în timpul competiției.

---

## Versiuni pentru instalări noi

Pe un calculator fără Docker Desktop sau Visual Studio Code, kitul folosește
Docker Desktop 4.103.0 și VS Code 1.151.1 pentru Windows x64. Verifică
suma SHA-256 înainte să pornească fiecare program de instalare. Dacă verificarea
eșuează, instalarea se oprește. Aplicațiile deja instalate își păstrează versiunea.

La schimbarea versiunilor, actualizați împreună linkul și suma de control din
[lista Docker](https://docs.docker.com/desktop/release-notes/) și din
[datele publicate de Microsoft](https://update.code.visualstudio.com/api/update/win32-x64/stable/latest).
Testați pe o mașină virtuală Windows curată, apoi repetați instalarea și verificați
că un fișier descărcat incomplet nu este lansat.

## Imaginea pentru Jupyter și VS Code

Versiunea propusă folosește Python 3.13. În VS Code selectați interpretorul
`/opt/onia/bin/python`. În Jupyter alegeți nucleul **Python 3 (ONIA)**.
Imaginea include bibliotecile necesare lucrului offline. Nu conține Conda,
pip, sudo sau un client SSH.

La actualizare, faceți întâi o copie a dosarului ONIA, inclusiv a notebook-urilor
de test dacă ați lucrat în ele. Scriptul așteaptă până la trei minute să pornească
noul server. Dacă verificarea eșuează, încearcă să repornească serverul vechi.
După o actualizare reușită, vechiul container rămâne oprit, cu numele afișat
în PowerShell și fără pornire automată. Verificați lucrările salvate înainte de
a renunța la el. Nu distribuiți vechea imagine pe alte calculatoare.


Ambele aplicații folosesc imaginea din `ONIA/.devcontainer/devcontainer.json`.
Pentru o versiune nouă, actualizați câmpul `image` cu eticheta și digestul SHA-256
publicate în [registrul ONIA](https://github.com/RO-OAI/ro-oai-install-kit-image/pkgs/container/ro-oai-install-kit-image).
Dacă descărcarea eșuează, scriptul se oprește înainte să oprească serverul vechi.
Serverul Jupyter ascultă pe portul 8888 doar pe calculatorul local.

Pe imaginile cu două medii Python, folosiți **Python 3 (ONIA)** pentru exerciții
și **Python 3 (AutoViz)** pentru AutoViz. Salvați datele într-un fișier înainte
de a schimba mediul. Variabilele din memorie nu se transferă între ele.

Înainte de distribuire, verificați instalarea și reinstalarea pe un sistem
Windows x64 curat cu WSL 2. Deschideți notebook-ul de test în browser și
în VS Code. După descărcarea imaginii, deconectați calculatorul de la internet
și verificați că toate celulele rulează din nou. Încercați și o descărcare
eșuată a imaginii și verificați că serverul vechi rămâne disponibil.

## Descărcarea Kitului

1. Accesați pagina GitHub a proiectului.
2. Apăsați butonul verde **"Code"**.
3. Selectați **"Download ZIP"**.
4. Dezarhivați conținutul într-un folder pe calculatorul local (de exemplu, pe Desktop).

---

## Pasul 1: Configurarea permisiunilor PowerShell

Pentru a rula scripturile de instalare, trebuie să setăm o politică de execuție mai permisivă.

1. Deschideți un **Terminal (PowerShell)** cu drepturi de **Administrator** în folderul în care a fost descărcat kitul de instalare.
2. Rulați următoarea comandă:
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy Unrestricted -Force
   ```
3. *Notă: După finalizarea tuturor pașilor de instalare, puteți reveni la politica implicită dacă doriți.*

## Pasul 2: Instalarea Kit-ului (Partea I)

Rămâneți în **Terminalul (PowerShell)** cu drepturi de **Administrator** (deschis în folderul kitului) și lansați scriptul principal de instalare:

```powershell
.\install.ps1
```

Acest script va instala:
- WSL 2
- Docker Desktop
- VS Code și extensiile necesare

### ⚠️ Depanare: Dacă instalarea eșuează la activarea WSL sau Docker

**1. Actualizarea manuală a WSL:**
Dacă WSL nu a putut fi instalat/actualizat automat sau Docker raportează că versiunea WSL este prea veche, instalați/actualizați-l manual din **Microsoft Store** folosind acest link:
👉 **[https://aka.ms/wslstorepage](https://aka.ms/wslstorepage)**

**2. Virtualizarea dezactivată din BIOS:**
Dacă scriptul `install.ps1` raportează erori legate de "Virtual Machine Platform" sau Docker nu pornește, este foarte probabil ca **virtualizarea să fie dezactivată din BIOS**.

**Cum verificați:**
1. Deschideți **Task Manager** (Ctrl+Shift+Esc).
2. Mergeți la tab-ul **Performance** și selectați **CPU**.
3. În partea dreaptă-jos, căutați **Virtualization**.
   - Dacă scrie **Enabled**, virtualizarea este activă.
   - Dacă scrie **Disabled**, trebuie activată din BIOS/UEFI.

**Cum activați în BIOS:**
- Reporniți calculatorul și intrați în setările BIOS/UEFI (de regulă apăsând F2, F10, F12 sau Del la pornire).
- Căutați și activați (setați pe **Enabled**):
  - **Intel VT-x** sau **Intel Virtualization Technology** (pentru procesoare Intel).
  - **AMD-V** sau **SVM Mode** (pentru procesoare AMD).
- Salvați și ieșiți (F10), apoi reîncercați instalarea.

## Pasul 3: Repornirea sistemului

1. **Reporniți calculatorul.**
2. După repornire, autentificați-vă cu același utilizator (cel al elevului).
3. Așteptați ca **Docker Desktop** să pornească automat. Daca nu porneste automat, porniti manual din meniul Start sau de pe Desktop.
4. Dacă apare fereastra de login pentru Docker, apăsați butonul **"Skip login"**.

## Pasul 4: Finalizarea instalării (Partea II)

După ce Docker este funcțional, deschideți un **Terminal (PowerShell)** în folderul kitului (este important sa NU fie ca Administrator) și rulați scriptul de post-instalare:

```powershell
.\post-install.ps1
```

Acest pas va:
- Descărca imaginea Docker pentru Jupyter.
- Crea folderul `ONIA` pe Desktop.
- Genera fișierul `README.md` cu datele de conectare, link-ul platformei și setările de proxy.
- Crea scurtăturile `Open_Jupyter.url`, `Platforma_OAI.url` și `Open_in_VSCode.lnk` pentru acces rapid.

## Pasul 5: Verificarea Instalării

Pentru a te asigura că totul este configurat corect, urmează acești pași:

### A. Verificare Jupyter
1. Navighează pe **Desktop** și deschide folderul **ONIA**.
2. Identifică și deschide fișierul (scurtătura) numit **"Open_Jupyter.url"**. Aceasta va deschide interfața Jupyter în browserul tău.
3. În interfața Jupyter, caută și deschide notebook-ul **`test_imports.ipynb`**. (Acesta ar trebui să apară direct în folderul principal, sau în folderul `work`.)
4. Rulează celulele din notebook (apasă **Shift + Enter** pe fiecare celulă sau butonul **Run** de sus).
5. Dacă toate celulele rulează fără erori, înseamnă că mediul de lucru este pregătit pentru concurs!

### B. Verificare VS Code (Opțional)
Dacă preferi să lucrezi în VS Code, urmează acești pași pentru a-l conecta la mediul de concurs:

**Varianta 1: Dev Containers (Recomandat)**
Această metodă rulează VS Code direct în interiorul containerului Docker, oferind o experiență integrată.
1. Din folderul **ONIA** de pe Desktop, deschide scurtătura **"Open_in_VSCode.lnk"**. Aceasta va deschide automat folderul în mediul de container.
2. Așteptați ca mediul să se configureze. Prima dată poate dura câteva minute (se descarcă componentele necesare în container).
3. Deschideți `test_imports.ipynb` (se află în folderul principal în interiorul containerului) și rulați celulele. Kernel-ul ar trebui să fie configurat automat dar daca nu este, cel corect este `/opt/conda/bin/python`.

**Varianta 2: Conectare la serverul Jupyter existent**
1. Din folderul **ONIA** de pe Desktop, deschide VS Code FARA a folosi scurtătura **"Open_in_VSCode.lnk"**. (Daca este deschis in devcontainer se da click pe dreptuinghiul albastru si dupa se selecteza close remote session.)
2. Din VS Code se face click pe **File > Open folder** si se selecteza folderul **ONIA** de pe Desktop. 
2. Deschide fișierul `test_imports.ipynb` (se află în folderul `work`) în VS Code.
3. Dacă ți se cere să selectezi un kernel (sus în dreapta):
   - Apasă pe **Select Kernel**.
   - Alege **Existing Jupyter Server...**.
   - Introdu adresa URL a serverului Jupyter (o găsești în fișierul `README.md` din folderul **ONIA**, de forma `http://localhost:8888/?token=...`).
   - După conectare, selectează kernel-ul **Python 3 (ipykernel)**.
4. Rulează celulele pentru a confirma că totul funcționează.

---

# Administrarea accesului la Internet (În ziua concursului)

Aceste acțiuni se efectuează de către administratori pentru a securiza mediul de concurs.

### Înainte de începerea competiției
Pentru a restricționa accesul la internet, rulați scriptul `restrict.bat` cu drepturi de **Administrator**. 
- Când sunteți întrebat (prompt), răspundeți cu `y` (Yes).

### După finalizarea competiției
Pentru a restaura accesul complet la internet, rulați din nou scriptul `restrict.bat` cu drepturi de **Administrator**.
- Când sunteți întrebat (prompt), răspundeți cu `n` (No).

### ⚠️ Depanare: Dacă scriptul de blocare/deblocare eșuează

Dacă întâmpinați probleme cu scriptul `restrict.bat` (de exemplu, apare mesajul "Deja blocat" deși nu ați blocat accesul, sau internetul rămâne blocat după deblocare), urmați acești pași:

1. **Resetare rapidă prin script:**
   - Dacă primiți mesajul "Deja blocat", rulați scriptul din nou și selectați opțiunea de **Deblocare (`n`)**, apoi rulați-l încă o dată și selectați **Blocare (`y`)**. Aceasta va reseta starea corectă a regulilor.

2. **Deblocare manuală (în caz de eroare critică a scriptului):**
   Dacă scriptul nu reușește să restaureze conexiunea, rulați un **PowerShell ca Administrator** și executați următoarele comenzi:
   ```powershell
   # 1. Resetează politica firewall la valorile implicite (permite ieșirea)
   netsh advfirewall set allprofiles firewallpolicy blockinbound,allowoutbound

   # 2. Șterge regulile specifice adăugate de script (DNS și IP-uri permise)
   netsh advfirewall firewall delete rule name="AllowDNS"
   netsh advfirewall firewall delete rule name="all" | Out-Null # Opțional, dacă există reguli cu nume "Allow_..."

   # 3. Reactivează toate regulile firewall existente
   netsh advfirewall firewall set rule all new enable=yes

   # 4. Dezactivează proxy-ul din setările Windows
   REG ADD "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyEnable /t REG_DWORD /d 0 /f

   # 5. Șterge fișierul temporar de reguli dacă există
   if (Test-Path "C:\Windows\System32\drivers\etc\rules.wfw") { Remove-Item "C:\Windows\System32\drivers\etc\rules.wfw" }
   ```

3. **Setări Proxy manuale (dacă scriptul nu le-a putut seta automat):**
   Dacă internetul este blocat dar proxy-ul nu a fost activat, puteți seta manual în Windows (Settings > Network & Internet > Proxy):
   - **Proxy Server:** `proxy.olimpiada-ai.ro`
   - **Port:** `80`
   - **Exceptions (Nu se folosește proxy pentru):** `localhost;127.0.0.1;*.olimpiada-ai.ro*`

# Întrebări Frecvente (FAQ) - Instalare și Configurare Mediu de Lucru

Soluții pentru cele mai frecvente situații întâlnite în timpul configurării mediului de concurs.

---

### 1. Ce fac dacă Docker Desktop nu pornește automat după restart?
**Întrebare:** Am ajuns la pasul 3, dar după repornirea calculatorului și reconectarea pe contul de elev, Docker Desktop nu pornește automat. Pe contul de administrator funcționează. Ce ar trebui să fac?

**Răspuns:** Dacă Docker Desktop nu pornește automat, acesta trebuie **lansat manual** din meniul Start sau de pe Desktop. Deși în mod normal procesul este automatizat, pornirea manuală a aplicației rezolvă problemele de acces la serverul local constatate în timpul simulărilor.

---

### 2. Cum procedez cu alerta de securitate Windows (Firewall)?
**Întrebare:** Îmi apare un mesaj de la Windows Security care mă întreabă dacă permit accesul rețelelor publice și private pentru "Docker Desktop Backend". Ce opțiune aleg?

**Răspuns:** Recomandăm să selectați **Cancel** (Anulare). Totuși, dacă ați apăsat deja pe **Allow** (Permite), nu se va întâmpla nimic neobișnuit și mediul de lucru va funcționa corect în continuare.

---

### 3. De ce nu a apărut folderul "ONIA" pe desktop-ul utilizatorului de elev?
**Întrebare:** Am rulat scriptul, dar folderul ONIA nu a fost creat pe desktop-ul de elev, ci pe cel de administrator. Cum procedez?

**Răspuns:** Scriptul de post-instalare **NU trebuie rulat ca administrator**. Dacă este rulat cu "Run as administrator", sistemul va crea fișierele în profilul administratorului. 
* **Soluție:** Rulați scriptul direct de pe utilizatorul de elev, prin dublu-click normal, pentru ca scurtăturile și folderele să apară corect pe desktop-ul de lucru.

---

### 4. Ce kernel trebuie să selectez în Jupyter Notebook / VS Code?
**Întrebare:** La deschiderea fișierului `test_imports.ipynb`, sistemul îmi cere să selectez un kernel. Ce aleg?

**Răspuns:** Trebuie să selectați opțiunea **Python 3 (ipykernel)** din lista derulantă și apoi să apăsați butonul **Select**. După acest pas, ar trebui să vedeți mesajul "All imports working!".

---

### 5. Eroare în VS Code: "The editor could not be opened because the file was not found"
**Întrebare:** Am lansat VS Code și primesc o eroare care spune că fișierul SQL nu a fost găsit. Cum rezolv?

**Răspuns:** Această eroare apare dacă editorul încearcă să redeschidă un fișier dintr-o locație care nu mai este validă (de exemplu, direct dintr-o arhivă .zip sau o cale temporară de admin). 
* **Soluție:** Folosiți opțiunea **File > Open Folder** din VS Code și selectați folderul **ONIA** aflat pe desktop-ul utilizatorului curent.
