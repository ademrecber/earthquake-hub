const io = require('socket.io-client');
const socket = io('http://localhost:3000');
socket.on('connect', () => {
  socket.emit('new_earthquake', {
    id: 'test_' + Date.now(),
    lat: 41.0082,
    lon: 28.9784,
    mag: 4.5,
    place: 'İSTANBUL TEST',
    time: new Date().toISOString(),
    source: 'TEST'
  });
  console.log('✅ Gönderildi!');
  setTimeout(() => process.exit(0), 1000);
});

