const express = require('express');
const http = require('http');
const { Server } = require("socket.io");
const WebSocket = require('ws');

const app = express();
const server = http.createServer(app);

// Socket.IO - Sadece 3000 portu
const io = new Server(server, {
  cors: { origin: "*", methods: ["GET", "POST"] }
});

// TEST BUTONU: http://18.192.122.3:3000/test
app.get('/test', (req, res) => {
  const testDepremi = {
    id: 'TEST_' + Date.now(),
    lat: 41.0082, 
    lon: 28.9784, 
    mag: 7.8,
    place: 'TEST - ISTANBUL (TATBIKAT)',
    time: new Date().toISOString(),
    source: 'TEST-SYSTEM'
  };

  console.log('⚠️ MANUEL TEST TETİKLENDİ!');
  io.emit('new_earthquake', testDepremi);
  
  res.send('<h1>✅ Test Sinyali Gönderildi! Telefona bak.</h1>');
});

// EMSC WebSocket
const EMSC_URL = 'wss://www.seismicportal.eu/standing_order/websocket';
let emscSocket;

function connectToEMSC() {
  emscSocket = new WebSocket(EMSC_URL);

  emscSocket.on('open', () => {
    console.log('✅ Global Deprem Ağına Bağlandı');
  });

  emscSocket.on('message', (data) => {
    try {
      const quake = JSON.parse(data);
      if (quake.action === 'create' || quake.action === 'update') {
        const info = {
          id: quake.data.id,
          lat: quake.data.geometry.coordinates[1],
          lon: quake.data.geometry.coordinates[0],
          mag: quake.data.properties.mag,
          place: quake.data.properties.flynn_region,
          time: quake.data.properties.time,
          source: 'EMSC'
        };
        
        if (info.mag < 2.0) return;

        console.log(`⚡ DEPREM: ${info.place} - ${info.mag}`);
        io.emit('new_earthquake', info);
      }
    } catch (e) { 
      console.error('Hata:', e); 
    }
  });

  emscSocket.on('close', () => {
    console.log('❌ Bağlantı koptu, tekrar bağlanılıyor...');
    setTimeout(connectToEMSC, 2000);
  });
}

// Başlat
connectToEMSC();

server.listen(3000, () => {
  console.log('🚀 Sunucu 3000 portunda hazır. Test için /test adresine git.');
});
