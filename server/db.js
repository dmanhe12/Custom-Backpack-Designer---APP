const fs = require('node:fs');
const path = require('node:path');
const mysql = require('mysql2/promise');

const dir = path.join(process.env.LOCALAPPDATA, 'PackCraft');
module.exports = mysql.createPool({
  ...JSON.parse(fs.readFileSync(path.join(dir, 'db.json'), 'utf8')),
  serverPublicKey: fs.readFileSync(path.join(dir, 'public_key.pem'), 'utf8'),
  connectionLimit: 4,
  charset: 'utf8mb4',
  dateStrings: true,
});
