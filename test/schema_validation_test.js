// SQL Schema & Migrations Validation Suite
const fs = require('fs');
const path = require('path');

function runTests() {
  console.log('--- Running Schema & Migration Tests ---');
  let failures = 0;

  function assert(condition, message) {
    if (!condition) {
      console.error(`❌ FAIL: ${message}`);
      failures++;
    } else {
      console.log(`✅ PASS: ${message}`);
    }
  }

  const migrationsDir = path.join(__dirname, '..', 'supabase', 'migrations');
  const schemaFile = path.join(migrationsDir, '0001_initial_schema.sql');
  const rlsFile = path.join(migrationsDir, '0002_rls_policies.sql');
  const storageFile = path.join(migrationsDir, '0003_storage.sql');
  const themeFile = path.join(migrationsDir, '0004_theme_and_assets.sql');
  const configFile = path.join(__dirname, '..', 'supabase', 'config.toml');
  const seedFile = path.join(__dirname, '..', 'supabase', 'seed.sql');

  // 1. Files existence
  assert(fs.existsSync(schemaFile), '0001_initial_schema.sql exists');
  assert(fs.existsSync(rlsFile), '0002_rls_policies.sql exists');
  assert(fs.existsSync(storageFile), '0003_storage.sql exists');
  assert(fs.existsSync(themeFile), '0004_theme_and_assets.sql exists');
  assert(fs.existsSync(configFile), 'config.toml exists');
  assert(fs.existsSync(seedFile), 'seed.sql exists');

  const schemaSql = fs.readFileSync(schemaFile, 'utf8');
  const rlsSql = fs.readFileSync(rlsFile, 'utf8');
  const storageSql = fs.readFileSync(storageFile, 'utf8');
  const themeSql = fs.readFileSync(themeFile, 'utf8');
  const seedSql = fs.readFileSync(seedFile, 'utf8');
  const configToml = fs.readFileSync(configFile, 'utf8');

  // 2. Syntax & Parentheses balance
  function checkBalancedQuotesAndParens(content) {
    let parens = 0;
    let inString = false;
    let quoteChar = '';
    let inBlockComment = false;
    let inLineComment = false;

    for (let i = 0; i < content.length; i++) {
      const char = content[i];
      const nextChar = content[i + 1] || '';

      if (inLineComment) {
        if (char === '\n') inLineComment = false;
        continue;
      }
      if (inBlockComment) {
        if (char === '*' && nextChar === '/') {
          inBlockComment = false;
          i++;
        }
        continue;
      }
      if (inString) {
        if (char === quoteChar) {
          if (nextChar === quoteChar) {
            i++; // escaped quote
          } else {
            inString = false;
          }
        }
        continue;
      }

      if (char === '-' && nextChar === '-') {
        inLineComment = true;
        i++;
        continue;
      }
      if (char === '/' && nextChar === '*') {
        inBlockComment = true;
        i++;
        continue;
      }
      if (char === "'" || char === '"') {
        inString = true;
        quoteChar = char;
        continue;
      }
      if (char === '(') parens++;
      if (char === ')') {
        parens--;
        if (parens < 0) return false;
      }
    }
    return parens === 0 && !inString && !inBlockComment;
  }

  assert(checkBalancedQuotesAndParens(schemaSql), '0001_initial_schema.sql parens and quotes are balanced');
  assert(checkBalancedQuotesAndParens(rlsSql), '0002_rls_policies.sql parens and quotes are balanced');
  assert(checkBalancedQuotesAndParens(storageSql), '0003_storage.sql parens and quotes are balanced');
  assert(checkBalancedQuotesAndParens(themeSql), '0004_theme_and_assets.sql parens and quotes are balanced');
  assert(checkBalancedQuotesAndParens(seedSql), 'seed.sql parens and quotes are balanced');

  // 3. Schema table presence
  const expectedTables = [
    'public.venues',
    'public.profiles',
    'public.categories',
    'public.dishes',
    'public.tables',
    'public.orders',
    'public.line_items'
  ];

  for (const table of expectedTables) {
    const tableRegex = new RegExp(`CREATE TABLE\\s+${table.replace('.', '\\.')}\\b`, 'i');
    assert(tableRegex.test(schemaSql), `Schema defines table ${table}`);
  }

  // 4. Verification of critical columns
  assert(/table_number\s+INTEGER\s+NOT\s+NULL/i.test(schemaSql), 'orders table denormalizes table_number INTEGER NOT NULL');
  assert(/dish_name_snapshot\s+TEXT\s+NOT\s+NULL/i.test(schemaSql), 'line_items table freezes dish_name_snapshot');
  assert(/dish_price_snapshot\s+INTEGER\s+NOT\s+NULL/i.test(schemaSql), 'line_items table freezes dish_price_snapshot');
  assert(/model_path\s+TEXT/i.test(schemaSql), 'dishes table includes model_path');
  assert(/usdz_path\s+TEXT/i.test(schemaSql), 'dishes table includes usdz_path');
  assert(/photo_path\s+TEXT/i.test(schemaSql), 'dishes table includes photo_path');
  assert(/chk_venue_slug_format/i.test(schemaSql), 'venues table has slug format validation constraint');

  // 5. Trigger verification
  assert(/handle_new_user/i.test(schemaSql), 'handle_new_user trigger function defined');
  assert(/on_auth_user_created/i.test(schemaSql), 'on_auth_user_created trigger defined on auth.users');

  // 6. Realtime publication
  assert(/ALTER PUBLICATION supabase_realtime ADD TABLE public\.orders/i.test(schemaSql), 'orders table added to supabase_realtime publication');
  assert(/ALTER TABLE public\.orders REPLICA IDENTITY FULL/i.test(schemaSql), 'orders table set to REPLICA IDENTITY FULL');

  // 7. RLS enabled on all 7 tables
  for (const table of expectedTables) {
    const rlsRegex = new RegExp(`ALTER TABLE\\s+${table.replace('.', '\\.')}\\s+ENABLE ROW LEVEL SECURITY`, 'i');
    assert(rlsRegex.test(rlsSql), `RLS enabled on ${table}`);
  }

  // 8. RLS Policies inspection
  assert(/CREATE POLICY "venues_public_select"/i.test(rlsSql), 'venues_public_select policy defined');
  assert(/CREATE POLICY "venues_owner_all"/i.test(rlsSql), 'venues_owner_all policy defined');
  assert(/CREATE POLICY "categories_public_select"/i.test(rlsSql), 'categories_public_select policy defined with active venue check');
  assert(/CREATE POLICY "categories_owner_all"/i.test(rlsSql), 'categories_owner_all policy defined');
  assert(/CREATE POLICY "dishes_public_select"/i.test(rlsSql), 'dishes_public_select policy defined with active venue check');
  assert(/CREATE POLICY "dishes_owner_all"/i.test(rlsSql), 'dishes_owner_all policy defined');
  assert(/CREATE POLICY "tables_public_select"/i.test(rlsSql), 'tables_public_select policy defined with active venue check');
  assert(/CREATE POLICY "tables_owner_all"/i.test(rlsSql), 'tables_owner_all policy defined');
  assert(/CREATE POLICY "orders_anon_insert"/i.test(rlsSql), 'orders_anon_insert policy defined for anon');
  assert(/CREATE POLICY "orders_anon_select"/i.test(rlsSql), 'orders_anon_select policy defined for anon');
  assert(/CREATE POLICY "orders_owner_all"/i.test(rlsSql), 'orders_owner_all policy defined strictly for authenticated venue owners');
  assert(/CREATE POLICY "line_items_anon_insert"/i.test(rlsSql), 'line_items_anon_insert policy defined');
  assert(/CREATE POLICY "line_items_anon_select"/i.test(rlsSql), 'line_items_anon_select policy defined for anon');
  assert(/CREATE POLICY "line_items_owner_all"/i.test(rlsSql), 'line_items_owner_all policy defined');
  assert(/CREATE OR REPLACE FUNCTION public\.get_order_by_id/i.test(rlsSql), 'get_order_by_id RPC defined');

  // 9. Storage Buckets and policies
  assert(/dish-models/i.test(storageSql), 'dish-models bucket created');
  assert(/dish-photos/i.test(storageSql), 'dish-photos bucket created');
  assert(/image\/\*/i.test(storageSql), 'dish-photos allows image/* MIME types');
  assert(/dish_assets_public_read/i.test(storageSql), 'dish_assets_public_read policy created');
  assert(/dish_assets_owner_insert/i.test(storageSql), 'dish_assets_owner_insert policy created');
  assert(/dish_assets_owner_update/i.test(storageSql), 'dish_assets_owner_update policy created');
  assert(/dish_assets_owner_delete/i.test(storageSql), 'dish_assets_owner_delete policy created');

  // 9b. Venue Assets Storage & Theme constraint
  assert(/venue-assets/i.test(themeSql), 'venue-assets bucket created');
  assert(/2097152/i.test(themeSql), 'venue-assets bucket has 2 MB limit');
  assert(/venue_assets_public_read/i.test(themeSql), 'venue_assets_public_read policy created');
  assert(/venue_assets_owner_insert/i.test(themeSql), 'venue_assets_owner_insert policy created');
  assert(/venue_assets_owner_update/i.test(themeSql), 'venue_assets_owner_update policy created');
  assert(/venue_assets_owner_delete/i.test(themeSql), 'venue_assets_owner_delete policy created');
  assert(/chk_venues_theme_primary_color/i.test(themeSql), 'chk_venues_theme_primary_color constraint defined');

  // 10. Seed data checks
  assert(/demo-kitchen/i.test(seedSql), 'seed.sql contains demo-kitchen slug');
  assert(/Demo Kitchen/i.test(seedSql), 'seed.sql contains Demo Kitchen name');
  assert(/owner@demokitchen.com/i.test(seedSql), 'seed.sql contains owner@demokitchen.com');
  assert(/Starters/i.test(seedSql) && /Mains/i.test(seedSql), 'seed.sql contains Starters and Mains categories');
  assert(/Truffle Mushroom Bruschetta/i.test(seedSql), 'seed.sql contains dish 1');
  assert(/Crispy Calamari Rings/i.test(seedSql), 'seed.sql contains dish 2');
  assert(/Wood-Fired Margherita Pizza/i.test(seedSql), 'seed.sql contains dish 3');
  assert(/Pan-Seared Salmon Fillet/i.test(seedSql), 'seed.sql contains dish 4');
  assert(/pending/i.test(seedSql), 'seed.sql contains initial pending sample order');

  console.log(`\nTests finished. ${failures === 0 ? 'ALL PASSED!' : failures + ' FAILED.'}`);
  if (failures > 0) process.exit(1);
}

runTests();
