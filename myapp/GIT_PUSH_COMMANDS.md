# Git Push Komutları

## Tüm Değişiklikleri Push Et

```bash
# 1. Tüm değişiklikleri stage'e ekle
git add .

# 2. Commit oluştur
git commit -m "Add health check server for Render Web Service + Modular safe area providers"

# 3. GitHub'a push et
git push origin main
```

## Eğer Branch Farklıysa

```bash
# Hangi branch'te olduğunuzu kontrol edin
git branch

# Eğer master branch'teyseniz:
git push origin master
```

## Eğer İlk Kez Push Ediyorsanız

```bash
# Remote repository'yi ekle (eğer yoksa)
git remote add origin https://github.com/ademrecber/earthquake-hub.git

# Sonra push et
git push -u origin main
```

## Tek Satırda (Hızlı)

```bash
git add . && git commit -m "Add health check server for Render + Modular providers" && git push origin main
```

## PowerShell İçin (Windows)

```powershell
git add .
git commit -m "Add health check server for Render Web Service + Modular safe area providers"
git push origin main
```

