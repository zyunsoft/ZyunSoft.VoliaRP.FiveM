'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { randomBytes } = require('node:crypto');
const root = path.resolve('txData/server/resources/volia');
const totp = require(path.join(root, 'server/core/auth/totp.js'));
test('FiveM crypto adapter keeps secrets sealed and verifies only the owning account', () => {
 const key = randomBytes(32); let setting = key.toString('base64');
 const registered = {};
 global.GetCurrentResourceName = () => 'volia';
 global.GetResourcePath = () => root;
 global.GetConvar = () => setting;
 global.exports = (name, fn) => { registered[name] = fn; };
 require(path.join(root, 'server/core/auth/two-factor-crypto.js'));
 assert.equal(registered.twoFactorAvailable(), true);
 const setup = registered.twoFactorPrepare('account-1');
 const secret = totp.unseal(setup.record.secret, key, 'account-1');
 assert.match(setup.uri, /^otpauth:\/\/totp\//);
 assert.equal(registered.twoFactorCheck('account-1', setup.record, totp.codeAt(secret, 100), 3000), 100);
 assert.equal(registered.twoFactorCheck('account-2', setup.record, totp.codeAt(secret, 100), 3000), -1);
 setting = ''; assert.equal(registered.twoFactorAvailable(), false);
 assert.equal(registered.twoFactorCheck('account-1', setup.record, '123456', 3000), -1);
});

test('FiveM resource scripts register in the same JavaScript global scope', () => {
 const vm = require('node:vm');
 const fs = require('node:fs');
 const registered = {};
 const key = randomBytes(32);
 const context = vm.createContext({
  require: (id) => { if (!id.startsWith('node:')) throw new Error('Resource filesystem require is unavailable'); return require(id); },
  Buffer, process,
  GetCurrentResourceName: () => 'volia',
  GetResourcePath: () => root,
  GetConvar: () => key.toString('base64'),
 });
 context.global = context;
 context.exports = (name, fn) => { registered[name] = fn; };
 for (const file of ['server/features/admin/photo-studio-capture-storage.js', 'server/core/ui/request-fingerprint.js', 'server/core/auth/totp.js', 'server/core/auth/two-factor-crypto.js']) {
  const code = fs.readFileSync(path.join(root, file), 'utf8');
  vm.runInContext(code, context, {filename:file});
 }
 for (const name of ['writePhotoStudioBatchCapture', 'fingerprintUiRequest', 'twoFactorAvailable', 'twoFactorPrepare', 'twoFactorCheck']) {
  assert.equal(typeof registered[name], 'function');
 }
 const setup = registered.twoFactorPrepare('account-1');
 const secret = totp.unseal(setup.record.secret, key, 'account-1');
 assert.equal(registered.twoFactorCheck('account-1', setup.record, totp.codeAt(secret, 100), 3000), 100);
});
