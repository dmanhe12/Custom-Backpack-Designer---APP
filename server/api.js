const http = require('node:http');
const {createHash} = require('node:crypto');
const pool = require('./db');

function check(ok) {
  if (!ok) throw new TypeError('Invalid data');
}

async function shop(exec, id, data) {
  const {user, displayName, email, notices, address, favorites, cart, orders} = data;
  check([displayName, email, address].every(s => typeof s === 'string'));
  check(typeof notices === 'boolean' && [favorites, cart, orders].every(Array.isArray));
  await exec('UPDATE profiles SET local_user=?,display_name=?,email=?,notices=? WHERE id=?',
    [user, displayName, email, notices, id]);
  for (const table of ['addresses', 'favorites', 'cart_items', 'orders']) {
    await exec('DELETE FROM ' + table + ' WHERE profile_id=?', [id]);
  }
  if (address) await exec('INSERT INTO addresses(profile_id,address) VALUES (?,?)', [id,address]);
  for (const product of favorites) {
    await exec('INSERT INTO favorites VALUES (?,?)', [id, product]);
  }
  for (const [i, {bag, qty}] of cart.entries()) {
    check(Number.isSafeInteger(qty) && qty > 0);
    await exec('INSERT INTO cart_items VALUES (?,?,?,?,?)', [id,i,bag.model,qty,JSON.stringify(bag)]);
  }
  for (const order of orders) {
    const {date,total,method,status,address,items} = order;
    check(Array.isArray(items) && items.length && Number.isSafeInteger(total));
    check(items.reduce((sum,item) => sum + item.amount,0) === total);
    const [row] = await exec(
      'INSERT INTO orders(profile_id,ordered_at,total,method,status,address) VALUES (?,?,?,?,?,?)',
      [id,date,total,method,status,address ?? null]);
    for (const [i,{bag,qty,amount}] of items.entries()) {
      check(Number.isSafeInteger(qty) && qty > 0 && Number.isSafeInteger(amount));
      await exec('INSERT INTO order_items VALUES (?,?,?,?,?,?)',
        [row.insertId,i,bag.model,qty,amount,JSON.stringify(bag)]);
    }
  }
}

async function designs(exec, id, {saved, draft}) {
  check(Array.isArray(saved) && draft !== undefined);
  await exec('DELETE FROM designs WHERE profile_id=?', [id]);
  const add = (key, d, isDraft) => exec('INSERT INTO designs VALUES (?,?,?,?,?,?)',
    [id,key,d.model,d.name,isDraft,JSON.stringify(d)]);
  for (const [i,d] of saved.entries()) await add('saved:' + (d.id || i),d,false);
  if (draft !== null) await add('draft',draft,true);
}

async function write(kind, id, data) {
  const c = await pool.getConnection();
  try {
    await c.beginTransaction();
    await c.execute('INSERT INTO profiles(id) VALUES (?) ON DUPLICATE KEY UPDATE updated_at=NOW(3)',[id]);
    await kind(c.execute.bind(c),id,data);
    await c.commit();
  } catch (error) {
    await c.rollback();
    throw error;
  } finally {
    c.release();
  }
}

const api = http.createServer(async (req,res) => {
  const end = (code,body) => {
    res.writeHead(code, {'Content-Type':'application/json; charset=utf-8'});
    res.end(JSON.stringify(body));
  };
  try {
    if (req.method === 'GET' && req.url === '/catalog') {
      const catalog = {};
      for (const table of ['products','materials','colors','accessories']) {
        [catalog[table]] = await pool.query('SELECT * FROM ' + table);
      }
      return end(200,catalog);
    }
    if (req.method !== 'PUT' || !['/shop','/designs'].includes(req.url)) return end(404);
    const token = /^Bearer ([\w-]{43}=)$/.exec(req.headers.authorization || '');
    if (!token) return end(401);
    const id = createHash('sha256').update(token[1]).digest('hex');
    const chunks = [];
    let size = 0;
    for await (const chunk of req) {
      size += chunk.length;
      if (size > 8*1024*1024) return end(413);
      chunks.push(chunk);
    }
    await write(req.url === '/shop' ? shop : designs, id, JSON.parse(Buffer.concat(chunks).toString()));
    end(204);
  } catch (e) {
    if (e instanceof TypeError || e instanceof SyntaxError || e.code?.startsWith('ER_')) return end(422);
    console.error('Backup unavailable', e.code);
    end(503);
  }
});
if (require.main === module) api.listen(43871,'127.0.0.1');
module.exports = api;
