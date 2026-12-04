import path from 'path';
import dotenv from 'dotenv';
import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';

// Load services/api/.env regardless of working directory while preserving pre-set env vars (e.g. Render Shell).
dotenv.config({ path: path.resolve(__dirname, '../.env') });

const prisma = new PrismaClient();

interface MenuSeed {
  name: string;
  description: string;
  price: number;
  imageUrl: string;
  category: 'Foods' | 'Drinks';
  isSpecial?: boolean;
  variants?: { name: string; additionalPrice: number }[];
  addons?: { name: string; price: number }[];
}

interface RestaurantSeed {
  name: string;
  description: string;
  neighborhood: string;
  landmark: string;
  latitude: number;
  longitude: number;
  coverImage: string;
  rating: number;
  reviewCount: number;
  deliveryTimeRange: string;
  deliveryFee: number;
  menus: MenuSeed[];
}

const IMG = {
  doroWat: 'https://images.unsplash.com/photo-1604908176997-125f25cc6f3d?auto=format&fit=crop&q=80&w=500',
  misirWat: 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?auto=format&fit=crop&q=80&w=500',
  tibs: 'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&q=80&w=500',
  kitfo: 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&q=80&w=500',
  shiro: 'https://images.unsplash.com/photo-1601050690597-df056fb4ce78?auto=format&fit=crop&q=80&w=500',
  burger: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&q=80&w=500',
  pizza: 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&q=80&w=500',
  fries: 'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?auto=format&fit=crop&q=80&w=500',
  chicken: 'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?auto=format&fit=crop&q=80&w=500',
  pasta: 'https://images.unsplash.com/photo-1621996346565-e3d5d8272b8a?auto=format&fit=crop&q=80&w=500',
  salad: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&q=80&w=500',
  wrap: 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?auto=format&fit=crop&q=80&w=500',
  steak: 'https://images.unsplash.com/photo-1600891964092-4316c288032e?auto=format&fit=crop&q=80&w=500',
  rice: 'https://images.unsplash.com/photo-1512058564366-18510be2db19?auto=format&fit=crop&q=80&w=500',
  pancake: 'https://images.unsplash.com/photo-1567620905732-2d1ec7ab7445?auto=format&fit=crop&q=80&w=500',
  orangeJuice: 'https://images.unsplash.com/photo-1613478223719-2ab802602423?auto=format&fit=crop&q=80&w=500',
  spris: 'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?auto=format&fit=crop&q=80&w=500',
  coffee: 'https://images.unsplash.com/photo-1570968915860-54d5c301fc9f?auto=format&fit=crop&q=80&w=500',
  smoothie: 'https://images.unsplash.com/photo-1505252585461-04db1eb84625?auto=format&fit=crop&q=80&w=500',
  icedTea: 'https://images.unsplash.com/photo-1556679343-c7306c1976bc?auto=format&fit=crop&q=80&w=500',
};

const RESTAURANTS: RestaurantSeed[] = [
  {
    name: 'Nekemte Restaurant',
    description: 'Traditional Ethiopian stews, sizzling beef tibs, burgers, and fresh juices.',
    neighborhood: 'Bake Jama',
    landmark: 'Opposite Commercial Bank Main Branch',
    latitude: 9.0894,
    longitude: 36.5509,
    coverImage: 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&q=80&w=800',
    rating: 4.5,
    reviewCount: 1200,
    deliveryTimeRange: '25-35 min',
    deliveryFee: 50.0,
    menus: [
      {
        name: 'Doro Wat',
        description: 'Traditional spicy chicken stew with injera.',
        price: 180,
        imageUrl: IMG.doroWat,
        category: 'Foods',
        isSpecial: true,
        variants: [
          { name: 'Regular Portion', additionalPrice: 0 },
          { name: 'Special Extra Egg', additionalPrice: 40 },
        ],
        addons: [
          { name: 'Extra Ayib (Cheese)', price: 35 },
          { name: 'Extra Injera', price: 25 },
        ],
      },
      {
        name: 'Misir Wat',
        description: 'Spicy red lentil stew with injera.',
        price: 120,
        imageUrl: IMG.misirWat,
        category: 'Foods',
      },
      {
        name: 'Beef Tibs',
        description: 'Tender beef with herbs and spices.',
        price: 220,
        imageUrl: IMG.tibs,
        category: 'Foods',
        isSpecial: true,
        variants: [
          { name: 'Normal Portion', additionalPrice: 0 },
          { name: 'Double Portion', additionalPrice: 150 },
        ],
      },
      {
        name: 'Beef Burger',
        description: 'Delicious beef burger with fresh vegetables.',
        price: 150,
        imageUrl: IMG.burger,
        category: 'Foods',
      },
      {
        name: 'Fresh Juice',
        description: 'Natural and fresh orange juice.',
        price: 50,
        imageUrl: IMG.orangeJuice,
        category: 'Drinks',
      },
      {
        name: 'Special Shekla Tibs',
        description: 'Sizzling clay-pot beef tibs served with awaze and fresh injera.',
        price: 290,
        imageUrl: IMG.kitfo,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Yetsom Beyaynetu',
        description: 'Mixed vegan platter with shiro, lentils, collards, and beets.',
        price: 160,
        imageUrl: IMG.shiro,
        category: 'Foods',
      },
      {
        name: 'Tegabino Shiro',
        description: 'Simmered chickpea stew served bubbling in a clay pot.',
        price: 135,
        imageUrl: IMG.shiro,
        category: 'Foods',
      },
      {
        name: 'Chicken Rice Bowl',
        description: 'Grilled spiced chicken breast over fragrant herb rice.',
        price: 210,
        imageUrl: IMG.rice,
        category: 'Foods',
      },
      {
        name: 'Crispy French Fries',
        description: 'Golden hand-cut potato fries dusted with house spice.',
        price: 85,
        imageUrl: IMG.fries,
        category: 'Foods',
      },
      {
        name: 'Grilled Chicken Wrap',
        description: 'Tender grilled chicken, crisp lettuce, and garlic sauce wrap.',
        price: 175,
        imageUrl: IMG.wrap,
        category: 'Foods',
      },
      {
        name: 'Garden Salad Bowl',
        description: 'Fresh avocado, tomato, cucumber, and lemon-olive dressing.',
        price: 110,
        imageUrl: IMG.salad,
        category: 'Foods',
      },
      {
        name: 'Layered Spris Juice',
        description: 'Fresh mango, avocado, and papaya layers with lime.',
        price: 75,
        imageUrl: IMG.spris,
        category: 'Drinks',
        isSpecial: true,
      },
      {
        name: 'Wollega Macchiato',
        description: 'Rich Ethiopian espresso shot topped with steamed milk.',
        price: 45,
        imageUrl: IMG.coffee,
        category: 'Drinks',
      },
      {
        name: 'Mint Iced Tea',
        description: 'Chilled black tea infused with fresh mint and lemon.',
        price: 40,
        imageUrl: IMG.icedTea,
        category: 'Drinks',
      },
    ],
  },
  {
    name: 'Nekemte Delight',
    description: 'Traditional Wollega specialties, kitfo, rice platters, and warm stews.',
    neighborhood: 'Bake Jama',
    landmark: 'Near Nekemte Main Square',
    latitude: 9.0888,
    longitude: 36.5522,
    coverImage: 'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&q=80&w=800',
    rating: 4.7,
    reviewCount: 640,
    deliveryTimeRange: '25-35 min',
    deliveryFee: 50.0,
    menus: [
      {
        name: 'Special Kitfo',
        description: 'Minced lean beef seasoned with mitmita and warm spiced kibe.',
        price: 320,
        imageUrl: IMG.kitfo,
        category: 'Foods',
        isSpecial: true,
        variants: [
          { name: 'Regular Portion', additionalPrice: 0 },
          { name: 'Double Portion', additionalPrice: 180 },
        ],
        addons: [
          { name: 'Extra Ayib', price: 40 },
          { name: 'Extra Kocho', price: 30 },
        ],
      },
      {
        name: 'Bozena Shiro',
        description: 'Rich chickpea stew simmered with diced beef cubes.',
        price: 190,
        imageUrl: IMG.shiro,
        category: 'Foods',
      },
      {
        name: 'Derek Tibs',
        description: 'Crisp pan-seared beef strips with onions and green chilies.',
        price: 270,
        imageUrl: IMG.tibs,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Chechebsa Honey Special',
        description: 'Flaky flatbread tossed in spiced butter and pure forest honey.',
        price: 150,
        imageUrl: IMG.pancake,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Kik Alicha',
        description: 'Mild yellow split pea stew cooked with turmeric and garlic.',
        price: 125,
        imageUrl: IMG.misirWat,
        category: 'Foods',
      },
      {
        name: 'Lamb Key Wat',
        description: 'Slow-cooked lamb in rich berbere sauce with fresh injera.',
        price: 250,
        imageUrl: IMG.doroWat,
        category: 'Foods',
      },
      {
        name: 'Spiced Rice & Beef',
        description: 'Savory long-grain rice topped with herb-roasted beef.',
        price: 230,
        imageUrl: IMG.rice,
        category: 'Foods',
      },
      {
        name: 'Roast Chicken Half',
        description: 'Oven-roasted spiced half chicken with roasted potatoes.',
        price: 280,
        imageUrl: IMG.chicken,
        category: 'Foods',
      },
      {
        name: 'Penne Arrabbiata',
        description: 'Penne pasta tossed in spicy garlic tomato sauce.',
        price: 165,
        imageUrl: IMG.pasta,
        category: 'Foods',
      },
      {
        name: 'Avocado & Herb Salad',
        description: 'Ripe Nekemte avocados with greens and citrus vinaigrette.',
        price: 120,
        imageUrl: IMG.salad,
        category: 'Foods',
      },
      {
        name: 'Honey Ginger Tea',
        description: 'Soothing spiced tea with fresh ginger and local honey.',
        price: 45,
        imageUrl: IMG.icedTea,
        category: 'Drinks',
      },
      {
        name: 'Fresh Mango Juice',
        description: '100% ripe mango puree pressed fresh to order.',
        price: 65,
        imageUrl: IMG.spris,
        category: 'Drinks',
      },
      {
        name: 'Double Espresso Macchiato',
        description: 'Bold double shot espresso with thick steamed milk foam.',
        price: 55,
        imageUrl: IMG.coffee,
        category: 'Drinks',
      },
      {
        name: 'Berry Yogurt Smoothie',
        description: 'Chilled blended berries with creamy fresh yogurt.',
        price: 85,
        imageUrl: IMG.smoothie,
        category: 'Drinks',
        isSpecial: true,
      },
      {
        name: 'Fresh Orange Juice',
        description: 'Chilled freshly squeezed sweet oranges.',
        price: 55,
        imageUrl: IMG.orangeJuice,
        category: 'Drinks',
      },
    ],
  },
  {
    name: 'Royal Food House',
    description: 'Gourmet burgers, wood-fired pizzas, crispy chicken, and shakes.',
    neighborhood: 'Burka Jato',
    landmark: 'Near Nekemte Stadium Entrance',
    latitude: 9.0914,
    longitude: 36.5538,
    coverImage: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&q=80&w=800',
    rating: 4.6,
    reviewCount: 510,
    deliveryTimeRange: '20-30 min',
    deliveryFee: 45.0,
    menus: [
      {
        name: 'Royal Double Smash Burger',
        description: 'Double beef patties, melted cheddar, and signature burger sauce.',
        price: 290,
        imageUrl: IMG.burger,
        category: 'Foods',
        isSpecial: true,
        variants: [
          { name: 'Single Patty', additionalPrice: 0 },
          { name: 'Double Patty', additionalPrice: 80 },
        ],
        addons: [
          { name: 'Extra Cheddar Cheese', price: 35 },
          { name: 'Crispy Fries Side', price: 70 },
        ],
      },
      {
        name: 'Nekemte Special Pizza',
        description: 'Loaded mozzarella, spiced beef, bell peppers, and olives.',
        price: 380,
        imageUrl: IMG.pizza,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Margherita Classic Pizza',
        description: 'San Marzano tomato base, mozzarella, and fresh basil.',
        price: 310,
        imageUrl: IMG.pizza,
        category: 'Foods',
      },
      {
        name: 'Crispy Chicken Burger',
        description: 'Crunchy spiced chicken fillet with coleslaw on brioche bun.',
        price: 240,
        imageUrl: IMG.burger,
        category: 'Foods',
      },
      {
        name: 'BBQ Steak Platter',
        description: 'Char-grilled beef steak with herb butter and fries.',
        price: 420,
        imageUrl: IMG.steak,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Loaded Cheese Fries',
        description: 'Crispy fries topped with melted cheddar and jalapenos.',
        price: 130,
        imageUrl: IMG.fries,
        category: 'Foods',
      },
      {
        name: 'Peri-Peri Chicken Wings',
        description: 'Six glazed spicy wings served with ranch dip.',
        price: 220,
        imageUrl: IMG.chicken,
        category: 'Foods',
      },
      {
        name: 'Creamy Alfredo Pasta',
        description: 'Fettuccine tossed in parmesan cream sauce and grilled chicken.',
        price: 230,
        imageUrl: IMG.pasta,
        category: 'Foods',
      },
      {
        name: 'Shawarma Chicken Wrap',
        description: 'Marinated chicken strips, pickles, and garlic mayo.',
        price: 185,
        imageUrl: IMG.wrap,
        category: 'Foods',
      },
      {
        name: 'Caesar Chicken Salad',
        description: 'Crisp romaine, grilled chicken, parmesan, and croutons.',
        price: 165,
        imageUrl: IMG.salad,
        category: 'Foods',
      },
      {
        name: 'Chicken Fried Rice',
        description: 'Wok-tossed rice with egg, vegetables, and soy-ginger chicken.',
        price: 215,
        imageUrl: IMG.rice,
        category: 'Foods',
      },
      {
        name: 'Tropical Fruit Smoothie',
        description: 'Blended pineapple, mango, and banana smoothie.',
        price: 90,
        imageUrl: IMG.smoothie,
        category: 'Drinks',
        isSpecial: true,
      },
      {
        name: 'Fresh Citrus Cooler',
        description: 'Cold-pressed orange and lime sparkler.',
        price: 60,
        imageUrl: IMG.orangeJuice,
        category: 'Drinks',
      },
      {
        name: 'Iced Caramel Latte',
        description: 'Chilled espresso poured over milk and caramel swirl.',
        price: 85,
        imageUrl: IMG.coffee,
        category: 'Drinks',
      },
      {
        name: 'Peach Iced Tea',
        description: 'Refreshing brewed iced tea with natural peach flavor.',
        price: 55,
        imageUrl: IMG.icedTea,
        category: 'Drinks',
      },
    ],
  },
  {
    name: 'Fresh Bites Café & Grill',
    description: 'Fresh spris juices, specialty coffees, grilled wraps, and breakfast plates.',
    neighborhood: 'Cheleleki',
    landmark: 'Next to Cheleleki Plaza',
    latitude: 9.0931,
    longitude: 36.5476,
    coverImage: 'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?auto=format&fit=crop&q=80&w=800',
    rating: 4.8,
    reviewCount: 430,
    deliveryTimeRange: '20-35 min',
    deliveryFee: 40.0,
    menus: [
      {
        name: 'Layered Spris Supreme',
        description: 'Three fresh layers of mango, avocado, and papaya with lime.',
        price: 95,
        imageUrl: IMG.spris,
        category: 'Drinks',
        isSpecial: true,
      },
      {
        name: 'Wollega Roasted Macchiato',
        description: 'Single-origin Wollega espresso topped with silky steamed milk.',
        price: 55,
        imageUrl: IMG.coffee,
        category: 'Drinks',
      },
      {
        name: 'Strawberry Banana Shake',
        description: 'Thick fresh berry and banana creamy milkshake.',
        price: 95,
        imageUrl: IMG.smoothie,
        category: 'Drinks',
        isSpecial: true,
      },
      {
        name: 'Fresh Pressed Orange',
        description: 'Pure chilled orange juice with no added sugar.',
        price: 60,
        imageUrl: IMG.orangeJuice,
        category: 'Drinks',
      },
      {
        name: 'Lemon Mint Iced Tea',
        description: 'House-brewed iced tea with fresh garden mint.',
        price: 50,
        imageUrl: IMG.icedTea,
        category: 'Drinks',
      },
      {
        name: 'Honey Pancake Stack',
        description: 'Fluffy buttermilk pancakes with pure local honey and berries.',
        price: 170,
        imageUrl: IMG.pancake,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Avocado Toast & Egg',
        description: 'Toasted artisan bread with smashed avocado and soft egg.',
        price: 155,
        imageUrl: IMG.salad,
        category: 'Foods',
      },
      {
        name: 'Club Chicken Sandwich',
        description: 'Triple-layer toasted sandwich with chicken, egg, and fries.',
        price: 210,
        imageUrl: IMG.wrap,
        category: 'Foods',
      },
      {
        name: 'Cheleleki Beef Burger',
        description: 'Juicy grilled patty with caramelized onions and melted cheese.',
        price: 225,
        imageUrl: IMG.burger,
        category: 'Foods',
      },
      {
        name: 'Pesto Chicken Pasta',
        description: 'Al dente pasta with basil pesto and seared chicken.',
        price: 230,
        imageUrl: IMG.pasta,
        category: 'Foods',
      },
      {
        name: 'Herb Grilled Chicken',
        description: 'Marinated chicken breast served with steamed vegetables.',
        price: 260,
        imageUrl: IMG.chicken,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Vegetable Fried Rice',
        description: 'Lightly seasoned rice stir-fried with crisp seasonal veggies.',
        price: 150,
        imageUrl: IMG.rice,
        category: 'Foods',
      },
      {
        name: 'Crispy Potato Wedges',
        description: 'Seasoned oven-crisped potato wedges with herb dip.',
        price: 95,
        imageUrl: IMG.fries,
        category: 'Foods',
      },
      {
        name: 'Mediterranean Salad',
        description: 'Crisp greens, olives, tomatoes, and cucumber dressing.',
        price: 140,
        imageUrl: IMG.salad,
        category: 'Foods',
      },
      {
        name: 'Spicy Beef Wrap',
        description: 'Seasoned beef strips rolled in warm flatbread with greens.',
        price: 195,
        imageUrl: IMG.wrap,
        category: 'Foods',
      },
    ],
  },
  {
    name: 'Wollega Traditional Kitchen',
    description: 'Home-style clay pot dishes, fasting platters, and roasted highland beef.',
    neighborhood: 'Darge',
    landmark: 'Darge Main Junction',
    latitude: 9.0865,
    longitude: 36.5449,
    coverImage: 'https://images.unsplash.com/photo-1601050690597-df056fb4ce78?auto=format&fit=crop&q=80&w=800',
    rating: 4.7,
    reviewCount: 390,
    deliveryTimeRange: '25-40 min',
    deliveryFee: 55.0,
    menus: [
      {
        name: 'Sizzling Tegabino Shiro',
        description: 'Slow-cooked chickpea stew served piping hot with injera.',
        price: 145,
        imageUrl: IMG.shiro,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Wollega Doro Wat',
        description: 'Rich spiced chicken stew simmered with berbere and boiled egg.',
        price: 260,
        imageUrl: IMG.doroWat,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Darge Special Tibs',
        description: 'Tender beef cubes sautéed with rosemary, onion, and butter.',
        price: 285,
        imageUrl: IMG.tibs,
        category: 'Foods',
        isSpecial: true,
      },
      {
        name: 'Fasting Beyaynetu Combo',
        description: 'Generous vegan sampler of misir, kik, shiro, and gomen.',
        price: 175,
        imageUrl: IMG.misirWat,
        category: 'Foods',
      },
      {
        name: 'Special Dulet',
        description: 'Spiced minced beef and herbs cooked in seasoned butter.',
        price: 235,
        imageUrl: IMG.kitfo,
        category: 'Foods',
      },
      {
        name: 'Kik Alicha & Gomen',
        description: 'Mild yellow lentils paired with sautéed collard greens.',
        price: 130,
        imageUrl: IMG.salad,
        category: 'Foods',
      },
      {
        name: 'Spiced Beef Rice',
        description: 'Warm seasoned rice topped with tender braised beef.',
        price: 220,
        imageUrl: IMG.rice,
        category: 'Foods',
      },
      {
        name: 'Chargrilled Beef Steak',
        description: 'Thick cut grilled steak with roasted vegetables.',
        price: 360,
        imageUrl: IMG.steak,
        category: 'Foods',
      },
      {
        name: 'Tomato Basil Spaghetti',
        description: 'Classic spaghetti simmered with fresh spiced tomato sauce.',
        price: 150,
        imageUrl: IMG.pasta,
        category: 'Foods',
      },
      {
        name: 'Roasted Chicken Quarter',
        description: 'Herb-marinated chicken quarter served with golden fries.',
        price: 215,
        imageUrl: IMG.chicken,
        category: 'Foods',
      },
      {
        name: 'Crispy Side Fries',
        description: 'Salted crisp potato fries served hot.',
        price: 80,
        imageUrl: IMG.fries,
        category: 'Foods',
      },
      {
        name: 'Traditional Buna (Coffee)',
        description: 'Freshly roasted and brewed Ethiopian highland coffee.',
        price: 40,
        imageUrl: IMG.coffee,
        category: 'Drinks',
        isSpecial: true,
      },
      {
        name: 'Spiced Black Tea',
        description: 'Hot brewed tea infused with cinnamon and cloves.',
        price: 30,
        imageUrl: IMG.icedTea,
        category: 'Drinks',
      },
      {
        name: 'Fresh Papaya & Mango Juice',
        description: 'Sweet layered fresh tropical fruit juice.',
        price: 70,
        imageUrl: IMG.spris,
        category: 'Drinks',
      },
      {
        name: 'Fresh Citrus Juice',
        description: 'Cold-pressed sweet orange juice.',
        price: 55,
        imageUrl: IMG.orangeJuice,
        category: 'Drinks',
      },
    ],
  },
];

async function main() {
  const dbUrl = process.env.DATABASE_URL;
  if (!dbUrl) {
    throw new Error('DATABASE_URL is not configured. Set it in services/api/.env or environment variables.');
  }
  let targetHost = 'configured database';
  try {
    targetHost = new URL(dbUrl).host || targetHost;
  } catch (_) {}

  console.log(`Connected target database host: ${targetHost}`);
  console.log('Clearing database...');
  await prisma.serviceRequest.deleteMany({});
  await prisma.deliveryService.deleteMany({});
  await prisma.promotionalBanner.deleteMany({});
  await prisma.orderAddon.deleteMany({});
  await prisma.orderItem.deleteMany({});
  await prisma.order.deleteMany({});
  await prisma.product.deleteMany({});
  await prisma.vendor.deleteMany({});
  await prisma.address.deleteMany({});
  await prisma.user.deleteMany({});

  console.log('Seeding users and Nekemte addresses...');
  const customerPassword = await bcrypt.hash('customer123', 10);
  const testUser = await prisma.user.create({
    data: {
      name: 'Ebisa Tesfaye',
      email: 'ebisa@gmail.com',
      phone: '+251912345678',
      password: customerPassword,
      role: 'CUSTOMER',
    },
  });

  const adminPassword = await bcrypt.hash('admin123', 10);
  await prisma.user.create({
    data: {
      name: 'Yeroo Admin',
      email: 'admin@yeroosolutions.com',
      phone: '+251911000001',
      password: adminPassword,
      role: 'ADMIN',
    },
  });

  const vendorPassword = await bcrypt.hash('vendor123', 10);

  await prisma.address.create({
    data: {
      userId: testUser.id,
      neighborhood: 'Bake Jama',
      landmark: 'Near Wollega University main road',
      latitude: 9.09,
      longitude: 36.55,
      isDefault: true,
    },
  });

  console.log('Seeding restaurant vendors and their products...');
  let totalMenus = 0;
  for (const [restaurantIndex, rData] of RESTAURANTS.entries()) {
    const restaurantUser = await prisma.user.create({
      data: {
        name: rData.name,
        email: `vendor-restaurant-${restaurantIndex + 1}@simbo.local`,
        phone: `+2519001000${String(restaurantIndex + 1).padStart(2, '0')}`,
        password: vendorPassword,
        role: 'VENDOR',
      },
    });
    const restaurant = await prisma.vendor.create({
      data: {
        userId: restaurantUser.id,
        businessType: 'RESTAURANT',
        description: rData.description,
        neighborhood: rData.neighborhood,
        landmark: rData.landmark,
        latitude: rData.latitude,
        longitude: rData.longitude,
        coverImage: rData.coverImage,
        rating: rData.rating,
        reviewCount: rData.reviewCount,
        deliveryTimeRange: rData.deliveryTimeRange,
        deliveryFee: rData.deliveryFee,
      },
    });

    for (const m of rData.menus) {
      await prisma.product.create({
        data: {
          vendorId: restaurant.id,
          name: m.name,
          description: m.description,
          brand: '',
          price: m.price,
          imageUrl: m.imageUrl,
          category: m.category,
          isSpecial: Boolean(m.isSpecial),
          active: true,
          inStock: true,
          variants: { create: (m.variants || []).map((variant) => ({ name: variant.name, additionalPrice: variant.additionalPrice })) },
          addons: { create: (m.addons || []).map((addon) => ({ name: addon.name, price: addon.price })) },
        },
      });

      totalMenus++;
    }
  }

  console.log('Seeding Home & Shopping promotional banners...');
  await prisma.promotionalBanner.createMany({
    data: [
      {
        title: 'Delicious Food',
        highlightTitle: 'Delivered Fast!',
        subtitle: 'Enjoy your favorite meals with Yeroo Delivery',
        ctaText: 'Order Now',
        imageUrl: 'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&q=80&w=800',
        placement: 'HOME',
        targetType: 'CATEGORY',
        targetId: 'FOOD',
        sortOrder: 0,
        active: true,
      },
      {
        title: 'Shop Local,',
        highlightTitle: 'Delivered Today!',
        subtitle: 'Electronics, fashion & home items across Nekemte',
        ctaText: 'Shop Now',
        imageUrl: 'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&q=80&w=800',
        placement: 'HOME',
        targetType: 'CATEGORY',
        targetId: 'SHOPPING',
        sortOrder: 1,
        active: true,
      },
      {
        title: 'Send Packages',
        highlightTitle: 'In Minutes!',
        subtitle: 'Reliable door-to-door courier anywhere in Nekemte',
        ctaText: 'Send Package',
        imageUrl: 'https://images.unsplash.com/photo-1566576912321-d58ddd7a6088?auto=format&fit=crop&q=80&w=800',
        placement: 'HOME',
        targetType: 'CATEGORY',
        targetId: 'PACKAGE',
        sortOrder: 2,
        active: true,
      },
      {
        title: 'Shop More,',
        highlightTitle: 'Pay Less',
        subtitle: 'Get your favorite products delivered to your doorstep.',
        ctaText: 'Shop Now',
        imageUrl: 'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?auto=format&fit=crop&q=80&w=800',
        placement: 'SHOPPING',
        targetType: 'SHOP_CATEGORY',
        targetId: 'All',
        sortOrder: 0,
        active: true,
      },
      {
        title: 'Smart Tech &',
        highlightTitle: 'Electronics',
        subtitle: 'Phones, earbuds & accessories from verified Nekemte shops',
        ctaText: 'Browse Tech',
        imageUrl: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&q=80&w=800',
        placement: 'SHOPPING',
        targetType: 'SHOP_CATEGORY',
        targetId: 'Electronics',
        sortOrder: 1,
        active: true,
      },
      {
        title: 'Fashion &',
        highlightTitle: 'Lifestyle',
        subtitle: 'Backpacks, apparel & beauty essentials delivered fast',
        ctaText: 'Explore Deals',
        imageUrl: 'https://images.unsplash.com/photo-1483985988635-76728e1935b8?auto=format&fit=crop&q=80&w=800',
        placement: 'SHOPPING',
        targetType: 'SHOP_CATEGORY',
        targetId: 'Fashion',
        sortOrder: 2,
        active: true,
      },
    ],
  });

  console.log('Seeding registered shop vendors and 20 distinct shopping products...');
  const techHubUser = await prisma.user.create({ data: { name: 'Nekemte Tech Hub', email: 'vendor-tech-hub@simbo.local', phone: '+251900100101', password: vendorPassword, role: 'VENDOR' } });
  const techHub = await prisma.vendor.create({
    data: {
      userId: techHubUser.id,
      businessType: 'SHOP',
      description: 'Smartphones, wireless audio, chargers, and mobile accessories.',
      neighborhood: 'Bake Jama',
      landmark: 'Opposite Nekemte Post Office',
      latitude: 9.0897,
      longitude: 36.5512,
      coverImage: 'https://images.unsplash.com/photo-1531297484001-80022131f5a1?auto=format&fit=crop&q=80&w=600',
      rating: 4.8,
      reviewCount: 320,
      deliveryTimeRange: '20-35 min',
      deliveryFee: 50.0,
    },
  });

  const abayFashionUser = await prisma.user.create({ data: { name: 'Abay Fashion & Gear', email: 'vendor-abay-fashion@simbo.local', phone: '+251900100102', password: vendorPassword, role: 'VENDOR' } });
  const abayFashion = await prisma.vendor.create({
    data: {
      userId: abayFashionUser.id,
      businessType: 'SHOP',
      description: 'Everyday backpacks, sneakers, jackets, and streetwear.',
      neighborhood: 'Burka Jato',
      landmark: 'Burka Jato Commercial Center',
      latitude: 9.091,
      longitude: 36.5531,
      coverImage: 'https://images.unsplash.com/photo-1441986300917-64674bd600d8?auto=format&fit=crop&q=80&w=600',
      rating: 4.7,
      reviewCount: 215,
      deliveryTimeRange: '25-40 min',
      deliveryFee: 45.0,
    },
  });

  const wollegaHomeUser = await prisma.user.create({ data: { name: 'Wollega Home & Kitchen', email: 'vendor-wollega-home@simbo.local', phone: '+251900100103', password: vendorPassword, role: 'VENDOR' } });
  const wollegaHome = await prisma.vendor.create({
    data: {
      userId: wollegaHomeUser.id,
      businessType: 'SHOP',
      description: 'Insulated bottles, kitchenware, storage, and home essentials.',
      neighborhood: 'Cheleleki',
      landmark: 'Cheleleki Market Road',
      latitude: 9.0925,
      longitude: 36.5484,
      coverImage: 'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&q=80&w=600',
      rating: 4.7,
      reviewCount: 185,
      deliveryTimeRange: '25-35 min',
      deliveryFee: 45.0,
    },
  });

  const liyuBeautyUser = await prisma.user.create({ data: { name: 'Liyu Beauty & Care', email: 'vendor-liyu-beauty@simbo.local', phone: '+251900100104', password: vendorPassword, role: 'VENDOR' } });
  const liyuBeauty = await prisma.vendor.create({
    data: {
      userId: liyuBeautyUser.id,
      businessType: 'SHOP',
      description: 'Skincare, fragrances, hair care, and personal wellness items.',
      neighborhood: 'Darge',
      landmark: 'Darge Square Building',
      latitude: 9.0869,
      longitude: 36.5455,
      coverImage: 'https://images.unsplash.com/photo-1596462502278-27bfdc403348?auto=format&fit=crop&q=80&w=600',
      rating: 4.9,
      reviewCount: 150,
      deliveryTimeRange: '20-30 min',
      deliveryFee: 40.0,
    },
  });

  const gibeLifestyleUser = await prisma.user.create({ data: { name: 'Gibe Book & Lifestyle', email: 'vendor-gibe-lifestyle@simbo.local', phone: '+251900100105', password: vendorPassword, role: 'VENDOR' } });
  const gibeLifestyle = await prisma.vendor.create({
    data: {
      userId: gibeLifestyleUser.id,
      businessType: 'SHOP',
      description: 'Stationery, fitness accessories, and everyday student essentials.',
      neighborhood: 'Kumsa Moroda',
      landmark: 'Near Wollega University Gate',
      latitude: 9.0842,
      longitude: 36.5582,
      coverImage: 'https://images.unsplash.com/photo-1507842217343-583bb7270b66?auto=format&fit=crop&q=80&w=600',
      rating: 4.6,
      reviewCount: 112,
      deliveryTimeRange: '25-40 min',
      deliveryFee: 45.0,
    },
  });

  const products = [
    // Electronics (6)
    {
      vendorId: techHub.id,
      name: 'Wireless Earbuds',
      description: 'High quality sound',
      brand: 'SoundPro',
      category: 'Electronics',
      price: 1200,
      imageUrl: 'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?auto=format&fit=crop&q=80&w=500',
      rating: 4.6,
      reviewCount: 148,
      isPopular: true,
    },
    {
      vendorId: techHub.id,
      name: 'Smartphone',
      description: 'Powerful performance',
      brand: 'NovaTech',
      category: 'Electronics',
      price: 18500,
      imageUrl: 'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?auto=format&fit=crop&q=80&w=500',
      rating: 4.5,
      reviewCount: 92,
      isPopular: true,
    },
    {
      vendorId: techHub.id,
      name: 'Smart Fitness Watch',
      description: 'AMOLED display & heart monitor',
      brand: 'FitPulse',
      category: 'Electronics',
      price: 3400,
      imageUrl: 'https://images.unsplash.com/photo-1546868871-7041f2a55e12?auto=format&fit=crop&q=80&w=500',
      rating: 4.7,
      reviewCount: 84,
      isPopular: true,
    },
    {
      vendorId: techHub.id,
      name: 'Power Bank 20,000mAh',
      description: 'Dual USB-C fast portable charger',
      brand: 'Anker',
      category: 'Electronics',
      price: 2400,
      imageUrl: 'https://images.unsplash.com/photo-1609091839311-d5365f9ff1c5?auto=format&fit=crop&q=80&w=500',
      rating: 4.8,
      reviewCount: 78,
      isPopular: false,
    },
    {
      vendorId: techHub.id,
      name: 'Bluetooth Speaker',
      description: 'Deep bass waterproof wireless audio',
      brand: 'BoomBox',
      category: 'Electronics',
      price: 2850,
      imageUrl: 'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?auto=format&fit=crop&q=80&w=500',
      rating: 4.6,
      reviewCount: 61,
      isPopular: false,
    },
    {
      vendorId: techHub.id,
      name: 'Wireless Over-Ear Headphones',
      description: 'Active noise cancelling studio comfort',
      brand: 'SoundPro',
      category: 'Electronics',
      price: 4200,
      imageUrl: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?auto=format&fit=crop&q=80&w=500',
      rating: 4.8,
      reviewCount: 109,
      isPopular: false,
    },

    // Fashion (5)
    {
      vendorId: abayFashion.id,
      name: 'Backpack',
      description: 'Stylish and durable',
      brand: 'UrbanCarry',
      category: 'Fashion',
      price: 1800,
      imageUrl: 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?auto=format&fit=crop&q=80&w=500',
      rating: 4.6,
      reviewCount: 134,
      isPopular: true,
    },
    {
      vendorId: abayFashion.id,
      name: 'Classic Cotton Hoodie',
      description: 'Warm breathable fleece everyday fit',
      brand: 'Abay Wear',
      category: 'Fashion',
      price: 1650,
      imageUrl: 'https://images.unsplash.com/photo-1556821840-3a63f95609a7?auto=format&fit=crop&q=80&w=500',
      rating: 4.6,
      reviewCount: 64,
      isPopular: false,
    },
    {
      vendorId: abayFashion.id,
      name: 'Running Sneakers',
      description: 'Lightweight cushioned street runners',
      brand: 'StrideX',
      category: 'Fashion',
      price: 3200,
      imageUrl: 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?auto=format&fit=crop&q=80&w=500',
      rating: 4.8,
      reviewCount: 118,
      isPopular: true,
    },
    {
      vendorId: abayFashion.id,
      name: 'Polarized Sunglasses',
      description: 'UV400 classic matte black frame',
      brand: 'SunShade',
      category: 'Fashion',
      price: 750,
      imageUrl: 'https://images.unsplash.com/photo-1572635196237-14b3f281503f?auto=format&fit=crop&q=80&w=500',
      rating: 4.5,
      reviewCount: 49,
      isPopular: false,
    },
    {
      vendorId: abayFashion.id,
      name: 'Leather Crossbody Bag',
      description: 'Compact everyday organizer shoulder bag',
      brand: 'Abay Wear',
      category: 'Fashion',
      price: 2100,
      imageUrl: 'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?auto=format&fit=crop&q=80&w=500',
      rating: 4.7,
      reviewCount: 73,
      isPopular: false,
    },

    // Home & Kitchen (4)
    {
      vendorId: wollegaHome.id,
      name: 'Water Bottle',
      description: 'Keep your drink cool',
      brand: 'HydroSteel',
      category: 'Home & Kitchen',
      price: 450,
      imageUrl: 'https://images.unsplash.com/photo-1602143407151-7111542de6e8?auto=format&fit=crop&q=80&w=500',
      rating: 4.7,
      reviewCount: 110,
      isPopular: true,
    },
    {
      vendorId: wollegaHome.id,
      name: 'Electric Coffee Kettle',
      description: '1.8L stainless quick-boil kettle',
      brand: 'HomeChef',
      category: 'Home & Kitchen',
      price: 2150,
      imageUrl: 'https://images.unsplash.com/photo-1544233726-9f1d2b27be8b?auto=format&fit=crop&q=80&w=500',
      rating: 4.7,
      reviewCount: 53,
      isPopular: false,
    },
    {
      vendorId: wollegaHome.id,
      name: 'Non-Stick Frying Pan',
      description: 'Durable marble-coated skillet 28cm',
      brand: 'HomeChef',
      category: 'Home & Kitchen',
      price: 1650,
      imageUrl: 'https://images.unsplash.com/photo-1584990347449-a6f6b4b3c0b3?auto=format&fit=crop&q=80&w=500',
      rating: 4.6,
      reviewCount: 47,
      isPopular: false,
    },
    {
      vendorId: wollegaHome.id,
      name: 'Ceramic Coffee Mug Set',
      description: 'Set of 4 matte stoneware mugs',
      brand: 'Wollega Craft',
      category: 'Home & Kitchen',
      price: 980,
      imageUrl: 'https://images.unsplash.com/photo-1514228742587-6b1558fcca3d?auto=format&fit=crop&q=80&w=500',
      rating: 4.8,
      reviewCount: 66,
      isPopular: false,
    },

    // Beauty (3)
    {
      vendorId: liyuBeauty.id,
      name: 'Vitamin C Glow Serum',
      description: 'Hydrating daily facial skincare serum',
      brand: 'Liyu Care',
      category: 'Beauty',
      price: 890,
      imageUrl: 'https://images.unsplash.com/photo-1620916566398-39f1143ab7be?auto=format&fit=crop&q=80&w=500',
      rating: 4.9,
      reviewCount: 87,
      isPopular: true,
    },
    {
      vendorId: liyuBeauty.id,
      name: 'Shea Butter Body Lotion',
      description: 'Nourishing natural moisturizer 400ml',
      brand: 'Liyu Care',
      category: 'Beauty',
      price: 620,
      imageUrl: 'https://images.unsplash.com/photo-1556228720-195a672e8a03?auto=format&fit=crop&q=80&w=500',
      rating: 4.7,
      reviewCount: 58,
      isPopular: false,
    },
    {
      vendorId: liyuBeauty.id,
      name: 'Oud Signature Perfume',
      description: 'Long-lasting warm woody eau de parfum',
      brand: 'Liyu Scent',
      category: 'Beauty',
      price: 2300,
      imageUrl: 'https://images.unsplash.com/photo-1541643600914-78b084683601?auto=format&fit=crop&q=80&w=500',
      rating: 4.8,
      reviewCount: 74,
      isPopular: false,
    },

    // Stationery & Sports / More (2)
    {
      vendorId: gibeLifestyle.id,
      name: 'Study Notebook Set',
      description: 'Hardcover A5 notebooks with pens',
      brand: 'Gibe Press',
      category: 'Stationery',
      price: 380,
      imageUrl: 'https://images.unsplash.com/photo-1531346878377-a5be20888e57?auto=format&fit=crop&q=80&w=500',
      rating: 4.5,
      reviewCount: 41,
      isPopular: false,
    },
    {
      vendorId: gibeLifestyle.id,
      name: 'Non-Slip Yoga Mat',
      description: '6mm cushioned exercise & workout mat',
      brand: 'ActiveLife',
      category: 'Sports',
      price: 1350,
      imageUrl: 'https://images.unsplash.com/photo-1601925260368-ae2f83cf8b7f?auto=format&fit=crop&q=80&w=500',
      rating: 4.7,
      reviewCount: 52,
      isPopular: false,
    },
  ];

  await prisma.product.createMany({ data: products.map((product) => ({ ...product, active: true })) });

  console.log('Seeding multi-service delivery providers...');
  await prisma.deliveryService.createMany({
    data: [
      {
        category: 'SHOPPING',
        name: 'Nekemte Supermart & Groceries',
        description: 'Fresh produce, beverages, pantry staples, and household goods.',
        providerName: 'Yeroo Mart Partners',
        neighborhood: 'Bake Jama',
        landmark: 'Near Nekemte Main Square',
        latitude: 9.0894,
        longitude: 36.5512,
        coverImage: 'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&q=80&w=600',
        rating: 4.8,
        estimatedTime: '25-40 min',
        baseFee: 45.0,
      },
      {
        category: 'PACKAGE',
        name: 'Express City Parcel Courier',
        description: 'Fast pickup and drop-off for boxes, documents, and gifts across Nekemte.',
        providerName: 'Yeroo Express Riders',
        neighborhood: 'Burka Jato',
        landmark: 'Central Dispatch Hub',
        latitude: 9.0912,
        longitude: 36.554,
        coverImage: 'https://images.unsplash.com/photo-1566576912321-d58ddd7a6088?auto=format&fit=crop&q=80&w=600',
        rating: 4.9,
        estimatedTime: '15-25 min',
        baseFee: 50.0,
      },
      {
        category: 'LAUNDRY',
        name: 'Clean & Press Nekemte Laundry',
        description: 'Doorstep laundry pickup, wash, fold, and steam press.',
        providerName: 'Clean & Press Hub',
        neighborhood: 'Cheleleki',
        landmark: 'Behind Commercial Bank Branch',
        latitude: 9.0928,
        longitude: 36.5478,
        coverImage: 'https://images.unsplash.com/photo-1545173168-9f1947eebb7f?auto=format&fit=crop&q=80&w=600',
        rating: 4.7,
        estimatedTime: '30-45 min pickup',
        baseFee: 55.0,
      },
      {
        category: 'OTHERS',
        name: 'Custom Errand & Material Delivery',
        description: 'Stationery, electronics accessories, hardware, or custom local errands.',
        providerName: 'Yeroo Concierge',
        neighborhood: 'Kumsa Moroda',
        landmark: 'Near Wollega University Gate',
        latitude: 9.084,
        longitude: 36.5585,
        coverImage: 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?auto=format&fit=crop&q=80&w=600',
        rating: 4.6,
        estimatedTime: '25-45 min',
        baseFee: 60.0,
      },
    ],
  });

  console.log(
    `Seeding completed! Created ${RESTAURANTS.length} restaurant vendors, ${totalMenus} food products, and ${products.length} shopping products. Vendor demo password: vendor123.`,
  );
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
