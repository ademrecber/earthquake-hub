# GitHub'a Push - Adım Adım

## 🚀 GitHub Repository Oluştur ve Push Et

### ADIM 1: GitHub'da Yeni Repository Oluştur

1. https://github.com → Sign in
2. Sağ üstte **"+"** → **"New repository"**
3. Repository bilgileri:
   - **Repository name:** `earthquake-hub` (veya istediğiniz isim)
   - **Description:** `Deprem erken uyarı sistemi - Supabase + Flutter`
   - **Visibility:** `Private` (önerilen) veya `Public`
   - **Initialize:** ❌ **BOŞ BIRAKIN** (README, .gitignore, license eklemeyin)
4. **"Create repository"** butonuna tıklayın

### ADIM 2: Local Repository'yi GitHub'a Bağla

PowerShell'de şu komutları çalıştırın:

```powershell
cd C:\projects\flutter\myapp

# GitHub repository URL'ini alın (örnek: https://github.com/kullaniciadi/earthquake-hub.git)
# Aşağıdaki komutta YOUR_USERNAME ve REPO_NAME'i değiştirin

git remote add origin https://github.com/YOUR_USERNAME/earthquake-hub.git
git branch -M main
git push -u origin main
```

**Örnek:**
```powershell
git remote add origin https://github.com/ademr/earthquake-hub.git
git branch -M main
git push -u origin main
```

### ADIM 3: GitHub Authentication

İlk push'ta GitHub kullanıcı adı ve şifre isteyebilir:
- **Username:** GitHub kullanıcı adınız
- **Password:** GitHub Personal Access Token (şifre değil!)

**Personal Access Token oluşturma:**
1. GitHub → Settings → Developer settings → Personal access tokens → Tokens (classic)
2. "Generate new token" → "Generate new token (classic)"
3. **Note:** `earthquake-hub-push`
4. **Expiration:** `90 days` (veya istediğiniz süre)
5. **Scopes:** `repo` seçin (tüm alt seçenekler)
6. "Generate token" → Token'ı kopyalayın
7. Push yaparken şifre yerine bu token'ı kullanın

### ADIM 4: Push Kontrol

```powershell
git push -u origin main
```

✅ **Başarılı!** Repository GitHub'da görünmeli.

## ✅ Sonraki Adım: Render Deploy

GitHub'a push ettikten sonra Render'da:
1. "New +" → "Web Service"
2. GitHub repository'yi seçin
3. Deploy başlar!

