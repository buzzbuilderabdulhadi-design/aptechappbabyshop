const fs = require('fs');
const path = require('path');

const PROJECT_ID = 'appbabyshophub';
const BASE = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents`;

const SELLER_ID = 'babyshophub-store';
const SELLER_NAME = 'BabyShopHub Store';

const products = [
  {
    id: 'pampers_premium_care_diapers',
    name: 'Pampers Premium Care Diapers',
    brand: 'Pampers',
    description: 'Soft, breathable premium care diapers with a gentle cotton-like feel and up to 12 hours of dryness for delicate newborn skin.',
    category: 'Diapers',
    imageUrl: 'assets/images/pampers_diapers.jpg',
    price: 2500,
    stock: 60,
    averageRating: 4.9,
    reviewCount: 84,
    featured: true,
    isPopular: true,
    createdAt: '2026-12-20T10:00:00Z',
  },
  {
    id: 'molfix_baby_diapers',
    name: 'Molfix Baby Diapers',
    brand: 'Molfix',
    description: 'Comfortable everyday baby diapers with a soft elastic waistband, wetness indicator, and fast absorption for active babies.',
    category: 'Diapers',
    imageUrl: 'assets/images/molfix_diapers.jpg',
    price: 1850,
    stock: 75,
    averageRating: 4.7,
    reviewCount: 56,
    featured: false,
    isPopular: true,
    createdAt: '2026-12-19T10:00:00Z',
  },
  {
    id: 'baby_wipes_pack',
    name: 'Baby Wipes Pack',
    brand: 'BabyShopHub Essentials',
    description: 'Gentle, fragrance-free baby wipes enriched with aloe vera for everyday cleaning of hands, face, and diaper area.',
    category: 'Diapers',
    imageUrl: 'assets/images/baby_wipes.jpg',
    price: 650,
    stock: 120,
    averageRating: 4.8,
    reviewCount: 63,
    featured: false,
    isPopular: true,
    createdAt: '2026-12-18T10:00:00Z',
  },
  {
    id: 'infant_feeding_bottle',
    name: 'Infant Feeding Bottle',
    brand: 'BabyShopHub Essentials',
    description: 'BPA-free feeding bottle with an anti-colic nipple and easy-grip body designed for comfortable feeding and cleaning.',
    category: 'Baby Food',
    imageUrl: 'assets/images/feeding_bottle.jpg',
    price: 950,
    stock: 55,
    averageRating: 4.6,
    reviewCount: 41,
    featured: true,
    isPopular: false,
    createdAt: '2026-12-17T10:00:00Z',
  },
  {
    id: 'baby_feeding_set',
    name: 'Baby Feeding Set',
    brand: 'Little Bites',
    description: 'Complete starter feeding set including a divided bowl, soft-tip spoon, and easy-scoop plate for Introducing solid foods.',
    category: 'Baby Food',
    imageUrl: 'assets/images/feeding_set.jpg',
    price: 1400,
    stock: 40,
    averageRating: 4.8,
    reviewCount: 32,
    featured: true,
    isPopular: false,
    createdAt: '2026-12-16T10:00:00Z',
  },
  {
    id: 'baby_food_storage_containers',
    name: 'Baby Food Storage Containers',
    brand: 'Little Bites',
    description: 'Airtight, stackable food storage jars with secure lids for preparing and storing fresh baby purees and snacks.',
    category: 'Baby Food',
    imageUrl: 'assets/images/food_storage.jpg',
    price: 850,
    stock: 48,
    averageRating: 4.5,
    reviewCount: 27,
    featured: false,
    isPopular: false,
    createdAt: '2026-12-15T10:00:00Z',
  },
  {
    id: 'newborn_cotton_romper',
    name: 'Newborn Cotton Romper',
    brand: 'Snuggle & Co.',
    description: 'Breathable 100% cotton newborn romper with easy snap closures and a soft finish for all-day comfort.',
    category: 'Baby Clothing',
    imageUrl: 'assets/images/cotton_romper.jpg',
    price: 1250,
    stock: 45,
    averageRating: 4.7,
    reviewCount: 24,
    featured: true,
    isPopular: false,
    createdAt: '2026-12-14T10:00:00Z',
  },
  {
    id: 'baby_cotton_onesies_set',
    name: 'Baby Cotton Onesies Set',
    brand: 'Snuggle & Co.',
    description: 'Set of three soft cotton onesies with lap shoulders and snap bottoms for quick, fuss-free changes.',
    category: 'Baby Clothing',
    imageUrl: 'assets/images/cotton_onesies.jpg',
    price: 2100,
    stock: 35,
    averageRating: 4.9,
    reviewCount: 38,
    featured: true,
    isPopular: true,
    createdAt: '2026-12-13T10:00:00Z',
  },
  {
    id: 'soft_baby_blanket',
    name: 'Soft Baby Blanket',
    brand: 'Snuggle & Co.',
    description: 'Plush, lightweight receiving blanket that keeps your baby cozy for naps, stroller walks, and cuddle time.',
    category: 'Baby Clothing',
    imageUrl: 'assets/images/soft_blanket.jpg',
    price: 1600,
    stock: 42,
    averageRating: 4.8,
    reviewCount: 47,
    featured: true,
    isPopular: true,
    createdAt: '2026-12-12T10:00:00Z',
  },
  {
    id: 'soft_plush_teddy_bear',
    name: 'Soft Plush Teddy Bear',
    brand: 'Tiny Treasures',
    description: 'Huggable plush teddy bear crafted with ultra-soft fur and embroidered details, a lovely first companion for your little one.',
    category: 'Toys',
    imageUrl: 'assets/images/plush_teddy.jpg',
    price: 1200,
    stock: 50,
    averageRating: 4.9,
    reviewCount: 52,
    featured: true,
    isPopular: true,
    createdAt: '2026-12-11T10:00:00Z',
  },
  {
    id: 'baby_teether_toy',
    name: 'Baby Teether Toy',
    brand: 'Tiny Treasures',
    description: 'Natural-wood and soft-silicone teether designed to soothe sore gums and encourage little hands to grasp and explore.',
    category: 'Toys',
    imageUrl: 'assets/images/teether_toy.jpg',
    price: 550,
    stock: 90,
    averageRating: 4.6,
    reviewCount: 29,
    featured: false,
    isPopular: false,
    createdAt: '2026-12-10T10:00:00Z',
  },
  {
    id: 'musical_baby_rattle',
    name: 'Musical Baby Rattle',
    brand: 'Tiny Treasures',
    description: 'Colorful, lightweight musical rattle with gentle chimes that stimulate hearing and hand-eye coordination.',
    category: 'Toys',
    imageUrl: 'assets/images/musical_rattle.jpg',
    price: 750,
    stock: 65,
    averageRating: 4.7,
    reviewCount: 34,
    featured: false,
    isPopular: false,
    createdAt: '2026-12-09T10:00:00Z',
  },
  {
    id: 'baby_shampoo',
    name: 'Baby Shampoo',
    brand: 'Little Bubbles',
    description: 'Tear-free, mild baby shampoo that gently cleanses delicate hair and scalp while leaving it soft and fresh.',
    category: 'Other Baby Products',
    imageUrl: 'assets/images/baby_shampoo.jpg',
    price: 700,
    stock: 80,
    averageRating: 4.8,
    reviewCount: 45,
    featured: false,
    isPopular: true,
    createdAt: '2026-12-08T10:00:00Z',
  },
  {
    id: 'baby_bath_set',
    name: 'Baby Bath Set',
    brand: 'Little Bubbles',
    description: 'Gentle bath time essentials with a soft washcloth, mild wash, and cozy hooded towel for a calm bedtime routine.',
    category: 'Other Baby Products',
    imageUrl: 'assets/images/bath_set.jpg',
    price: 1800,
    stock: 30,
    averageRating: 4.9,
    reviewCount: 22,
    featured: true,
    isPopular: false,
    createdAt: '2026-12-07T10:00:00Z',
  },
  {
    id: 'baby_sleeping_bag',
    name: 'Baby Sleeping Bag',
    brand: 'Snuggle & Co.',
    description: 'Soft, breathable wearable blanket with a secure zipper that keeps your baby comfortably snug through the night.',
    category: 'Other Baby Products',
    imageUrl: 'assets/images/sleeping_bag.jpg',
    price: 2200,
    stock: 32,
    averageRating: 4.8,
    reviewCount: 19,
    featured: false,
    isPopular: false,
    createdAt: '2026-12-06T10:00:00Z',
  },
];

function stringVal(value) { return { stringValue: value }; }
function boolVal(value) { return { booleanValue: value }; }
function intVal(value) { return { integerValue: String(value) }; }
function doubleVal(value) { return { doubleValue: value }; }
function timestampVal(value) { return { timestampValue: value }; }

function productFields(p) {
  return {
    name: stringVal(p.name),
    brand: stringVal(p.brand),
    description: stringVal(p.description),
    category: stringVal(p.category),
    imageUrl: stringVal(p.imageUrl),
    price: doubleVal(p.price),
    stock: intVal(p.stock),
    averageRating: doubleVal(p.averageRating),
    reviewCount: intVal(p.reviewCount),
    sellerId: stringVal(SELLER_ID),
    sellerName: stringVal(SELLER_NAME),
    featured: boolVal(p.featured),
    isPopular: boolVal(p.isPopular),
    createdAt: timestampVal(p.createdAt),
    updatedAt: timestampVal(p.createdAt),
  };
}

async function getAccessToken() {
  if (process.env.FIREBASE_ACCESS_TOKEN) return process.env.FIREBASE_ACCESS_TOKEN;
  const candidates = ['firebase-tools/lib/auth'];
  try {
    const { execSync } = require('child_process');
    candidates.push(path.join(execSync('npm root -g', { encoding: 'utf8' }).trim(), 'firebase-tools/lib/auth'));
  } catch (_) {}
  for (const name of candidates) {
    try {
      const auth = require(name);
      const account = await auth.getGlobalDefaultAccount();
      if (!account || !account.tokens) continue;
      const token = await auth.getAccessToken(account.tokens.refresh_token, account.tokens.scopes);
      if (token && token.access_token) return token.access_token;
    } catch (_) {}
  }
  throw new Error('Could not obtain a Firebase access token. Run "firebase login" or set FIREBASE_ACCESS_TOKEN.');
}

async function main() {
  const token = await getAccessToken();
  const headers = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };
  const updateExisting = process.argv.includes('--update');

  const sellerUrl = `${BASE}/sellers/${SELLER_ID}`;
  const sellerRes = await fetch(sellerUrl, { headers });
  if (sellerRes.status === 404) {
    const now = new Date().toISOString();
    const create = await fetch(`${sellerUrl}?currentDocument.exists=false`, {
      method: 'PATCH',
      headers,
      body: JSON.stringify({ fields: {
        name: stringVal(SELLER_NAME),
        averageRating: doubleVal(4.8),
        ratingCount: intVal(0),
        createdAt: timestampVal(now),
        updatedAt: timestampVal(now),
      } }),
    });
    if (!create.ok) throw new Error(`Failed to create seller: ${create.status} ${await create.text()}`);
    console.log(`Created seller ${SELLER_ID}`);
  } else if (!sellerRes.ok) {
    throw new Error(`Failed to check seller: ${sellerRes.status} ${await sellerRes.text()}`);
  } else {
    console.log(`Seller ${SELLER_ID} already exists; preserved`);
  }

  let created = 0;
  let skipped = 0;
  for (const p of products) {
    const asset = path.join(__dirname, '..', 'assets', 'images', path.basename(p.imageUrl));
    if (!fs.existsSync(asset)) throw new Error(`Missing image asset: ${asset}`);
    const url = `${BASE}/products/${p.id}`;
    const existing = await fetch(url, { headers });
    if (existing.ok) {
      if (updateExisting) {
        const patch = await fetch(url, { headers, method: 'PATCH', body: JSON.stringify({ fields: productFields(p) }) });
        if (!patch.ok) throw new Error(`Failed to update ${p.id}: ${patch.status} ${await patch.text()}`);
        console.log(`Updated ${p.id}`);
        created++;
      } else {
        console.log(`Preserved existing ${p.id}`);
        skipped++;
      }
      continue;
    }
    if (existing.status !== 404) throw new Error(`Failed to check ${p.id}: ${existing.status} ${await existing.text()}`);
    const res = await fetch(`${url}?currentDocument.exists=false`, {
      method: 'PATCH',
      headers,
      body: JSON.stringify({ fields: productFields(p) }),
    });
    if (!res.ok) throw new Error(`Failed to create ${p.id}: ${res.status} ${await res.text()}`);
    console.log(`Created ${p.id} — ${p.name} (Rs. ${p.price.toLocaleString('en-US')})`);
    created++;
  }
  console.log(`Done: ${created} written, ${skipped} preserved.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
