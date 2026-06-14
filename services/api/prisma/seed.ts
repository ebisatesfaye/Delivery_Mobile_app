import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log('Clearing database...');
  await prisma.orderAddon.deleteMany({});
  await prisma.orderItem.deleteMany({});
  await prisma.order.deleteMany({});
  await prisma.address.deleteMany({});
  await prisma.menuItemAddon.deleteMany({});
  await prisma.menuVariant.deleteMany({});
  await prisma.menuItem.deleteMany({});
  await prisma.restaurant.deleteMany({});
  await prisma.user.deleteMany({});

  console.log('Seeding database...');

  // Create Test Customer User
  const customerPassword = await bcrypt.hash('customer123', 10);
  const testUser = await prisma.user.create({
    data: {
      name: 'Ebisa Kebede',
      email: 'ebisa@gmail.com',
      phone: '0911223344',
      password: customerPassword,
      role: 'CUSTOMER'
    }
  });

  // Create Test User Default Address
  await prisma.address.create({
    data: {
      userId: testUser.id,
      neighborhood: 'Bole',
      landmark: 'Next to Edna Mall, behind Medhanialem Church',
      latitude: 8.9984,
      longitude: 38.7845,
      isDefault: true
    }
  });

  // Create Addis Ababa Restaurants
  const kategna = await prisma.restaurant.create({
    data: {
      name: 'Kategna Traditional Restaurant',
      description: 'Authentic traditional Ethiopian delicacies, specializing in freshly prepared Kitfo, Injera, and classic stews.',
      neighborhood: 'Bole',
      landmark: 'Near Atlas Hotel roundabout',
      latitude: 9.0016,
      longitude: 38.7825,
      coverImage: 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&q=80&w=600',
      rating: 4.8,
      deliveryTimeRange: '25-35 min',
      deliveryFee: 60.0
    }
  });

  const roadrunner = await prisma.restaurant.create({
    data: {
      name: 'Roadrunner Burgers & Shakes',
      description: 'Sizzling hot premium burgers, loaded fries, and authentic hand-spun milkshakes.',
      neighborhood: 'Kazanchis',
      landmark: 'Behind Intercontinental Hotel',
      latitude: 9.0185,
      longitude: 38.7698,
      coverImage: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&q=80&w=600',
      rating: 4.6,
      deliveryTimeRange: '20-30 min',
      deliveryFee: 50.0
    }
  });

  const tomoca = await prisma.restaurant.create({
    data: {
      name: 'Tomoca Coffee - Piassa',
      description: 'The golden standard of Ethiopian coffee since 1953. Fresh roasted beans, macchiatos, and pastries.',
      neighborhood: 'Piassa',
      landmark: 'Opposite to Cinema Empire',
      latitude: 9.0345,
      longitude: 38.7523,
      coverImage: 'https://images.unsplash.com/photo-1498804103079-a6351b050096?auto=format&fit=crop&q=80&w=600',
      rating: 4.9,
      deliveryTimeRange: '15-25 min',
      deliveryFee: 40.0
    }
  });

  const shiroPlace = await prisma.restaurant.create({
    data: {
      name: 'Tegabino & Shiro Corner',
      description: 'Sizzling traditional clay pot Tegabino shiro served with custom side dishes.',
      neighborhood: 'Saris',
      landmark: 'Abo Junction, next to CBE Saris Branch',
      latitude: 8.9654,
      longitude: 38.7621,
      coverImage: 'https://images.unsplash.com/photo-1601050690597-df056fb4ce78?auto=format&fit=crop&q=80&w=600',
      rating: 4.5,
      deliveryTimeRange: '30-40 min',
      deliveryFee: 55.0
    }
  });

  // Create Menu Items for Kategna
  const kitfo = await prisma.menuItem.create({
    data: {
      restaurantId: kategna.id,
      name: 'Special Kitfo',
      description: 'Freshly minced lean beef, seasoned with mitmita and warm spiced butter (kibe). Served with Kocho and Ayib.',
      price: 320.0,
      imageUrl: 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&q=80&w=300',
      category: 'Traditional'
    }
  });

  await prisma.menuVariant.createMany({
    data: [
      { menuItemId: kitfo.id, name: 'Normal Portion', additionalPrice: 0.0 },
      { menuItemId: kitfo.id, name: 'Double Portion', additionalPrice: 180.0 }
    ]
  });

  await prisma.menuItemAddon.createMany({
    data: [
      { menuItemId: kitfo.id, name: 'Extra Ayib (Ethiopian Cheese)', price: 40.0 },
      { menuItemId: kitfo.id, name: 'Extra Kocho Slice', price: 30.0 },
      { menuItemId: kitfo.id, name: 'Kochkocha (Green Chilli paste)', price: 20.0 }
    ]
  });

  const yetsom = await prisma.menuItem.create({
    data: {
      restaurantId: kategna.id,
      name: 'Yetsom Beyaynetu',
      description: 'A colorful platter of mixed vegan dishes including lentils, yellow split peas, collard greens, cabbage, and shiro.',
      price: 220.0,
      imageUrl: 'https://images.unsplash.com/photo-1601050690597-df056fb4ce78?auto=format&fit=crop&q=80&w=300',
      category: 'Traditional'
    }
  });

  const doroWot = await prisma.menuItem.create({
    data: {
      restaurantId: kategna.id,
      name: 'Doro Wot (Chicken Stew)',
      description: 'Ethiopian national dish. Rich spicy chicken stew simmered with berbere, served with a hard-boiled egg and chicken leg.',
      price: 450.0,
      imageUrl: 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?auto=format&fit=crop&q=80&w=300',
      category: 'Traditional'
    }
  });

  // Create Menu Items for Roadrunner
  const burger = await prisma.menuItem.create({
    data: {
      restaurantId: roadrunner.id,
      name: 'Bole Double Smash Burger',
      description: 'Double juicy smash patties, melted cheddar cheese, special roadrunner sauce on toasted brioche buns.',
      price: 280.0,
      imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&q=80&w=300',
      category: 'Burgers'
    }
  });

  await prisma.menuVariant.createMany({
    data: [
      { menuItemId: burger.id, name: 'With Beef Patty', additionalPrice: 0.0 },
      { menuItemId: burger.id, name: 'With Extra Bacon & Beef', additionalPrice: 60.0 }
    ]
  });

  await prisma.menuItemAddon.createMany({
    data: [
      { menuItemId: burger.id, name: 'Add Extra Cheddar Cheese', price: 30.0 },
      { menuItemId: burger.id, name: 'Add Jalapeños', price: 20.0 }
    ]
  });

  const pizza = await prisma.menuItem.create({
    data: {
      restaurantId: roadrunner.id,
      name: 'Kazanchis Special Pizza',
      description: 'House-made tomato sauce, loaded mozzarella, spicy beef pepperoni, green peppers, and black olives.',
      price: 360.0,
      imageUrl: 'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&q=80&w=300',
      category: 'Pizzas'
    }
  });

  await prisma.menuVariant.createMany({
    data: [
      { menuItemId: pizza.id, name: 'Medium Size', additionalPrice: 0.0 },
      { menuItemId: pizza.id, name: 'Large Size', additionalPrice: 90.0 }
    ]
  });

  // Create Menu Items for Tomoca
  const macchiato = await prisma.menuItem.create({
    data: {
      restaurantId: tomoca.id,
      name: 'Traditional Macchiato',
      description: 'Rich dark espresso shot, topped with thick, velvety steamed milk froth.',
      price: 50.0,
      imageUrl: 'https://images.unsplash.com/photo-1570968915860-54d5c301fc9f?auto=format&fit=crop&q=80&w=300',
      category: 'Drinks'
    }
  });

  await prisma.menuVariant.createMany({
    data: [
      { menuItemId: macchiato.id, name: 'Single Shot', additionalPrice: 0.0 },
      { menuItemId: macchiato.id, name: 'Double Shot', additionalPrice: 20.0 }
    ]
  });

  const spris = await prisma.menuItem.create({
    data: {
      restaurantId: tomoca.id,
      name: 'Spris Juice (Mixed Fruit)',
      description: 'Layered fresh fruit purees of Mango, Avocado, and Papaya, served with fresh lime slices.',
      price: 90.0,
      imageUrl: 'https://images.unsplash.com/photo-1621506289937-a8e4df240d0b?auto=format&fit=crop&q=80&w=300',
      category: 'Drinks'
    }
  });

  // Create Menu Items for Shiro Place
  const shiro = await prisma.menuItem.create({
    data: {
      restaurantId: shiroPlace.id,
      name: 'Sizzling Tegabino Shiro',
      description: 'Slow cooked ground chickpeas, spiced with garlic, onions, ginger, and berbere. Served boiling hot in a clay pot.',
      price: 130.0,
      imageUrl: 'https://images.unsplash.com/photo-1601050690597-df056fb4ce78?auto=format&fit=crop&q=80&w=300',
      category: 'Traditional'
    }
  });

  await prisma.menuItemAddon.createMany({
    data: [
      { menuItemId: shiro.id, name: 'Extra Kibe (Spiced Butter)', price: 30.0 },
      { menuItemId: shiro.id, name: 'Fresh Green Chili (Gundo)', price: 10.0 }
    ]
  });

  console.log('Seeding completed successfully!');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
