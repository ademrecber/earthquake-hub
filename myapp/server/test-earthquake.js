// Test Deprem Gönderme Scripti
// AWS sunucusunda çalıştırılacak

const io = require('socket.io-client');

// Sunucuya bağlan (localhost - aynı sunucuda çalışıyor)
const socket = io('http://localhost:3000');

socket.on('connect', () => {
  console.log('✅ Sunucuya bağlandı!');
  
  // Test depremi gönder
  const testEarthquake = {
    id: `test_${Date.now()}`,
    lat: 41.0082,  // İstanbul koordinatları
    lon: 28.9784,
    mag: 4.5,      // Test için 4.5 büyüklüğünde
    place: 'İSTANBUL, TURKEY (TEST)',
    time: new Date().toISOString(),
    source: 'TEST',
  };
  
  console.log('🚨 Test depremi gönderiliyor...');
  console.log('📊 Veri:', testEarthquake);
  
  // 'new_earthquake' event'i ile gönder (test için)
  socket.emit('new_earthquake', testEarthquake);
  
  console.log('✅ Test depremi gönderildi!');
  console.log('💡 Flutter uygulamasında bildirim görmelisin.');
  
  // 2 saniye bekle ve çık
  setTimeout(() => {
    socket.disconnect();
    process.exit(0);
  }, 2000);
});

socket.on('connect_error', (error) => {
  console.error('❌ Bağlantı hatası:', error);
  process.exit(1);
});

