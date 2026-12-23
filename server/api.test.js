const test = require('node:test');
const assert = require('node:assert/strict');
const {randomBytes, createHash} = require('node:crypto');
const api = require('./api');
const db = require('./db');

test('MySQL backup, isolation and transaction rollback', async t => {
  const token = randomBytes(32).toString('base64url') + '=';
  const id = createHash('sha256').update(token).digest('hex');
  await new Promise(resolve => api.listen(0, '127.0.0.1', resolve));
  const base = 'http://127.0.0.1:' + api.address().port;
  const put = async (path, body, auth = token) => (await fetch(base + path, {
    method: 'PUT', headers: {Authorization:'Bearer ' + auth}, body: JSON.stringify(body)
  })).status;
  t.after(async () => {
    api.close();
    for (const table of ['addresses','favorites','designs','cart_items','orders']) {
      await db.execute('DELETE FROM ' + table + ' WHERE profile_id=?', [id]);
    }
    await db.execute('DELETE FROM profiles WHERE id=?', [id]);
    await db.end();
  });
  const catalog = await (await fetch(base + '/catalog')).json();
  assert.ok(catalog.products.some(p => p.id === 'Mini'));
  const bag = {model:'Mini',name:'Bản thử',id:'abc',material:'Da lộn'};
  const line = {bag,qty:2,amount:620000};
  const data = {
    user:null,displayName:'Thử',email:'',notices:true,address:'Hà Nội',
    favorites:['Mini'],cart:[line],orders:[{
      address:'Hà Nội',date:'2026-01-01 10:00',method:'Thử',status:'Mô phỏng',
      total:620000,items:[line]
    }]
  };
  assert.equal(await put('/shop', data, ''),401);
  assert.equal(await put('/shop', data),204);
  assert.equal(await put('/shop', data),204);
  assert.equal(await put('/designs',{saved:[bag],draft:bag}),204);
  assert.equal(await put('/shop',{...data,cart:[{bag:{model:'unknown'},qty:1}]}),422);
  const [rows] = await db.execute(
    'SELECT c.quantity, i.amount, a.address, d.configuration FROM cart_items c ' +
    'JOIN orders o USING(profile_id) JOIN addresses a USING(profile_id) ' +
    'JOIN favorites f USING(profile_id) JOIN designs d USING(profile_id) ' +
    'JOIN order_items i ON o.id=i.order_id WHERE c.profile_id=?',[id]);
  assert.equal(rows.length,2);
  assert.equal(rows[0].quantity,2);
  assert.equal(rows[0].amount,620000);
  assert.equal(rows[0].address,'Hà Nội');
  assert.deepEqual(rows[0].configuration,bag);
});
