# 🌍 Global Deprem Bildirimi - Uygulama Planı

## 📋 Genel Bakış

Uygulama global kullanıcılar için çoklu veri kaynağı desteği ekleyecek. Her kullanıcı tek bir veri kaynağı kullanacak (duplicate sorunu çözümü).

---

## 🎯 Temel Prensipler

### 1. Veri Kaynağı Seçimi
- **Varsayılan (Otomatik):**
  - Türkiye konumları → **AFAD**
  - Avrupa konumları → **EMSC**
  - Diğer ülkeler → **USGS**

- **Kullanıcı Kontrolü:**
  - Kullanıcı farklı kaynak gerektiren konum eklemek isterse:
    - Dialog: "Bu konum için [KAYNAK] gerekli. Tüm konumlar [KAYNAK]'ye geçsin mi?"
    - **Onay** → Tüm konumlar o kaynağa geçer
    - **Red** → Konum eklenmez

### 2. API Polling (Merkezi)
- API'ler kullanıcı bazlı değil, merkezi çalışır
- Her kaynak kendi schedule'ında çalışır:
  - **AFAD:** Her 30 saniye (mevcut)
  - **USGS:** Her 10-15 saniye (yeni)
  - **EMSC:** Her 20-30 saniye (gelecek)

### 3. Bildirim Mantığı
- Deprem geldiğinde → Firestore'a kaydet
- Hangi kullanıcılar bu kaynağı kullanıyor? → Filtrele
- Sadece etkilenen kullanıcılara bildirim gönder

---

## 📊 Firestore Yapısı

### `alert_subscriptions/{fcm_token}`
```json
{
  "token": "fcm_token_here",
  "criteria": {
    "minMagnitude": 4.0,
    "maxDistanceKm": 50.0,
    "isActive": true
  },
  "locations": [
    {
      "lat": 39.9,
      "lng": 32.8,
      "name": "Ankara"
    }
  ],
  "dataSource": "AFAD",  // ← YENİ: "AFAD" | "USGS" | "EMSC"
  "updatedAt": "2025-01-20T10:00:00Z"
}
```

### `earthquakes/{earthquakeId}`
```json
{
  "eventId": "usgs_12345",
  "magnitude": 4.5,
  "latitude": 39.9,
  "longitude": 32.8,
  "depth": 10.0,
  "location": "Ankara, Turkey",
  "occurredAt": "2025-01-20T10:00:00Z",
  "source": "USGS",  // ← YENİ: "AFAD" | "USGS" | "EMSC"
  "createdAt": "2025-01-20T10:00:15Z"
}
```

---

## 🔧 Teknik Detaylar

### 1. USGS API Entegrasyonu

#### API Endpoint
```
https://earthquake.usgs.gov/fdsnws/event/1/query
```

#### Parametreler
```
format=geojson
starttime=2025-01-20T09:00:00
endtime=2025-01-20T10:00:00
minmagnitude=1.0
orderby=time
limit=100
```

#### Response Format
```json
{
  "features": [
    {
      "properties": {
        "mag": 4.5,
        "place": "10km NE of Ankara, Turkey",
        "time": 1737360000000,
        "url": "https://earthquake.usgs.gov/earthquakes/eventpage/..."
      },
      "geometry": {
        "coordinates": [32.8, 39.9, 10.0]  // [lng, lat, depth]
      },
      "id": "usgs_12345"
    }
  ]
}
```

#### Parse Function
```javascript
function parseUsgsEvent(feature) {
  const props = feature.properties;
  const coords = feature.geometry.coordinates;
  
  return {
    id: `usgs_${feature.id}`,
    magnitude: props.mag || 0,
    latitude: coords[1],  // GeoJSON: [lng, lat, depth]
    longitude: coords[0],
    depth: coords[2] || 0,
    location: props.place || 'Unknown',
    occurredAt: new Date(props.time).toISOString(),
    source: 'USGS',
  };
}
```

### 2. EMSC API Entegrasyonu (Gelecek)

#### API Endpoint
```
https://www.seismicportal.eu/fdsnws/event/1/query
```

#### Notlar
- Avrupa ve Akdeniz bölgesi için
- USGS ile benzer format
- İlk aşamada USGS yeterli, EMSC sonra eklenebilir

### 3. Duplicate Kontrolü (Optimize)

#### Mevcut Sorun
- Sadece ID bazlı kontrol → Farklı kaynaklar farklı ID verir
- Her deprem için ayrı query → Yavaş

#### Çözüm: Koordinat + Zaman Bazlı
```javascript
async function isDuplicate(quake) {
  const cutoffTime = new Date(quake.occurredAt);
  cutoffTime.setMinutes(cutoffTime.getMinutes() - 2); // 2 dakika öncesi
  
  const nearby = await firestore
    .collection('earthquakes')
    .where('latitude', '>=', quake.latitude - 0.1)  // ~10 km
    .where('latitude', '<=', quake.latitude + 0.1)
    .where('longitude', '>=', quake.longitude - 0.1)
    .where('longitude', '<=', quake.longitude + 0.1)
    .where('occurredAt', '>=', admin.firestore.Timestamp.fromDate(cutoffTime))
    .limit(1)
    .get();
  
  return !nearby.empty;
}
```

**Not:** Firestore index gerekli:
```json
{
  "collectionGroup": "earthquakes",
  "queryScope": "COLLECTION",
  "fields": [
    {"fieldPath": "latitude", "order": "ASCENDING"},
    {"fieldPath": "longitude", "order": "ASCENDING"},
    {"fieldPath": "occurredAt", "order": "ASCENDING"}
  ]
}
```

### 4. Bildirim Filtreleme

#### Mevcut: Tüm kullanıcılar kontrol ediliyor
```javascript
const subsSnapshot = await firestore
  .collection('alert_subscriptions')
  .where('criteria.isActive', '==', true)
  .get();
```

#### Optimize: Kaynak bazlı filtreleme
```javascript
const subsSnapshot = await firestore
  .collection('alert_subscriptions')
  .where('criteria.isActive', '==', true)
  .where('dataSource', '==', quake.source)  // ← YENİ
  .get();
```

**Sonuç:** Sadece ilgili kaynağı kullanan kullanıcılar çekilir → Daha hızlı!

---

## 📱 Flutter Uygulama Değişiklikleri

### 1. Veri Kaynağı Seçimi UI

#### Konum Ekleme Akışı
```dart
Future<void> addLocation(Location location) async {
  // 1. Konum için gerekli kaynağı belirle
  final requiredSource = _determineSourceForLocation(location);
  
  // 2. Mevcut kaynak ile karşılaştır
  final currentSource = await _getCurrentDataSource();
  
  if (requiredSource != currentSource && currentSource != null) {
    // 3. Dialog göster
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => DataSourceChangeDialog(
        currentSource: currentSource,
        requiredSource: requiredSource,
        locationName: location.name,
      ),
    );
    
    if (confirmed == true) {
      // 4. Tüm konumlar için kaynağı değiştir
      await _updateDataSource(requiredSource);
      await _addLocation(location);
    } else {
      // 5. Konum eklenmez
      return;
    }
  } else {
    // 6. Kaynak uyumlu, direkt ekle
    await _addLocation(location);
  }
}

String _determineSourceForLocation(Location location) {
  // Türkiye kontrolü
  if (_isTurkey(location)) return 'AFAD';
  
  // Avrupa kontrolü (gelecek)
  // if (_isEurope(location)) return 'EMSC';
  
  // Diğer
  return 'USGS';
}
```

#### Dialog Widget
```dart
class DataSourceChangeDialog extends StatelessWidget {
  final String currentSource;
  final String requiredSource;
  final String locationName;
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Veri Kaynağı Değişikliği'),
      content: Text(
        '$locationName konumu için $requiredSource veri kaynağı gerekli.\n\n'
        'Tüm konumlarınız için $requiredSource kullanılsın mı?'
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('İptal'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text('Onayla'),
        ),
      ],
    );
  }
}
```

### 2. Firestore Sync Güncelleme

#### `AlertSubscriptionSyncService`
```dart
Future<void> syncFromDevice() async {
  final token = await FirebaseMessaging.instance.getToken();
  if (token == null) return;
  
  final criteria = await AlertCriteriaStorage.load();
  final locations = await _loadActiveLocations();
  final dataSource = await _getCurrentDataSource();  // ← YENİ
  
  await _firestore.collection('alert_subscriptions').doc(token).set(
    {
      'token': token,
      'criteria': criteria.toJson(),
      'locations': locations,
      'dataSource': dataSource,  // ← YENİ
      'updatedAt': FieldValue.serverTimestamp(),
    },
    SetOptions(merge: true),
  );
}

Future<String> _getCurrentDataSource() async {
  // SharedPreferences'tan oku
  final prefs = await SharedPreferences.getInstance();
  final source = prefs.getString('data_source');
  
  if (source != null) return source;
  
  // Varsayılan: Konum bazlı otomatik
  final locations = await _loadActiveLocations();
  if (locations.isEmpty) return 'USGS';  // Default
  
  // İlk konuma göre belirle
  final firstLocation = locations.first;
  if (_isTurkey(firstLocation)) return 'AFAD';
  // if (_isEurope(firstLocation)) return 'EMSC';
  return 'USGS';
}
```

### 3. Ayarlar Sayfası (Opsiyonel)

#### Veri Kaynağı Seçimi
```dart
class DataSourceSettings extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text('Veri Kaynağı'),
      subtitle: Text('Otomatik (Konum bazlı)'),
      trailing: Icon(Icons.arrow_forward_ios),
      onTap: () => _showDataSourceDialog(context),
    );
  }
  
  void _showDataSourceDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Veri Kaynağı Seç'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile(
              title: Text('Otomatik (Önerilen)'),
              subtitle: Text('Konum bazlı otomatik seçim'),
              value: 'auto',
              groupValue: _selectedSource,
              onChanged: (value) => setState(() => _selectedSource = value),
            ),
            RadioListTile(
              title: Text('USGS'),
              subtitle: Text('Global deprem verileri'),
              value: 'USGS',
              groupValue: _selectedSource,
              onChanged: (value) => setState(() => _selectedSource = value),
            ),
            RadioListTile(
              title: Text('AFAD'),
              subtitle: Text('Sadece Türkiye'),
              value: 'AFAD',
              groupValue: _selectedSource,
              onChanged: (value) => setState(() => _selectedSource = value),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              _saveDataSource(_selectedSource);
              Navigator.pop(context);
            },
            child: Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}
```

---

## 🚀 Uygulama Adımları

### Faz 1: USGS Entegrasyonu (Öncelikli)

#### 1.1. Cloud Functions
- [ ] USGS API parse function ekle
- [ ] USGS polling function ekle (her 10-15 saniye)
- [ ] Duplicate kontrolü optimize et (koordinat + zaman)
- [ ] `notifySubscribers` güncelle (dataSource filtreleme)

#### 1.2. Firestore
- [ ] `alert_subscriptions` schema güncelle (dataSource field)
- [ ] `earthquakes` schema güncelle (source field)
- [ ] Composite index ekle (latitude, longitude, occurredAt)

#### 1.3. Flutter
- [ ] `AlertSubscriptionSyncService` güncelle (dataSource sync)
- [ ] Konum ekleme akışı güncelle (kaynak kontrolü)
- [ ] Dialog widget ekle (kaynak değişikliği onayı)
- [ ] Veri kaynağı belirleme logic ekle (Türkiye kontrolü)

### Faz 2: Optimizasyon

#### 2.1. Bildirim Filtreleme
- [ ] `notifySubscribers` optimize et (dataSource query)
- [ ] Test et (performans ölçümü)

#### 2.2. Duplicate Kontrolü
- [ ] Koordinat + zaman bazlı kontrol implement et
- [ ] Firestore index deploy et
- [ ] Test et (duplicate senaryoları)

### Faz 3: EMSC Entegrasyonu (Gelecek)

#### 3.1. EMSC API
- [ ] EMSC API parse function ekle
- [ ] EMSC polling function ekle
- [ ] Avrupa konum kontrolü ekle

#### 3.2. Flutter
- [ ] Avrupa konum kontrolü logic ekle
- [ ] EMSC seçeneği UI'a ekle

---

## 📝 Notlar

### Performans
- USGS API: ~10-30 saniye gecikme
- Duplicate kontrolü: Firestore query ~100-300ms
- Bildirim filtreleme: dataSource query ile optimize

### Maliyet
- USGS API: Ücretsiz
- Cloud Functions: Her 10-15 sn → ~200K çağrı/ay → ~$0.08/ay
- Firestore: Deprem kayıtları + subscription kayıtları
- FCM: Ücretsiz

### Güvenilirlik
- USGS: Yüksek (global, hızlı)
- AFAD: Türkiye için en hızlı
- EMSC: Avrupa için yedek

---

## ✅ Onay

Bu plan onaylandıktan sonra implementasyona başlanacak.

**Öncelik Sırası:**
1. USGS entegrasyonu (Faz 1)
2. Optimizasyon (Faz 2)
3. EMSC entegrasyonu (Faz 3 - gelecek)

