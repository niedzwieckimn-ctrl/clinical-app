import assert from 'node:assert/strict';
import fs from 'node:fs';
import test from 'node:test';
import vm from 'node:vm';

const source = fs.readFileSync(new URL('../assets/cosmetics.js', import.meta.url), 'utf8');
const context = vm.createContext({
  window: {},
  Intl,
  Number,
  String,
  URL,
  crypto: globalThis.crypto,
  console
});

vm.runInContext(source, context);
const pricing = context.window.Cosmetics.pricing;

test('stary produkt bez package_unit pozostaje rozliczany w gramach', () => {
  const item = { package_mass_g: 100, purchase_price: 54.99 };
  assert.equal(pricing.normalizeUnit(item), 'mass');
  assert.equal(pricing.quantityFor(item), 100);
  assert.ok(Math.abs(pricing.unitCostFor(item) - 54.99) < 1e-9);
  assert.equal(pricing.unitCostLabelFor(item), 'za 100 g');
});

test('produkt sztukowy ma cenę wyliczoną za jedną sztukę', () => {
  const item = { package_unit: 'piece', package_count: 5, purchase_price: 24 };
  assert.equal(pricing.quantityFor(item), 5);
  assert.equal(pricing.unitCostFor(item), 4.8);
  assert.equal(pricing.quantityTextFor(item), '5 szt.');
  assert.equal(pricing.unitCostLabelFor(item), 'za 1 szt.');
});

test('formularz i migracja zawierają oba sposoby rozliczania', () => {
  const html = fs.readFileSync(new URL('../index.html', import.meta.url), 'utf8');
  const migration = fs.readFileSync(new URL('../supabase/migrations/202612080001_add_cosmetic_unit_pricing.sql', import.meta.url), 'utf8');
  assert.match(html, /value="mass">Masa \(g\)/);
  assert.match(html, /value="piece">Sztuki/);
  assert.match(migration, /package_unit in \('mass', 'piece'\)/);
  assert.match(migration, /add column if not exists package_count integer/);
});
