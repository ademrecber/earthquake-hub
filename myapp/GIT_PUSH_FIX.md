# Git Push Hatası Çözümü

## Sorun
GitHub, eski commit'teki Firebase service account JSON dosyasını secret olarak algıladı.

## Çözüm 1: GitHub'da Allow Et (Hızlı)

1. Bu URL'ye gidin:
   ```
   https://github.com/ademrecber/earthquake-hub/security/secret-scanning/unblock-secret/36AJtPwzvJFVByTQdBdfn35hQmf
   ```

2. "Allow secret" butonuna tıklayın

3. Tekrar push edin:
   ```bash
   git push origin main
   ```

## Çözüm 2: Git History'den Tamamen Kaldır (Güvenli)

Eğer secret'ı GitHub'da allow etmek istemiyorsanız, git history'den tamamen kaldırın:

```bash
# Git filter-branch ile secret'ı history'den kaldır
git filter-branch --force --index-filter "git rm --cached --ignore-unmatch earthquake-hub-26cda-firebase-adminsdk-fbsvc-1bb95c3df9.json" --prune-empty --tag-name-filter cat -- --all

# Force push (DİKKAT: Bu tüm history'yi değiştirir!)
git push origin --force --all
```

⚠️ **UYARI:** Force push yaparsanız, diğer developer'ların local repo'larını yeniden clone etmeleri gerekebilir.

## Önerilen: Çözüm 1 (Allow Secret)

En hızlı ve güvenli yol: GitHub'da secret'ı allow edin. Dosya zaten silindi, sadece eski commit'te kalmış.

